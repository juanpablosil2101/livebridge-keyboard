"""Comprehensive bilingual adjectives (with gender/plural inflection) and adverbs across all 10 domains."""

# Adjective spec:
# (es_masc, es_fem_or_None, english, domain, cefr, spanish_def, collocations, include_plurals_bool)
# When es_fem_or_None is None, the adjective is invariable in gender (e.g. 'grande', 'importante', 'fácil').

ADJECTIVE_SPECS = [
    # General
    ("grande", None, "big", "general", "A1", "De tamaño, volumen o importancia superior a lo común.", "house|change|opportunity|step", True),
    ("pequeño", "pequeña", "small", "general", "A1", "De dimensiones reducidas o tamaño compacto.", "detail|group|change|bag", True),
    ("nuevo", "nueva", "new", "general", "A1", "Recién creado, estrenado o incorporado.", "version|project|idea|message", True),
    ("viejo", "vieja", "old", "general", "A1", "Con muchos años de existencia o uso anterior.", "friend|version|building|habit", True),
    ("bueno", "buena", "good", "general", "A1", "De calidad positiva, útil o adecuado.", "idea|news|point|option", True),
    ("malo", "mala", "bad", "general", "A1", "Desfavorable, deficiente o poco conveniente.", "signal|weather|connection|habit", True),
    ("mejor", None, "better", "general", "A1", "Superior en calidad o conveniencia respecto a otro.", "option|way|price|result", True),
    ("peor", None, "worse", "general", "A2", "De calidad o resultado inferior a otro.", "case|traffic|delay|option", True),
    ("mayor", None, "greater", "general", "A2", "Más grande en tamaño, edad o relevancia.", "impact|detail|priority|care", True),
    ("menor", None, "minor", "general", "A2", "De poca gravedad o inferior en cantidad.", "issue|change|cost|detail", True),
    ("alto", "alta", "high", "general", "A1", "De gran estatura, nivel o intensidad.", "quality|priority|level|speed", True),
    ("bajo", "baja", "low", "general", "A1", "De poca altura, costo o consumo.", "cost|latency|battery|risk", True),
    ("largo", "larga", "long", "time", "A1", "De mucha extensión en espacio o duración.", "flight|term|day|list", True),
    ("corto", "corta", "short", "time", "A1", "Breve en duración o de poca longitud.", "call|break|message|walk", True),
    ("rápido", "rápida", "fast", "general", "A1", "Que actúa o responde en muy poco tiempo.", "reply|delivery|connection|search", True),
    ("lento", "lenta", "slow", "general", "A1", "Que avanza con poca velocidad o ritmo pausado.", "speed|audio|network|traffic", True),
    ("fácil", None, "easy", "general", "A1", "Que se comprende o realiza sin gran esfuerzo.", "step|guide|access|way", True),
    ("difícil", None, "difficult", "general", "A1", "Que exige habilidad, cuidado o esfuerzo adicional.", "question|decision|task|case", True),
    ("sencillo", "sencilla", "simple", "general", "A2", "Claro, directo y sin complicaciones innecesarias.", "solution|design|rule|answer", True),
    ("complejo", "compleja", "complex", "work", "B1", "Compuesto de varios factores que requieren análisis.", "system|problem|project|case", True),
    ("claro", "clara", "clear", "general", "A1", "Fácil de entender, nítido o luminoso.", "explanation|goal|audio|example", True),
    ("oscuro", "oscura", "dark", "tech", "A2", "Con poca luz o de tonalidad intensa.", "mode|screen|blue|night", True),
    ("cierto", "cierta", "true", "general", "A2", "Verdadero, seguro o comprobado.", "fact|story|level|point", True),
    ("falso", "falsa", "false", "general", "A2", "Inexacto o contrario a la realidad.", "alarm|statement|data|signal", True),
    ("posible", None, "possible", "general", "A1", "Que puede realizarse o suceder.", "date|solution|soon|option", True),
    ("imposible", None, "impossible", "general", "A2", "Que no puede ocurrir o llevarse a cabo.", "deadline|access|task|now", False),
    ("necesario", "necesaria", "necessary", "general", "A2", "Indispensable para cumplir un fin.", "step|time|update|document", True),
    ("útil", None, "useful", "general", "A1", "Que aporta provecho o facilita una tarea.", "tool|advice|information|phrase", True),
    ("práctico", "práctica", "practical", "general", "A2", "Funcional y aplicable directamente a la realidad.", "example|guide|design|tip", True),
    ("importante", None, "important", "general", "A1", "De gran valor, peso o trascendencia.", "meeting|message|detail|point", True),
    ("principal", None, "main", "general", "A2", "Que ocupa el primer lugar en importancia.", "goal|entrance|office|reason", True),
    ("especial", None, "special", "general", "A1", "Singular, dedicado o fuera de lo ordinario.", "offer|guest|care|request", True),
    ("normal", None, "normal", "general", "A1", "Habitual, corriente o a velocidad estándar.", "speed|voice|hours|mode", True),
    ("común", None, "common", "general", "A2", "Compartido por varios o frecuente en el uso.", "question|goal|sense|phrase", True),
    ("diferente", None, "different", "general", "A1", "Que no es igual a otro elemento.", "option|approach|color|time", True),
    ("igual", None, "equal", "general", "A1", "De la misma naturaleza, cantidad o valor.", "value|access|terms|size", True),
    ("parecido", "parecida", "similar", "general", "A2", "Que guarda semejanza con otra cosa.", "case|result|style|idea", True),
    ("exacto", "exacta", "exact", "general", "A2", "Preciso, fiel y sin margen de error.", "address|time|amount|copy", True),
    ("correcto", "correcta", "correct", "general", "A1", "Libre de errores y conforme a las reglas.", "answer|format|number|code", True),
    ("completo", "completa", "complete", "general", "A2", "Íntegro, terminado y con todas sus partes.", "list|guide|report|access", True),
    ("lleno", "llena", "full", "general", "A1", "Ocupado hasta su capacidad máxima.", "flight|hotel|battery|schedule", True),
    ("vacío", "vacía", "empty", "general", "A2", "Sin contenido ni ocupantes en su interior.", "room|folder|glass|cart", True),
    ("abierto", "abierta", "open", "general", "A1", "Destrabado, en horario de atención o receptivo.", "store|door|question|account", True),
    ("cerrado", "cerrada", "closed", "general", "A1", "Que no está abierto al público o ya concluyó.", "office|gate|deal|ticket", True),
    ("limpio", "limpia", "clean", "general", "A1", "Libre de suciedad o diseñado con claridad.", "room|code|table|interface", True),
    ("sucio", "sucia", "dirty", "general", "A2", "Manchado o pendiente de limpieza.", "floor|plate|towel|window", False),
    ("libre", None, "free", "general", "A1", "Desocupado en agenda o sin restricciones.", "time|seat|day|table", True),
    ("propio", "propia", "own", "general", "A2", "Perteneciente de manera exclusiva a alguien.", "device|pace|account|team", True),
    ("real", None, "real", "general", "A1", "Verdadero, auténtico y existente.", "time|example|world|impact", True),
    ("total", None, "total", "general", "A2", "Resultante de sumar todas las partes.", "amount|cost|privacy|duration", False),
    ("general", None, "general", "general", "A2", "Común a la mayoría o no específico.", "overview|rule|manager|idea", False),
    ("personal", None, "personal", "general", "A1", "Propio de un individuo particular.", "account|data|opinion|phone", True),
    ("público", "pública", "public", "general", "A2", "Accesible para toda la población.", "transit|network|park|event", True),
    ("privado", "privada", "private", "tech", "A2", "Reservado y protegido frente a terceros.", "message|room|key|mode", True),

    # Work
    ("urgente", None, "urgent", "work", "A2", "Que requiere atención o respuesta inmediata.", "meeting|request|call|update", True),
    ("disponible", None, "available", "work", "A1", "Listo para usarse o con horario libre.", "slot|option|agent|seat", True),
    ("ocupado", "ocupada", "busy", "work", "A1", "Con muchas tareas o sin espacio libre.", "day|schedule|line|week", True),
    ("listo", "lista", "ready", "work", "A1", "Preparado por completo para comenzar o entregarse.", "report|draft|team|order", True),
    ("preparado", "preparada", "prepared", "work", "A2", "Con la formación o materiales dispuestos de antemano.", "team|presentation|answer|plan", True),
    ("pendiente", None, "pending", "work", "B1", "Que aún aguarda revisión, pago o cierre.", "task|invoice|approval|review", True),
    ("confirmado", "confirmada", "confirmed", "work", "A2", "Verificado y asegurado oficialmente.", "flight|booking|date|guest", True),
    ("aprobado", "aprobada", "approved", "work", "B1", "Que cuenta con autorización formal.", "budget|proposal|contract|design", True),
    ("firmado", "firmada", "signed", "work", "B1", "Rubricado legal o digitalmente.", "contract|agreement|copy|PDF", True),
    ("profesional", None, "professional", "work", "A2", "Realizado con rigor, ética y competencia laboral.", "tone|service|growth|advice", True),
    ("eficiente", None, "efficient", "work", "B1", "Que logra grandes resultados con pocos recursos.", "process|engine|team|method", True),
    ("eficaz", None, "effective", "work", "B1", "Que produce exactamente el efecto esperado.", "strategy|solution|treatment|plan", True),
    ("productivo", "productiva", "productive", "work", "B1", "Que rinde frutos valiosos y avances concretos.", "meeting|week|session|morning", True),
    ("confiable", None, "reliable", "work", "B1", "Digno de confianza por su estabilidad constante.", "partner|system|data|source", True),
    ("responsable", None, "responsible", "work", "A2", "Cumplidor de sus deberes o encargado de un área.", "leader|person|team|choice", True),
    ("puntual", None, "punctual", "work", "B1", "Que llega o entrega exactamente a la hora convenida.", "arrival|delivery|train|service", True),
    ("flexible", None, "flexible", "work", "A2", "Que se adapta fácilmente a cambios de horario.", "schedule|plan|hours|option", True),
    ("remoto", "remota", "remote", "work", "B1", "Que se realiza a distancia mediante herramientas digitales.", "work|team|meeting|access", True),
    ("presencial", None, "in-person", "work", "B1", "Que requiere asistencia física en el mismo lugar.", "event|workshop|interview|meeting", True),
    ("anual", None, "annual", "work", "B1", "Que sucede o se calcula una vez cada año.", "report|budget|review|plan", True),
    ("mensual", None, "monthly", "work", "A2", "Correspondiente a cada mes del calendario.", "payment|summary|fee|goal", True),
    ("semanal", None, "weekly", "work", "A2", "Que se realiza o repite cada semana.", "sync|update|schedule|progress", True),
    ("diario", "diaria", "daily", "work", "A2", "Correspondiente a todos los días.", "routine|standup|practice|limit", True),
    ("financiero", "financiera", "financial", "work", "B1", "Relativo a la gestión de dinero, banca o presupuestos.", "report|plan|goal|audit", True),
    ("comercial", None, "commercial", "work", "B1", "Relacionado con ventas, clientes y mercado.", "proposal|agreement|center|team", True),
    ("legal", None, "legal", "work", "B1", "Conforme a la ley o propio del área jurídica.", "review|team|document|terms", True),
    ("oficial", None, "official", "work", "A2", "Emitido por una autoridad o canal reconocido.", "receipt|website|release|guide", True),
    ("ejecutivo", "ejecutiva", "executive", "work", "B1", "Conciso y enfocado en decisiones de dirección.", "summary|board|room|role", True),
    ("estratégico", "estratégica", "strategic", "work", "B2", "Clave para alcanzar objetivos a largo plazo.", "plan|partner|goal|decision", True),
    ("adicional", None, "additional", "work", "B1", "Que se suma o agrega a lo ya existente.", "cost|info|time|support", True),
    ("necesitado", "necesitada", "needed", "work", "B1", "Requerido para completar una etapa.", "support|resource|approval|time", False),

    # Tech
    ("nativo", "nativa", "native", "tech", "B1", "Desarrollado directamente para el sistema o hablante.", "speaker|app|framework|voice", True),
    ("local", None, "local", "tech", "A2", "Ejecutado en el propio dispositivo o propio de la ciudad.", "database|food|time|storage", True),
    ("digital", None, "digital", "tech", "A2", "En formato electrónico, sin papel físico.", "menu|receipt|signature|wallet", True),
    ("automático", "automática", "automatic", "tech", "A2", "Que opera por sí mismo sin intervención manual.", "backup|translation|update|mode", True),
    ("manual", None, "manual", "tech", "B1", "Controlado directamente por la acción del usuario.", "selection|check|setting|mode", False),
    ("inalámbrico", "inalámbrica", "wireless", "tech", "B1", "Que transmite energía o datos sin cables.", "network|charger|headphones|mouse", True),
    ("compatible", None, "compatible", "tech", "B1", "Que funciona correctamente junto con otro sistema.", "device|version|adapter|format", True),
    ("seguro", "segura", "secure", "tech", "A2", "Protegido contra riesgos o completamente convencido.", "field|connection|trip|place", True),
    ("estable", None, "stable", "tech", "B1", "Firme, sin caídas ni variaciones bruscas.", "version|connection|release|system", True),
    ("ligero", "ligera", "lightweight", "tech", "B1", "De poco peso físico o mínimo consumo de memoria.", "jacket|engine|laptop|lunch", True),
    ("portátil", None, "portable", "tech", "B1", "Fácil de llevar de un sitio a otro.", "charger|speaker|device|drive", False),
    ("inteligente", None, "smart", "tech", "A2", "Con capacidad contextual adaptativa o ingenio.", "bar|suggestion|phone|choice", True),
    ("instantáneo", "instantánea", "instant", "tech", "B1", "Que responde en el acto sin espera perceptible.", "search|translation|reply|access", True),
    ("preciso", "precisa", "accurate", "tech", "B1", "Riguroso y fiel al sentido original.", "translation|data|estimate|result", True),
    ("actualizado", "actualizada", "updated", "tech", "A2", "Al día con los cambios más recientes.", "version|file|list|app", True),
    ("conectado", "conectada", "connected", "tech", "A2", "Enlazado activamente a una red o equipo.", "device|team|user|speaker", True),
    ("instalado", "instalada", "installed", "tech", "A2", "Descargado y listo para ejecutarse en el sistema.", "pack|voice|app|version", True),
    ("gratuito", "gratuita", "free of charge", "tech", "A2", "Que no tiene ningún costo para el usuario.", "access|update|service|wifi", True),

    # Travel
    ("cercano", "cercana", "nearby", "travel", "A2", "Situado a corta distancia del punto actual.", "station|pharmacy|hotel|cafe", True),
    ("lejano", "lejana", "distant", "travel", "B1", "Ubicado a gran distancia.", "city|country|view|future", True),
    ("directo", "directa", "direct", "travel", "A2", "Sin escalas intermedias ni rodeos.", "flight|train|link|message", True),
    ("internacional", None, "international", "travel", "A2", "Que involucra a dos o más países.", "airport|flight|card|team", True),
    ("nacional", None, "domestic", "travel", "A2", "Propio del mismo país sin cruzar fronteras.", "flight|terminal|market|park", True),
    ("cómodo", "cómoda", "comfortable", "travel", "A2", "Que proporciona bienestar y descanso agradable.", "seat|room|shoes|chair", True),
    ("incómodo", "incómoda", "uncomfortable", "travel", "B1", "Que produce molestia física o tensión social.", "chair|silence|shoe|delay", False),
    ("tranquilo", "tranquila", "quiet", "travel", "A2", "Pacífico, silencioso y libre de agitación.", "room|street|place|afternoon", True),
    ("ruidoso", "ruidosa", "noisy", "travel", "A2", "Con exceso de sonido o bullicio alrededor.", "street|avenue|room|engine", True),
    ("soleado", "soleada", "sunny", "travel", "A2", "Con cielo despejado y abundante luz solar.", "day|morning|beach|weather", True),
    ("nublado", "nublada", "cloudy", "travel", "A2", "Con el cielo cubierto de nubes.", "sky|afternoon|morning|day", False),
    ("lluvioso", "lluviosa", "rainy", "travel", "A2", "Con lluvias frecuentes durante la jornada.", "season|day|evening|week", False),
    ("pesado", "pesada", "heavy", "travel", "A2", "De mucho peso o difícil de cargar.", "suitcase|traffic|rain|box", True),
    ("perdido", "perdida", "lost", "travel", "A2", "Extraviado o sin saber cómo llegar.", "luggage|key|call|item", True),
    ("retrasado", "retrasada", "delayed", "travel", "A2", "Que sale o llega más tarde de la hora fijada.", "flight|train|bus|order", True),
    ("siguiente", None, "next", "travel", "A1", "Que viene inmediatamente después en orden o tiempo.", "stop|step|slide|week", True),
    ("anterior", None, "previous", "time", "A2", "Que ocurrió o estuvo justo antes.", "version|page|slide|day", True),
    ("actual", None, "current", "time", "A2", "Correspondiente al momento presente.", "location|status|version|month", True),
    ("reciente", None, "recent", "time", "A2", "Sucedido hace muy poco tiempo.", "update|change|trip|message", True),
    ("frecuente", None, "frequent", "time", "B1", "Que se repite a menudo.", "traveler|question|use|update", True),
    ("puntual", None, "on-time", "time", "B1", "Exacto respecto al horario previsto.", "departure|flight|train|start", False),

    # Food
    ("caliente", None, "hot", "food", "A1", "A temperatura elevada, recién preparado.", "coffee|soup|tea|meal", True),
    ("frío", "fría", "cold", "food", "A1", "A baja temperatura o refrescante.", "water|drink|weather|brew", True),
    ("tibio", "tibia", "warm", "food", "A2", "Templado, ni muy frío ni muy caliente.", "water|bread|welcome|jacket", True),
    ("fresco", "fresca", "fresh", "food", "A1", "Recién cosechado, natural o ligeramente frío.", "fruit|fish|air|salad", True),
    ("delicioso", "deliciosa", "delicious", "food", "A1", "De sabor extraordinariamente agradable.", "dinner|food|dessert|coffee", True),
    ("rico", "rica", "tasty", "food", "A1", "Sabroso al paladar o abundante en nutrientes.", "dish|lunch|sauce|breakfast", True),
    ("dulce", None, "sweet", "food", "A1", "Con sabor parecido al azúcar o la miel.", "dessert|fruit|tea|wine", True),
    ("salado", "salada", "salty", "food", "A2", "Con sabor pronunciado a sal.", "soup|snack|cheese|sauce", True),
    ("picante", None, "spicy", "food", "A2", "Que produce sensación de ardor aromático en boca.", "sauce|food|dish|pepper", True),
    ("amargo", "amarga", "bitter", "food", "B1", "De sabor intenso sin dulzor, como cacao puro.", "coffee|chocolate|tea|taste", False),
    ("ácido", "ácida", "sour", "food", "B1", "De sabor cítrico como el limón.", "lemon|apple|juice|sauce", False),
    ("suave", None, "mild", "food", "A2", "Delicado al tacto o poco condimentado.", "flavor|sauce|cheese|voice", True),
    ("fuerte", None, "strong", "food", "A1", "Intenso en sabor, señal o resistencia física.", "coffee|signal|password|wind", True),
    ("saludable", None, "healthy", "health", "A2", "Beneficioso para conservar una buena salud.", "food|habit|breakfast|routine", True),
    ("casero", "casera", "homemade", "food", "A2", "Elaborado de forma artesanal como en casa.", "soup|bread|dessert|food", True),
    ("vegetariano", "vegetariana", "vegetarian", "food", "A2", "Preparado sin ningún tipo de carne.", "menu|dish|option|lunch", True),
    ("asado", "asada", "roasted", "food", "B1", "Cocinado al horno o a las brasas.", "chicken|vegetables|coffee|meat", True),
    ("frito", "frita", "fried", "food", "A2", "Cocinado en aceite caliente.", "egg|potatoes|rice|fish", True),

    # Shopping
    ("caro", "cara", "expensive", "shopping", "A1", "De precio elevado respecto a la media.", "hotel|ticket|flight|restaurant", True),
    ("barato", "barata", "cheap", "shopping", "A1", "De precio bajo o muy accesible.", "fare|flight|option|ticket", True),
    ("económico", "económica", "affordable", "shopping", "A2", "De buen precio y razonable para el presupuesto.", "plan|hotel|menu|car", True),
    ("gratis", None, "free", "shopping", "A1", "Sin costo alguno de compra o envío.", "shipping|entry|sample|app", False),
    ("incluido", "incluida", "included", "shopping", "A2", "Comprendido ya dentro del precio total.", "breakfast|tax|tip|shipping", True),
    ("agotado", "agotada", "sold out", "shopping", "B1", "Sin unidades disponibles para venta o exhausto.", "ticket|size|model|item", True),
    ("mediano", "mediana", "medium", "shopping", "A2", "De talla o término intermedio.", "size|coffee|shirt|box", True),
    ("moderno", "moderna", "modern", "shopping", "A1", "De diseño actual y contemporáneo.", "design|hotel|office|city", True),
    ("clásico", "clásica", "classic", "shopping", "A2", "Tradicional y de estilo atemporal.", "style|music|jacket|dish", True),
    ("elegante", None, "elegant", "shopping", "A2", "Distinguido, de buen gusto y presentación cuidada.", "dress|restaurant|shirt|design", True),
    ("usado", "usada", "used", "shopping", "A2", "De segunda mano o empleado previamente.", "car|book|device|item", True),
    ("original", None, "original", "shopping", "A2", "Auténtico de fábrica o novedoso.", "receipt|box|charger|idea", True),
    ("azul", None, "blue", "shopping", "A1", "Del color del cielo despejado o el mar.", "shirt|button|pen|jacket", True),
    ("negro", "negra", "black", "shopping", "A1", "Del color más oscuro, habitual en ropa formal.", "coffee|suitcase|jacket|shoes", True),
    ("blanco", "blanca", "white", "shopping", "A1", "Del color claro de la nieve o el papel.", "shirt|wine|paper|wall", True),
    ("rojo", "roja", "red", "shopping", "A1", "De color vivo como el tomate o la señal de alto.", "wine|light|button|apple", True),
    ("verde", None, "green", "shopping", "A1", "Del color de las hojas frescas o señal de avance.", "tea|salad|light|park", True),
    ("gris", None, "gray", "shopping", "A2", "De tono neutro entre blanco y negro.", "coat|backpack|sky|card", True),
    ("amarillo", "amarilla", "yellow", "shopping", "A1", "De color brillante como el limón o un taxi.", "taxi|line|light|shirt", True),

    # Health & Emotions & Social
    ("sano", "sana", "healthy", "health", "A2", "En buen estado físico y sin enfermedad.", "body|diet|life|habit", True),
    ("enfermo", "enferma", "sick", "health", "A1", "Que padece una afección o malestar de salud.", "day|leave|feel|child", True),
    ("cansado", "cansada", "tired", "emotions", "A1", "Con falta de fuerzas tras trabajo o viaje.", "eyes|voice|traveler|day", True),
    ("débil", None, "weak", "health", "A2", "Con poca fuerza física o escasa intensidad de señal.", "signal|tea|voice|battery", True),
    ("médico", "médica", "medical", "health", "A2", "Perteneciente a la medicina o atención clínica.", "center|prescription|advice|care", True),
    ("sensible", None, "sensitive", "health", "B1", "Que reacciona con facilidad o requiere confidencialidad.", "data|skin|topic|field", True),
    ("grave", None, "serious", "health", "B1", "De consideración importante que exige cuidado.", "error|symptom|case|issue", True),
    ("leve", None, "mild", "health", "B1", "De poca intensidad o fácil recuperación.", "fever|pain|delay|cold", True),
    ("feliz", None, "happy", "emotions", "A1", "Que siente dicha, alegría o satisfacción.", "birthday|client|team|day", True),
    ("contento", "contenta", "glad", "emotions", "A1", "Satisfecho y de buen ánimo por algo.", "team|result|client|news", True),
    ("triste", None, "sad", "emotions", "A1", "Apenado o melancólico ante una noticia.", "news|story|moment|farewell", True),
    ("preocupado", "preocupada", "worried", "emotions", "A2", "Inquieto ante un posible inconveniente.", "look|message|parent|client", True),
    ("nervioso", "nerviosa", "nervous", "emotions", "A2", "Inquieto antes de una entrevista o presentación.", "speaker|laugh|wait|interview", True),
    ("emocionado", "emocionada", "excited", "emotions", "A2", "Lleno de ilusión positiva por un evento.", "team|voice|crowd|guest", True),
    ("orgulloso", "orgullosa", "proud", "emotions", "B1", "Satisfecho con honor por un logro conseguido.", "parent|team|moment|work", True),
    ("agradecido", "agradecida", "grateful", "emotions", "B1", "Que reconoce con estima la ayuda recibida.", "message|client|heart|note", True),
    ("sorprendido", "sorprendida", "surprised", "emotions", "A2", "Asombrado ante un hecho inesperado.", "face|look|guest|reaction", True),
    ("seguro de", "segura de", "confident about", "emotions", "B1", "Con firmeza y confianza en una decisión.", "decision|answer|plan|step", False),
    ("amable", None, "kind", "social", "A1", "Cortés, atento y agradable en el trato.", "words|message|host|gesture", True),
    ("educado", "educada", "polite", "social", "A2", "Respetuoso de las normas de cortesía.", "reply|request|manner|guest", True),
    ("sincero", "sincera", "honest", "social", "A2", "Franco, veraz y sin fingimiento.", "feedback|opinion|talk|thanks", True),
    ("simpático", "simpática", "friendly", "social", "A2", "Cercano, cordial y de trato agradable.", "staff|neighbor|smile|driver", True),
    ("paciente", None, "patient", "emotions", "A2", "Que sabe esperar o explicar sin perder la calma.", "teacher|listener|support|wait", True),
    ("justo", "justa", "fair", "work", "B1", "Equitativo, razonable o exacto.", "price|deal|agreement|share", True),
    ("curioso", "curiosa", "curious", "emotions", "A2", "Que despierta interés o desea aprender.", "fact|question|mind|detail", True),
    ("agradable", None, "pleasant", "social", "A2", "Grato y acogedor para los sentidos o el trato.", "surprise|trip|weather|talk", True),
]

ADVERB_SPECS = [
    ("rápidamente", "quickly", "general", "A2", "Con gran velocidad y sin perder tiempo.", "reply|solve|load|move"),
    ("lentamente", "slowly", "general", "A2", "De manera pausada para facilitar la comprensión.", "speak|listen|pronounce|walk"),
    ("fácilmente", "easily", "general", "A2", "Sin dificultad ni pasos complicados.", "find|translate|understand|open"),
    ("claramente", "clearly", "work", "A2", "De modo nítido y sin ambigüedades.", "explain|hear|written|see"),
    ("realmente", "really", "general", "A1", "En verdad o en un grado muy notable.", "helpful|good|appreciate|fast"),
    ("actualmente", "currently", "work", "B1", "En el momento presente o etapa actual.", "working|available|testing|living"),
    ("recientemente", "recently", "time", "B1", "Hace poco tiempo, en fecha cercana.", "updated|launched|joined|visited"),
    ("finalmente", "finally", "time", "A2", "Al concluir un proceso o tras una espera.", "arrived|solved|agreed|ready"),
    ("generalmente", "generally", "general", "B1", "En la mayoría de las ocasiones habituales.", "open|works|available|agree"),
    ("normalmente", "normally", "time", "A2", "De acuerdo con la costumbre o rutina ordinaria.", "start|takes|open|use"),
    ("usualmente", "usually", "time", "A2", "Con frecuencia habitual en la rutina.", "meet|work|eat|arrive"),
    ("especialmente", "especially", "general", "A2", "De manera particular o sobre todo.", "useful|important|designed|today"),
    ("exactamente", "exactly", "general", "A2", "Con precisión absoluta, sin desviación.", "what|same|right|ten"),
    ("directamente", "directly", "work", "B1", "Sin intermediarios ni pasos intermedios.", "send|go|speak|connect"),
    ("completamente", "completely", "general", "A2", "En su totalidad, al cien por ciento.", "offline|free|ready|clear"),
    ("totalmente", "totally", "general", "A2", "Por entero y sin reservas.", "agree|private|understand|safe"),
    ("probablemente", "probably", "general", "A2", "Con alta verosimilitud de ocurrir.", "arrive|best|tomorrow|ready"),
    ("posiblemente", "possibly", "general", "B1", "Quizá, dentro de lo que cabe esperar.", "later|tomorrow|help|best"),
    ("afortunadamente", "fortunately", "emotions", "B1", "Por buena suerte o circunstancia favorable.", "saved|arrived|no damage|offline"),
    ("lamentablemente", "unfortunately", "emotions", "B1", "Por desgracia, al comunicar un inconveniente.", "delayed|closed|cannot|sold out"),
    ("sinceramente", "honestly", "social", "B1", "Con total franqueza y transparencia.", "think|prefer|appreciate|speaking"),
    ("prácticamente", "practically", "general", "B1", "Casi por completo en la práctica.", "ready|instant|done|zero"),
    ("aproximadamente", "approximately", "time", "B1", "Alrededor de una cifra u hora estimada.", "twenty|minutes|two hours|fifty"),
    ("inmediatamente", "immediately", "work", "B1", "Al instante, sin ninguna demora.", "stop|purge|reply|start"),
    ("frecuentemente", "frequently", "time", "B1", "Con repetición asidua.", "asked|used|travel|updated"),
    ("constantemente", "constantly", "work", "B1", "De manera continua y perseverante.", "improving|checking|learning|changing"),
    ("perfectamente", "perfectly", "general", "A2", "De forma impecable y sin fallos.", "works|clear|fine|understand"),
    ("correctamente", "correctly", "tech", "A2", "Sin errores y según lo esperado.", "configured|spelled|working|saved"),
    ("automáticamente", "automatically", "tech", "B1", "Por acción directa del propio sistema.", "switches|saves|detects|updates"),
    ("localmente", "locally", "tech", "B1", "Dentro del propio teléfono sin salir a internet.", "processed|stored|runs|cached"),
    ("personalmente", "personally", "social", "B1", "En persona o desde el punto de vista propio.", "prefer|thank|meet|deliver"),
    ("oficialmente", "officially", "work", "B1", "Con validez formal reconocida.", "approved|launched|open|confirmed"),
    ("únicamente", "solely", "work", "B2", "De forma exclusiva y sin excepción.", "used|local|authorized|offline"),
    ("simplemente", "simply", "general", "A2", "De modo sencillo, tan solo.", "tap|type|works|explain"),
    ("seguramente", "surely", "general", "B1", "Con gran probabilidad o convicción.", "help|know|enjoy|find"),
    ("definitivamente", "definitely", "general", "B1", "Sin lugar a dudas, con total firmeza.", "worth it|yes|recommend|join"),
    ("evidentemente", "obviously", "work", "B2", "De forma clara y patente para todos.", "important|better|faster|needed"),
    ("igualmente", "likewise", "social", "A2", "Del mismo modo; respuesta cortés a un buen deseo.", "nice to meet you|have a great day|enjoy|thanks"),
    ("anteriormente", "previously", "work", "B1", "Con antelación, en una etapa previa.", "mentioned|agreed|sent|installed"),
    ("posteriormente", "subsequently", "work", "B2", "Más adelante tras un primer paso.", "reviewed|updated|approved|sent"),
    ("brevemente", "briefly", "work", "B1", "En pocas palabras y corto tiempo.", "explain|summarize|meet|touch base"),
    ("atentamente", "sincerely", "work", "B1", "Fórmula cortés de despedida en cartas y correos.", "regards|yours|thank you|team"),
    ("cordialmente", "warmly", "social", "B1", "Con afecto respetuoso y amabilidad.", "invited|greet|welcome|thank"),
    ("amablemente", "kindly", "work", "B1", "Con cortesía al solicitar una acción.", "confirm|review|reply|assist"),
    ("cuidadosamente", "carefully", "work", "A2", "Con atención minuciosa a los detalles.", "read|check|pack|listen"),
    ("tranquilamente", "calmly", "emotions", "B1", "Sin prisa ni estrés, con serenidad.", "speak|walk|review|rest"),
    ("felizmente", "happily", "emotions", "B1", "Con alegría y buena disposición.", "help|accept|live|share"),
    ("seriamente", "seriously", "work", "B1", "Con rigor y compromiso real.", "consider|take|privacy|review"),
    ("gratuitamente", "for free", "shopping", "B1", "Sin pagar ningún importe.", "download|included|try|use"),
    ("diariamente", "daily", "time", "B1", "Cada día de manera constante.", "practice|updated|backed up|used"),
    ("semanalmente", "weekly", "time", "B1", "Una vez por semana con regularidad.", "meet|report|review|sync"),
    ("mensualmente", "monthly", "time", "B1", "Con periodicidad de un mes.", "billed|paid|reviewed|updated"),
    ("anualmente", "annually", "time", "B2", "Una vez cada doce meses.", "renewed|audited|celebrated|paid"),
]


def _pluralize_es_adj(word: str) -> str:
    if word.endswith("z"):
        return word[:-1] + "ces"
    if word[-1] in "aeiouáéó":
        return word + "s"
    if word.endswith("ún"):
        return "comunes"
    if word.endswith("ácil"):
        return word + "es"
    if word.endswith("ícil"):
        return word + "es"
    if word.endswith("útil"):
        return "útiles"
    if word.endswith("débil"):
        return "débiles"
    return word + "es"


def get_adjective_and_adverb_entries():
    entries = []
    for es_m, es_f, en, dom, cefr, s_def, cols, inc_pl in ADJECTIVE_SPECS:
        ex1_en = f"That is a very {en} point to consider."
        ex1_es = f"Ese es un punto muy {es_m} para considerar."
        ex2_en = f"Everything looks {en} from our side."
        ex2_es = f"Todo se ve {es_m} de nuestro lado."
        entries.append((es_m, en, "adjective", dom, cefr, s_def, ex1_en, ex1_es, ex2_en, ex2_es, cols))

        if es_f and es_f != es_m:
            f_def = f"Forma femenina de '{es_m}': {s_def[0].lower() + s_def[1:]}"
            f1_en = f"That was a {en} decision for the project."
            f1_es = f"Esa fue una decisión {es_f} para el proyecto."
            f2_en = f"The option remains {en} today."
            f2_es = f"La opción sigue {es_f} hoy."
            entries.append((es_f, en, "adjective", dom, cefr, f_def, f1_en, f1_es, f2_en, f2_es, cols))

        if inc_pl and " " not in es_m:
            es_mpl = _pluralize_es_adj(es_m)
            mpl_def = f"Forma plural de '{es_m}': {s_def[0].lower() + s_def[1:]}"
            mp1_en = f"These results look really {en}."
            mp1_es = f"Estos resultados se ven muy {es_mpl}."
            mp2_en = f"We selected the most {en} items."
            mp2_es = f"Seleccionamos los puntos más {es_mpl}."
            entries.append((es_mpl, en, "adjective", dom, cefr, mpl_def, mp1_en, mp1_es, mp2_en, mp2_es, cols))

            if es_f and es_f != es_m and " " not in es_f:
                es_fpl = _pluralize_es_adj(es_f)
                if es_fpl != es_mpl:
                    fpl_def = f"Forma femenina plural de '{es_m}': {s_def[0].lower() + s_def[1:]}"
                    fp1_en = f"Both options are equally {en}."
                    fp1_es = f"Ambas opciones son igualmente {es_fpl}."
                    fp2_en = f"Those ideas were very {en}."
                    fp2_es = f"Esas ideas fueron muy {es_fpl}."
                    entries.append((es_fpl, en, "adjective", dom, cefr, fpl_def, fp1_en, fp1_es, fp2_en, fp2_es, cols))

    for es_adv, en_adv, dom, cefr, s_def, cols in ADVERB_SPECS:
        ex1_en = f"The team resolved the request {en_adv}."
        ex1_es = f"El equipo resolvió la solicitud {es_adv}."
        ex2_en = f"It works {en_adv} on iPhone 14."
        ex2_es = f"Funciona {es_adv} en el iPhone 14."
        entries.append((es_adv, en_adv, "adverb", dom, cefr, s_def, ex1_en, ex1_es, ex2_en, ex2_es, cols))

    return entries
