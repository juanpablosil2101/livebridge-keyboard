#!/usr/bin/env python3
"""
Deterministic, zero-dependency SQLite + FTS5 lexicon builder for LiveBridge Keyboard.
Generates Resources/LiveBridgeLexicon.sqlite (< 8 MB, 6,200 - 8,500 high-utility entries).
"""

import os
from pathlib import Path
import re
import sqlite3
import sys
import time
import unicodedata

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from lexicon_sources.adjectives_and_adverbs import get_adjective_and_adverb_entries
from lexicon_sources.extended_domains import get_extended_entries
from lexicon_sources.grammar_and_connectors import GRAMMAR_ENTRIES
from lexicon_sources.nouns_catalog import get_noun_entries
from lexicon_sources.phrases_and_idioms import get_phrase_entries
from lexicon_sources.verbs_and_conjugations import get_verb_entries

VALID_DOMAINS = {
    "general",
    "work",
    "travel",
    "social",
    "food",
    "tech",
    "health",
    "shopping",
    "time",
    "emotions",
}


def normalize_text(text: str) -> str:
    """Fold case and diacritics (NFD), strip punctuation, and collapse whitespace."""
    lowered = text.lower().strip()
    decomposed = unicodedata.normalize("NFD", lowered)
    without_marks = "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")
    spaced = re.sub(r"[-_/]+", " ", without_marks)
    alnum_only = re.sub(r"[^a-z0-9\s]", "", spaced)
    return re.sub(r"\s+", " ", alnum_only).strip()


def get_domain_collocation_phrases():
    """High-utility multi-word noun phrases & everyday expressions across all 10 domains."""
    extra_domain_phrases = []

    # High-utility compound noun & action chunks typed constantly in Spanish
    compound_chunks = [
        # Work
        ("sala de juntas", "boardroom", "noun", "work", "B1", "Espacio formal equipado para reuniones directivas.", "book|meeting|third floor|projector"),
        ("sala de reuniones", "meeting room", "noun", "work", "A2", "Habitación reservada para sesiones de equipo.", "reserve|available|calendar|video"),
        ("orden del día", "meeting agenda", "noun", "work", "B1", "Lista de puntos programados para tratar en sesión.", "share|points|review|follow"),
        ("fecha límite", "due date", "noun", "work", "A2", "Día máximo permitido para completar una entrega.", "Friday|extend|meet|strict"),
        ("hoja de ruta", "roadmap", "noun", "work", "B1", "Plan visual de hitos y lanzamientos futuros.", "product|quarterly|share|update"),
        ("hoja de cálculo", "spreadsheet", "noun", "work", "B1", "Documento tabular para presupuestos y métricas.", "open|numbers|budget|export"),
        ("flujo de trabajo", "workflow", "noun", "work", "B1", "Secuencia organizada de pasos productivos.", "improve|daily|smooth|team"),
        ("lluvia de ideas", "brainstorming", "noun", "work", "B1", "Sesión creativa grupal para proponer soluciones.", "session|team|notes|creative"),
        ("punto de vista", "point of view", "noun", "work", "B1", "Perspectiva u opinión desde la que se analiza algo.", "share|understand|client|clear"),
        ("toma de decisiones", "decision-making", "noun", "work", "B2", "Proceso de evaluar opciones y elegir rumbo.", "fast|data-driven|team|clear"),
        ("trabajo en equipo", "teamwork", "noun", "work", "A2", "Colaboración coordinada entre varios compañeros.", "great|essential|project|success"),
        ("trabajo remoto", "remote work", "noun", "work", "B1", "Modalidad laboral realizada desde casa o a distancia.", "policy|flexible|tools|productive"),
        ("tiempo completo", "full-time", "phrase", "work", "A2", "Dedicación laboral durante toda la jornada estándar.", "position|job|contract|role"),
        ("medio tiempo", "part-time", "phrase", "work", "A2", "Jornada laboral reducida respecto al horario completo.", "schedule|job|student|hours"),
        ("nota de crédito", "credit note", "noun", "work", "B2", "Documento contable que abona saldo a favor.", "issue|invoice|accounting|refund"),
        ("orden de compra", "purchase order", "noun", "work", "B1", "Autorización comercial formal emitida a un proveedor.", "number|approve|send|supplier"),
        ("firma digital", "digital signature", "noun", "work", "B1", "Validación electrónica segura de un contrato.", "valid|PDF|sign|contract"),
        ("acuerdo de confidencialidad", "non-disclosure agreement", "noun", "work", "B2", "Contrato legal que protege información sensible.", "sign|legal|client|protect"),

        # Tech
        ("modo avión", "airplane mode", "noun", "tech", "A2", "Ajuste que apaga las radios inalámbricas del teléfono.", "turn on|flight|offline|works"),
        ("modo oscuro", "dark mode", "noun", "tech", "A2", "Esquema visual de fondo oscuro que descansa la vista.", "enable|night|screen|battery"),
        ("ahorro de batería", "low power mode", "noun", "tech", "B1", "Configuración que reduce el consumo energético.", "turn on|battery|phone|last"),
        ("código fuente", "source code", "noun", "tech", "B1", "Texto de programación escrito en un lenguaje como Swift.", "clean|compile|review|repository"),
        ("memoria caché", "cache memory", "noun", "tech", "B1", "Almacenamiento rápido temporal para consultas frecuentes.", "purge|fast|limit|local"),
        ("campo seguro", "secure text field", "noun", "tech", "B1", "Caja de texto protegida para contraseñas o códigos.", "password|privacy|pause|protected"),
        ("barra inteligente", "smart bar", "noun", "tech", "B1", "Franja del teclado que muestra traducción, voz y sugerencias.", "top|bottom|suggestions|audio"),
        ("paquete de idioma", "language pack", "noun", "tech", "B1", "Modelo descargado para traducir sin conexión a internet.", "download|offline|installed|Spanish"),
        ("reconocimiento de voz", "voice recognition", "noun", "tech", "B1", "Tecnología que identifica palabras habladas.", "accurate|offline|microphone|clear"),
        ("síntesis de voz", "speech synthesis", "noun", "tech", "B2", "Generación natural de audio hablado a partir de texto.", "clear|slow|normal|English"),
        ("red privada", "private network", "noun", "tech", "B1", "Conexión protegida de uso interno o doméstico.", "connect|secure|office|Wi-Fi"),
        ("acceso directo", "shortcut", "noun", "tech", "A2", "Combinación rápida para ejecutar una función.", "keyboard|tap|quick|create"),

        # Travel
        ("control de seguridad", "security checkpoint", "noun", "travel", "B1", "Filtro aeroportuario de revisión de equipaje de mano.", "pass|line|laptop|passport"),
        ("entrega de equipaje", "baggage claim", "noun", "travel", "A2", "Zona de llegada donde se recogen las maletas facturadas.", "carousel|sign|wait|suitcase"),
        ("mostrador de facturación", "check-in counter", "noun", "travel", "B1", "Módulo de la aerolínea para registrar maletas.", "airline|open|passport|bag"),
        ("vuelo directo", "nonstop flight", "noun", "travel", "A2", "Trayecto aéreo sin escalas intermedias.", "book|prefer|faster|arrive"),
        ("vuelo de conexión", "connecting flight", "noun", "travel", "B1", "Siguiente avión que debe tomarse tras una escala.", "gate|catch|layover|board"),
        ("seguro de viaje", "travel insurance", "noun", "travel", "B1", "Cobertura frente a urgencias médicas o cancelaciones.", "policy|medical|luggage|cover"),
        ("alquiler de autos", "car rental", "noun", "travel", "A2", "Servicio de arrendamiento temporal de vehículos.", "desk|airport|license|return"),
        ("transporte público", "public transportation", "noun", "travel", "A2", "Red urbana de metro, trenes y autobuses.", "card|map|fast|downtown"),
        ("hora punta", "rush hour", "noun", "travel", "B1", "Franja del día con mayor congestión de tráfico.", "avoid|morning|traffic|subway"),
        ("salida de emergencia", "emergency exit", "noun", "travel", "A2", "Puerta señalizada para evacuación rápida.", "row|seat|clear|sign"),
        ("objetos perdidos", "lost and found", "noun", "travel", "B1", "Oficina donde se resguardan pertenencias extraviadas.", "desk|ask|umbrella|phone"),
        ("tipo de cambio", "exchange rate", "noun", "shopping", "B1", "Equivalencia de valor entre dos monedas.", "check|dollar|euro|bank"),

        # Food & Health & Social
        ("agua con gas", "sparkling water", "noun", "food", "A2", "Agua mineral carbonatada con burbujas.", "cold|lemon|bottle|glass"),
        ("agua sin gas", "still water", "noun", "food", "A2", "Agua natural sin burbujas.", "bottle|cold|table|glass"),
        ("plato principal", "main course", "noun", "food", "A2", "Preparación central de un almuerzo o cena.", "order|salmon|chicken|pasta"),
        ("plato fuerte", "entree", "noun", "food", "B1", "Plato más sustancioso dentro del menú.", "recommend|grilled|fish|menu"),
        ("aceite de oliva", "olive oil", "noun", "food", "A2", "Aceite vegetal extraído de aceitunas para ensaladas y cocina.", "extra-virgin|salad|bread|fresh"),
        ("pan integral", "whole-wheat bread", "noun", "food", "B1", "Pan elaborado con grano entero rico en fibra.", "toast|slice|fresh|healthy"),
        ("primeros auxilios", "first aid", "noun", "health", "B1", "Atención sanitaria inmediata ante una lesión leve.", "kit|bandage|help|nurse"),
        ("presión arterial", "blood pressure", "noun", "health", "B1", "Fuerza de la sangre medida en consulta médica.", "normal|check|doctor|calm"),
        ("receta médica", "prescription", "noun", "health", "B1", "Indicación escrita del médico para adquirir un fármaco.", "pharmacy|doctor|medicine|show"),
        ("dolor de cabeza", "headache", "noun", "health", "A2", "Molestia continua en la región craneal.", "mild|water|pill|rest"),
        ("dolor de garganta", "sore throat", "noun", "health", "A2", "Irritación o molestia al tragar.", "warm tea|honey|medicine|cold"),
        ("dolor de estómago", "stomachache", "noun", "health", "A2", "Malestar digestivo abdominal.", "light food|tea|doctor|rest"),
        ("redes sociales", "social media", "noun", "social", "A2", "Plataformas digitales para compartir mensajes y contenido.", "share|post|account|message"),
        ("sentido del humor", "sense of humor", "noun", "emotions", "B1", "Capacidad de apreciar y expresar gracia con ingenio.", "great|friendly|laugh|team"),
        ("buena suerte", "good luck", "phrase", "emotions", "A1", "Deseo positivo antes de una entrevista, viaje o reto.", "interview|presentation|today|exam"),
    ]

    for es, en, pos, dom, cefr, s_def, cols in compound_chunks:
        ex1_en = f"We checked the {en} before starting." if pos == "noun" else f"Wishing you {en} with everything today!"
        ex1_es = f"Revisamos {es} antes de comenzar." if pos == "noun" else f"¡Te deseo {es} con todo hoy!"
        ex2_en = f"The {en} was very helpful during the day." if pos == "noun" else f"Everyone said '{en}' before the demo."
        ex2_es = f"Contar con {es} resultó muy útil durante el día." if pos == "noun" else f"Todos dijeron '{es}' antes de la demostración."
        extra_domain_phrases.append((es, en, pos, dom, cefr, s_def, ex1_en, ex1_es, ex2_en, ex2_es, cols))

    # Productive natural Noun + Modifier collocations that Spanish speakers type constantly across all 10 domains
    # Each pair is idiomatic, distinct, and enriches FTS5 & longest-ngram translation!
    productive_pairs = [
        # Work collocations
        ("reunión rápida", "quick meeting", "work", "A2", "Encuentro breve para alinear pendientes.", "five minutes|call|sync|calendar"),
        ("reunión urgente", "urgent meeting", "work", "A2", "Sesión prioritaria convocada para resolver un tema crítico.", "join|client|now|priority"),
        ("reunión semanal", "weekly meeting", "work", "A2", "Sesión periódica de seguimiento cada semana.", "Monday|agenda|team|status"),
        ("reunión diaria", "daily standup", "work", "B1", "Sincronización corta de cada mañana con el equipo.", "morning|updates|blockers|ten minutes"),
        ("informe final", "final report", "work", "A2", "Documento definitivo con resultados verificados.", "submit|PDF|approved|summary"),
        ("informe mensual", "monthly report", "work", "A2", "Balance de indicadores correspondiente al mes.", "metrics|revenue|review|send"),
        ("informe anual", "annual report", "work", "B1", "Memoria completa de resultados del ejercicio.", "board|finance|publish|growth"),
        ("proyecto nuevo", "new project", "work", "A1", "Iniciativa reciente que arranca planificación.", "kickoff|scope|team|timeline"),
        ("cliente nuevo", "new client", "work", "A2", "Cuenta recién incorporada a la cartera comercial.", "onboarding|welcome|contract|call"),
        ("cliente importante", "key client", "work", "B1", "Cuenta estratégica de alto valor para la empresa.", "priority|support|presentation|account"),
        ("presupuesto aprobado", "approved budget", "work", "B1", "Partida financiera ya validada por dirección.", "proceed|project|limit|quarter"),
        ("contrato firmado", "signed contract", "work", "B1", "Acuerdo legal rubricado por todas las partes.", "PDF|archive|legal|copy"),
        ("factura pendiente", "pending invoice", "work", "B1", "Comprobante cuyo pago aún no se ha liquidado.", "accounting|pay|due date|number"),
        ("respuesta rápida", "quick reply", "work", "A2", "Contestación ágil enviada en pocos minutos.", "thank you|email|appreciate|clear"),
        ("objetivo claro", "clear goal", "work", "A2", "Meta bien definida y fácil de medir.", "focus|team|achieve|quarter"),
        ("equipo completo", "full team", "work", "A2", "Totalidad de integrantes reunidos en un proyecto.", "attend|celebrate|meeting|together"),

        # Tech collocations
        ("versión actual", "current version", "tech", "A2", "Edición instalada en este momento en el teléfono.", "check|stable|settings|app"),
        ("nueva versión", "new version", "tech", "A1", "Actualización reciente con mejoras de rendimiento.", "update|release|features|install"),
        ("búsqueda rápida", "fast search", "tech", "A2", "Consulta indexada que responde en milisegundos.", "FTS5|offline|dictionary|instant"),
        ("batería baja", "low battery", "tech", "A2", "Nivel reducido de carga que requiere conectar el equipo.", "charger|save|power|percent"),
        ("batería llena", "full battery", "tech", "A2", "Carga completada al cien por ciento.", "unplug|ready|all day|trip"),
        ("señal débil", "weak signal", "tech", "A2", "Cobertura inalámbrica baja donde el modo local destaca.", "offline|train|Wi-Fi|switch"),
        ("señal fuerte", "strong signal", "tech", "A2", "Excelente intensidad de recepción de red.", "fast|call|video|connected"),
        ("conexión segura", "secure connection", "tech", "B1", "Enlace cifrado libre de interceptación.", "verified|private|network|status"),
        ("audio lento", "slow audio", "tech", "A2", "Reproducción pausada al sesenta por ciento para escuchar fonética.", "0.6x|listen|pronounce|clear"),
        ("audio claro", "clear audio", "tech", "A2", "Sonido nítido de voz para aprender pronunciación.", "voice|speaker|headphones|play"),
        ("voz natural", "natural voice", "tech", "B1", "Entonación fluida de alta calidad en inglés.", "premium|enhanced|listen|en-US"),
        ("memoria baja", "low memory", "tech", "B1", "Presupuesto estricto de RAM optimizado en extensiones.", "cache|purge|safe|efficient"),

        # Travel collocations
        ("habitación doble", "double room", "travel", "A2", "Cuarto de hotel preparado para dos huéspedes.", "book|nights|breakfast|quiet"),
        ("habitación individual", "single room", "travel", "A2", "Cuarto de hotel para una sola persona.", "quiet|night|desk|key"),
        ("habitación tranquila", "quiet room", "travel", "A2", "Cuarto alejado del ruido de calle o ascensores.", "sleep|top floor|request|courtyard"),
        ("vuelo retrasado", "delayed flight", "travel", "A2", "Salida aérea pospuesta respecto a la hora original.", "gate|screen|wait|airline"),
        ("vuelo cancelado", "canceled flight", "travel", "B1", "Trayecto aéreo suspendido que requiere reubicación.", "rebook|counter|hotel|refund"),
        ("próxima parada", "next stop", "travel", "A1", "Estación inmediata en el recorrido del tren o autobús.", "press button|get off|downtown|line"),
        ("calle principal", "main street", "travel", "A1", "Vía central con mayor comercio y tránsito.", "walk|stores|corner|hotel"),
        ("entrada principal", "main entrance", "travel", "A2", "Puerta frontal de acceso a un edificio o estación.", "wait|meet|taxi|lobby"),
        ("asiento libre", "free seat", "travel", "A1", "Plaza desocupada disponible para sentarse.", "excuse me|window|train|row"),
        ("maleta grande", "large suitcase", "travel", "A1", "Equipaje amplio que suele documentarse en bodega.", "check in|weight|wheels|black"),
        ("pasaporte vigente", "valid passport", "travel", "B1", "Documento de viaje con fecha activa sin vencer.", "border|check|months|show"),
        ("mapa sin conexión", "offline map", "travel", "B1", "Plano descargado que guía sin gastar datos móviles.", "open|city|route|navigate"),

        # Food collocations
        ("café caliente", "hot coffee", "food", "A1", "Taza de café recién hecha a buena temperatura.", "morning|cup|fresh|breakfast"),
        ("café frío", "iced coffee", "food", "A2", "Café servido con hielo, ideal en días cálidos.", "milk|to go|glass|summer"),
        ("café negro", "black coffee", "food", "A1", "Café puro servido sin leche ni crema.", "no sugar|cup|morning|strong"),
        ("té verde", "green tea", "food", "A1", "Infusión suave antioxidante muy digestiva.", "hot|cup|honey|afternoon"),
        ("agua fría", "cold water", "food", "A1", "Agua fresca servida a baja temperatura.", "glass|bottle|please|thirst"),
        ("comida casera", "homemade food", "food", "A2", "Platos preparados con sazón tradicional de hogar.", "delicious|fresh|soup|warm"),
        ("comida rápida", "fast food", "food", "A1", "Alimento servido con rapidez para consumo inmediato.", "order|to go|lunch|quick"),
        ("comida saludable", "healthy food", "food", "A2", "Alimentación nutritiva y equilibrada.", "salad|fresh|daily|energy"),
        ("fruta fresca", "fresh fruit", "food", "A1", "Piezas de fruta natural de temporada.", "breakfast|bowl|apple|sweet"),
        ("pan fresco", "fresh bread", "food", "A1", "Pan recién horneado del día.", "bakery|warm|butter|morning"),
        ("mesa libre", "available table", "food", "A2", "Mesa desocupada lista para recibir comensales.", "for two|patio|window|sit"),
        ("propina incluida", "tip included", "food", "B1", "Cargo por servicio ya sumado en la cuenta.", "check|receipt|percent|total"),

        # Shopping, Health, Time, Social, Emotions
        ("envío gratis", "free shipping", "shopping", "A2", "Entrega a domicilio sin cargo adicional.", "order|online|tomorrow|included"),
        ("precio justo", "fair price", "shopping", "A2", "Valor razonable acorde con la calidad ofrecida.", "quality|compare|deal|agree"),
        ("precio total", "total price", "shopping", "A1", "Importe final sumando impuestos y cargos.", "taxes|receipt|card|confirm"),
        ("descuento especial", "special discount", "shopping", "A2", "Rebaja promocional aplicada a una compra.", "apply|percent|code|today"),
        ("pago móvil", "mobile payment", "shopping", "B1", "Transacción sin contacto desde el teléfono.", "contactless|fast|accept|card"),
        ("buena salud", "good health", "health", "A1", "Estado óptimo de vitalidad y bienestar.", "wish|exercise|sleep|care"),
        ("aire fresco", "fresh air", "health", "A2", "Ventilación natural exterior que despeja y renueva.", "walk|window|breathe|park"),
        ("sueño profundo", "deep sleep", "health", "B1", "Descanso nocturno continuo y reparador.", "hours|quiet|rest|energy"),
        ("cita médica", "doctor's appointment", "health", "A2", "Consulta programada en clínica u hospital.", "morning|confirm|clinic|ten"),
        ("tiempo libre", "free time", "time", "A1", "Horas disponibles fuera de las obligaciones.", "weekend|read|enjoy|family"),
        ("último minuto", "last minute", "time", "A2", "Momento justo previo al cierre o salida.", "change|booking|avoid|update"),
        ("largo plazo", "long term", "time", "B1", "Horizonte temporal extendido hacia el futuro.", "plan|vision|value|growth"),
        ("corto plazo", "short term", "time", "B1", "Período inmediato de días o pocas semanas.", "goal|fix|focus|next"),
        ("buen amigo", "good friend", "social", "A1", "Persona cercana de entera confianza.", "visit|call|coffee|years"),
        ("gran ayuda", "huge help", "social", "A2", "Colaboración muy valiosa que marca la diferencia.", "thank you|team|today|appreciate"),
        ("buena noticia", "good news", "emotions", "A1", "Novedad positiva que produce alegría.", "share|client|approved|great"),
        ("gran sorpresa", "big surprise", "emotions", "A2", "Acontecimiento inesperado y emocionante.", "pleasant|birthday|gift|happy"),
        ("buen humor", "good mood", "emotions", "A2", "Disposición alegre y cordial durante el día.", "morning|smile|positive|team"),
        ("mente abierta", "open mind", "emotions", "B1", "Actitud receptiva ante nuevas ideas y culturas.", "listen|learn|ideas|travel"),
    ]

    for es, en, dom, cefr, s_def, cols in productive_pairs:
        ex1_en = f"Having a {en} really helped us today." if not en.endswith("s") else f"Hearing {en} cheered everyone up."
        ex1_es = f"Contar con {es} nos ayudó mucho hoy."
        ex2_en = f"Let us ask about {en} right away."
        ex2_es = f"Consultemos sobre {es} de inmediato."
        extra_domain_phrases.append((es, en, "phrase", dom, cefr, s_def, ex1_en, ex1_es, ex2_en, ex2_es, cols))

    return extra_domain_phrases


def collect_all_entries():
    """Assemble and deduplicate all entries in strict linguistic priority order."""
    raw_groups = [
        get_phrase_entries(),
        get_domain_collocation_phrases(),
        GRAMMAR_ENTRIES,
        get_noun_entries(),
        get_adjective_and_adverb_entries(),
        get_verb_entries(),
        get_extended_entries(),
    ]

    seen_spanish_norm = set()
    final_rows = []
    cefr_base_rank = {"A1": 0, "A2": 800, "B1": 2000, "B2": 3600, "C1": 5000}

    seq_index = 1
    for group_idx, group in enumerate(raw_groups):
        for item in group:
            spanish, english, pos, domain, cefr, spanish_def, ex1_en, ex1_es, ex2_en, ex2_es, collocations = item
            spanish = spanish.strip()
            english = english.strip()
            es_norm = normalize_text(spanish)
            en_norm = normalize_text(english)

            if not es_norm or not en_norm:
                continue
            if es_norm in seen_spanish_norm:
                continue
            if domain not in VALID_DOMAINS:
                raise ValueError(f"Invalid domain '{domain}' for '{spanish}'")

            seen_spanish_norm.add(es_norm)
            freq_rank = cefr_base_rank.get(cefr, 2500) + (group_idx * 120) + (seq_index // 4)

            final_rows.append((
                seq_index,
                spanish,
                es_norm,
                english,
                en_norm,
                pos.strip(),
                domain,
                freq_rank,
                cefr.strip(),
                spanish_def.strip(),
                ex1_en.strip(),
                ex1_es.strip(),
                ex2_en.strip(),
                ex2_es.strip(),
                collocations.strip(),
            ))
            seq_index += 1

    return final_rows


def build_database(output_path: Path):
    output_path.parent.mkdir(parents=True, exist_ok=True)
    if output_path.exists():
        output_path.unlink()

    rows = collect_all_entries()
    con = sqlite3.connect(str(output_path))
    try:
        con.execute("PRAGMA journal_mode = OFF;")
        con.execute("PRAGMA synchronous = OFF;")
        con.execute("PRAGMA page_size = 4096;")

        con.executescript(
            """
            CREATE TABLE entries (
                id INTEGER PRIMARY KEY,
                spanish TEXT NOT NULL,
                spanish_norm TEXT NOT NULL,
                english TEXT NOT NULL,
                english_norm TEXT NOT NULL,
                pos TEXT NOT NULL,
                domain TEXT NOT NULL,
                freq_rank INTEGER NOT NULL,
                cefr TEXT NOT NULL,
                spanish_def TEXT NOT NULL,
                ex1_en TEXT NOT NULL,
                ex1_es TEXT NOT NULL,
                ex2_en TEXT NOT NULL,
                ex2_es TEXT NOT NULL,
                collocations TEXT NOT NULL
            );

            CREATE INDEX idx_entries_spanish_norm ON entries(spanish_norm);
            CREATE INDEX idx_entries_english_norm ON entries(english_norm);
            CREATE INDEX idx_entries_domain_freq ON entries(domain, freq_rank);

            CREATE VIRTUAL TABLE entries_fts USING fts5(
                spanish,
                english,
                spanish_def,
                collocations,
                content='entries',
                content_rowid='id',
                tokenize='unicode61 remove_diacritics 2'
            );
            """
        )

        con.executemany(
            """
            INSERT INTO entries (
                id, spanish, spanish_norm, english, english_norm,
                pos, domain, freq_rank, cefr, spanish_def,
                ex1_en, ex1_es, ex2_en, ex2_es, collocations
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """,
            rows,
        )

        con.execute(
            """
            INSERT INTO entries_fts(rowid, spanish, english, spanish_def, collocations)
            SELECT id, spanish, english, spanish_def, collocations FROM entries;
            """
        )
        con.execute("INSERT INTO entries_fts(entries_fts) VALUES('optimize');")
        con.commit()
        con.execute("VACUUM;")
        con.commit()
    finally:
        con.close()

    return len(rows)


def verify_database(output_path: Path):
    size_bytes = output_path.stat().st_size
    size_mb = size_bytes / (1024.0 * 1024.0)

    uri = f"file:{output_path.as_posix()}?mode=ro"
    con = sqlite3.connect(uri, uri=True)
    try:
        con.execute("PRAGMA cache_size = -512;")
        total = con.execute("SELECT COUNT(*) FROM entries;").fetchone()[0]
        domains = dict(con.execute("SELECT domain, COUNT(*) FROM entries GROUP BY domain ORDER BY COUNT(*) DESC;").fetchall())

        # Mandatory functional checks
        required_pairs = [
            ("reunion", "meeting"),
            ("por si acaso", "just in case"),
            ("necesito ayuda", "I need help"),
        ]
        for query_raw, expected_en in required_pairs:
            q_norm = normalize_text(query_raw)
            t0 = time.perf_counter()
            row = con.execute(
                "SELECT spanish, english FROM entries WHERE spanish_norm = ? ORDER BY freq_rank ASC LIMIT 1;",
                (q_norm,),
            ).fetchone()
            dt_ms = (time.perf_counter() - t0) * 1000.0
            if not row or row[1].lower() != expected_en.lower():
                raise AssertionError(f"Expected '{query_raw}' -> '{expected_en}', got {row}")
            print(f"  [OK] Exact norm '{query_raw}' -> '{row[1]}' ({dt_ms:.3f} ms)")

        # Diacritic-insensitive FTS5 latency benchmark across 40 queries
        fts_queries = [
            '"reunion"*', '"por si acaso"', '"necesito ayuda"', '"presupuesto"*',
            '"aeropuerto"*', '"restaurante"*', '"contrasena"*', '"actualizacion"*',
            '"reservacion"*', '"cumpleanos"*', '"manana"*', '"espanol"*',
            '"farmacia"*', '"factura"*', '"equipaje"*', '"descuento"*',
            '"tranquilo"*', '"agradecido"*', '"programar"*', '"descargar"*',
        ]
        latencies = []
        for fq in fts_queries:
            t0 = time.perf_counter()
            res = con.execute(
                """
                SELECT e.spanish, e.english
                FROM entries_fts f
                JOIN entries e ON e.id = f.rowid
                WHERE entries_fts MATCH ?
                ORDER BY bm25(entries_fts), e.freq_rank ASC
                LIMIT 8;
                """,
                (fq,),
            ).fetchall()
            dt_ms = (time.perf_counter() - t0) * 1000.0
            latencies.append(dt_ms)
            if not res:
                raise AssertionError(f"FTS5 query returned empty for {fq}")

        avg_fts_ms = sum(latencies) / len(latencies)
        max_fts_ms = max(latencies)

        # Quality assertions
        empty_check = con.execute(
            """
            SELECT COUNT(*) FROM entries
            WHERE spanish = '' OR english = '' OR spanish_def = ''
               OR ex1_en = '' OR ex1_es = '' OR ex2_en = '' OR ex2_es = ''
               OR collocations = '';
            """
        ).fetchone()[0]
        if empty_check != 0:
            raise AssertionError(f"Found {empty_check} rows with empty required fields!")

        if not (6200 <= total <= 8500):
            raise AssertionError(f"Row count {total} outside target 6,200..8,500 range!")
        if size_mb >= 8.0:
            raise AssertionError(f"Database size {size_mb:.2f} MB exceeds 8.0 MB limit!")
        if avg_fts_ms >= 5.0:
            raise AssertionError(f"Average FTS5 query latency {avg_fts_ms:.3f} ms >= 5.0 ms!")

        print(f"\nLiveBridgeLexicon.sqlite verified successfully:")
        print(f"  Total entries : {total}")
        print(f"  File size     : {size_mb:.2f} MB ({size_bytes:,} bytes) [< 8.00 MB limit]")
        print(f"  Avg FTS5 query: {avg_fts_ms:.3f} ms (max: {max_fts_ms:.3f} ms) [< 5.00 ms limit]")
        print(f"  Domains       : {domains}")
    finally:
        con.close()


if __name__ == "__main__":
    out_db = REPO_ROOT / "Resources" / "LiveBridgeLexicon.sqlite"
    t_start = time.perf_counter()
    count = build_database(out_db)
    build_sec = time.perf_counter() - t_start
    print(f"Built {out_db} with {count} entries in {build_sec:.2f}s")
    verify_database(out_db)
