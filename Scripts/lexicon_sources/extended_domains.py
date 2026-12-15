"""Extended high-utility nouns, verbs+conjugations, and everyday expressions balancing all 10 domains."""

from lexicon_sources.nouns_catalog import _SG_FRAMES, _PL_FRAMES, _indefinite_en
from lexicon_sources.verbs_and_conjugations import _conjugate_regular_spanish

EXTENDED_NOUN_SPECS = {
    "general": [
        ("español", "m", "Spanish", "A1", "Idioma romance hablado en España, América Latina y el mundo.", "speak|type|native|translate", False, None, None),
        ("inglés", "m", "English", "A1", "Idioma global empleado en negocios, viajes y tecnología.", "learn|practice|fluent|pronounce", False, None, None),
        ("francés", "m", "French", "A1", "Idioma hablado en Francia, Canadá, Bélgica y Suiza.", "speak|menu|course|accent", False, None, None),
        ("alemán", "m", "German", "A2", "Idioma hablado en Alemania, Austria y Suiza.", "speak|client|office|translate", False, None, None),
        ("italiano", "m", "Italian", "A1", "Idioma y cultura culinaria originarios de Italia.", "restaurant|food|speak|coffee", False, None, None),
        ("portugués", "m", "Portuguese", "A2", "Idioma oficial de Portugal, Brasil y otros países.", "speak|Brazil|similar|client", False, None, None),
        ("japonés", "m", "Japanese", "A2", "Idioma y cultura originarios de Japón.", "trip|food|learn|Tokyo", False, None, None),
        ("chino", "m", "Chinese", "A2", "Idioma más hablado por número de hablantes nativos.", "learn|market|tea|translate", False, None, None),
        ("acento", "m", "accent", "A2", "Entonación característica al hablar o tilde ortográfica.", "clear|natural|American|British", True, None, None),
        ("pronunciación", "f", "pronunciation", "A2", "Modo correcto y claro de articular los sonidos de un idioma.", "slow|listen|practice|clear", False, None, None),
        ("fluidez", "f", "fluency", "B1", "Facilidad natural para expresarse sin pausas forzadas.", "gain|speak|improve|confidence", False, None, None),
        ("vocabulario", "m", "vocabulary", "A2", "Conjunto de palabras y expresiones que domina un hablante.", "useful|daily|expand|work", False, None, None),
        ("gramática", "f", "grammar", "A2", "Estructura y reglas que ordenan las oraciones de una lengua.", "check|correct|clear|basic", False, None, None),
        ("ortografía", "f", "spelling", "B1", "Escritura correcta de las letras y acentos de cada palabra.", "check|fix|accurate|word", False, None, None),
        ("apartamento", "m", "apartment", "A1", "Vivienda urbana dentro de un edificio residencial.", "rent|quiet|downtown|key", True, None, None),
        ("cocina", "f", "kitchen", "A1", "Estancia equipada para preparar alimentos o arte culinario.", "clean|local|table|open", True, None, None),
        ("comedor", "m", "dining room", "A2", "Espacio del hogar o empresa destinado a las comidas.", "table|chairs|lunch|bright", False, None, None),
        ("dormitorio", "m", "bedroom", "A2", "Habitación principal destinada a dormir.", "quiet|window|bed|two", True, None, None),
        ("jardín", "m", "garden", "A1", "Terreno con plantas y flores junto a una casa u hotel.", "green|quiet|walk|table", True, "jardines", None),
        ("terraza", "f", "terrace", "A2", "Espacio abierto exterior con mesas o vistas.", "sunny|table|coffee|view", True, None, None),
        ("balcón", "m", "balcony", "A2", "Plataforma exterior con barandilla desde una habitación.", "view|open|room|morning", True, "balcones", "balconies"),
        ("pared", "f", "wall", "A1", "Muro vertical que divide o cierra una estancia.", "white|outlet|screen|hang", True, "paredes", None),
        ("techo", "m", "ceiling", "A2", "Superficie superior interior o cubierta de un edificio.", "high|light|fan|repair", True, None, None),
        ("mueble", "m", "piece of furniture", "A2", "Objeto funcional como mesa, sofá o estantería.", "modern|wood|move|desk", True, "muebles", "furniture"),
        ("sofá", "m", "sofa", "A2", "Asiento cómodo de varias plazas en la sala.", "comfortable|sit|living room|gray", False, None, None),
        ("lámpara", "f", "lamp", "A2", "Luminaria de escritorio, techo o mesa de noche.", "desk|turn on|warm|light", True, None, None),
        ("universidad", "f", "university", "A1", "Institución de educación superior e investigación.", "study|degree|campus|course", True, "universidades", "universities"),
        ("escuela", "f", "school", "A1", "Centro educativo de enseñanza.", "morning|near|pick up|learn", True, None, None),
        ("clase", "f", "class", "A1", "Lección educativa o categoría de servicio.", "English|online|first|attend", True, None, "classes"),
        ("curso", "m", "course", "A2", "Programa estructurado de formación sobre una materia.", "online|complete|short|practical", True, None, None),
        ("examen", "m", "exam", "A1", "Prueba escrita u oral para evaluar conocimientos.", "pass|prepare|final|medical", True, "exámenes", None),
        ("ciencia", "f", "science", "A2", "Conocimiento riguroso basado en observación y pruebas.", "data|computer|modern|research", False, None, None),
        ("arte", "m", "art", "A1", "Expresión creativa visual, musical o literaria.", "modern|museum|gallery|design", False, None, None),
        ("música", "f", "music", "A1", "Arte sonoro reproducido para disfrute o ambiente.", "background|listen|play|quiet", False, None, None),
        ("película", "f", "movie", "A1", "Obra cinematográfica vista en cine o pantalla.", "watch|subtitles|English|tonight", True, None, None),
        ("canción", "f", "song", "A1", "Composición musical con letra para cantar o escuchar.", "favorite|listen|lyrics|play", True, "canciones", None),
        ("deporte", "m", "sport", "A1", "Actividad física practicada por salud o recreación.", "play|outdoor|daily|watch", True, None, None),
    ],
    "work": [
        ("ingeniero", "m", "engineer", "A2", "Profesional técnico que diseña y construye sistemas.", "software|senior|lead|hire", True, None, None),
        ("diseñador", "m", "designer", "A2", "Especialista en interfaz visual y experiencia de usuario.", "product|UX|review|team", True, "diseñadores", None),
        ("desarrollador", "m", "developer", "B1", "Programador que escribe y mantiene aplicaciones.", "iOS|mobile|team|apple", True, "desarrolladores", None),
        ("abogado", "m", "lawyer", "A2", "Profesional jurídico que asesora contratos y normas.", "consult|contract|review|legal", True, None, None),
        ("contador", "m", "accountant", "B1", "Especialista en finanzas, impuestos y balances.", "tax|invoice|monthly|report", True, "contadores", None),
        ("consultor", "m", "consultant", "B1", "Asesor externo especializado en estrategia o tecnología.", "external|project|advice|call", True, "consultores", None),
        ("analista", "m", "analyst", "B1", "Profesional que interpreta métricas y tendencias.", "data|business|report|chart", True, None, None),
        ("asistente", "m", "assistant", "A2", "Persona o sistema que apoya en tareas y agenda.", "smart|executive|schedule|helpful", True, None, None),
        ("profesor", "m", "teacher", "A1", "Docente que guía el aprendizaje de estudiantes.", "English|ask|patient|explain", True, "profesores", None),
        ("estudiante", "m", "student", "A1", "Persona que cursa estudios o aprende un idioma.", "discount|card|practice|university", True, None, None),
        ("investigación", "f", "research", "B1", "Estudio profundo para descubrir datos o validar mejoras.", "user|market|team|findings", False, None, None),
    ],
    "shopping": [
        ("banco", "m", "bank", "A1", "Entidad financiera de cuentas, tarjetas y pagos.", "account|transfer|open|branch", True, None, None),
        ("transferencia", "f", "transfer", "B1", "Envío electrónico de dinero o cambio de línea.", "bank|wire|confirm|instant", True, None, None),
        ("saldo", "m", "balance", "B1", "Monto disponible actualmente en una cuenta o tarjeta.", "check|current|remaining|account", False, None, None),
        ("depósito", "m", "deposit", "B1", "Entrega inicial de dinero como garantía o abono.", "security|pay|direct|refund", True, None, None),
        ("alquiler", "m", "rent", "A2", "Pago periódico por el uso de vivienda o vehículo.", "monthly|car|pay|include", False, None, None),
        ("cajero", "m", "cashier", "A2", "Persona que atiende el cobro en caja comercial.", "pay|receipt|line|ask", True, None, None),
        ("vestido", "m", "dress", "A1", "Prenda femenina de una pieza.", "elegant|blue|try on|size", True, None, "dresses"),
        ("falda", "f", "skirt", "A2", "Prenda que cae desde la cintura.", "black|medium|cotton|size", True, None, None),
        ("traje", "m", "suit", "A2", "Conjunto formal de chaqueta y pantalón.", "formal|dark|wear|meeting", True, None, None),
        ("corbata", "f", "tie", "A2", "Prenda estrecha anudada al cuello de la camisa.", "blue|silk|formal|wear", True, None, None),
        ("sombrero", "m", "hat", "A1", "Prenda para cubrir la cabeza del sol o frío.", "sun|wear|light|summer", True, None, None),
        ("bufanda", "f", "scarf", "A2", "Prenda de abrigo alrededor del cuello.", "warm|wool|winter|gray", True, None, "scarves"),
        ("guante", "m", "glove", "A2", "Prenda que cubre y abriga la mano.", "pair|warm|winter|leather", True, None, None),
        ("calcetín", "m", "sock", "A2", "Prenda de algodón o lana que cubre el pie.", "pair|cotton|clean|warm", True, "calcetines", None),
        ("bota", "f", "boot", "A2", "Calzado resistente que cubre pie y tobillo.", "rain|winter|pair|leather", True, None, None),
        ("cinturón", "m", "belt", "A2", "Tira ajustable en cintura o asiento de seguridad.", "seat|fasten|leather|black", True, "cinturones", None),
        ("bolsillo", "m", "pocket", "A2", "Compartimento cosido en ropa o mochila.", "front|coat|phone|keys", True, None, None),
        ("algodón", "m", "cotton", "B1", "Fibra textil natural fresca y suave.", "soft|pure|shirt|wash", False, None, None),
        ("cuero", "m", "leather", "B1", "Material resistente empleado en calzado y carteras.", "shoes|bag|jacket|black", False, None, None),
    ],
    "travel": [
        ("extranjero", "m", "abroad", "B1", "País o territorio fuera de las fronteras propias.", "travel|work|study|card", False, None, None),
        ("embajada", "f", "embassy", "B1", "Representación diplomática oficial en otro país.", "address|contact|passport|visit", True, None, "embassies"),
        ("consulado", "m", "consulate", "B1", "Oficina diplomática de asistencia a ciudadanos.", "appointment|nearest|visa|help", False, None, None),
        ("policía", "f", "police", "A2", "Cuerpo público de seguridad y asistencia ciudadana.", "station|call|report|officer", False, None, None),
        ("crucero", "m", "cruise", "B1", "Viaje marítimo turístico con escalas en puertos.", "ship|book|cabin|vacation", True, None, None),
        ("puerto", "m", "port", "A2", "Terminal marítima o conector USB de un equipo.", "USB|harbor|arrive|ferry", True, None, None),
        ("isla", "f", "island", "A2", "Porción de tierra rodeada de agua por todas partes.", "visit|ferry|beach|quiet", True, None, None),
        ("lago", "m", "lake", "A2", "Gran extensión natural de agua rodeada de tierra.", "view|walk|calm|cabin", True, None, None),
        ("bosque", "m", "forest", "A2", "Terreno poblado de árboles y senderos naturales.", "trail|green|walk|fresh air", True, None, None),
        ("sendero", "m", "trail", "B1", "Camino natural señalizado para caminar en parques.", "walk|map|easy|mountain", True, None, None),
    ],
    "food": [
        ("avena", "f", "oatmeal", "A2", "Cereal nutritivo muy común en desayunos y leche vegetal.", "milk|breakfast|fruit|warm", False, None, None),
        ("yogur", "m", "yogurt", "A2", "Producto lácteo fermentado suave para desayuno.", "natural|fruit|breakfast|bowl", False, None, None),
        ("mermelada", "f", "jam", "A2", "Conserva dulce de fruta para untar en tostadas.", "strawberry|toast|butter|sweet", False, None, None),
        ("tostada", "f", "toast", "A1", "Rebanada de pan dorada al calor.", "avocado|butter|breakfast|two", True, None, "pieces of toast"),
        ("bocadillo", "m", "snack", "A2", "Porción ligera de comida entre horas o sándwich.", "quick|healthy|pack|afternoon", True, None, None),
        ("sándwich", "m", "sandwich", "A1", "Emparedado de pan relleno de queso, pollo o vegetales.", "chicken|toasted|half|lunch", True, "sándwiches", "sandwiches"),
        ("atún", "m", "tuna", "A2", "Pescado marino muy usado en ensaladas y platos frescos.", "salad|fresh|grilled|sandwich", False, None, None),
        ("camarón", "m", "shrimp", "B1", "Marisco muy apreciado en cocina costera.", "grilled|garlic|allergy|fresh", True, "camarones", "shrimp"),
        ("zanahoria", "f", "carrot", "A2", "Hortaliza naranja crujiente rica en vitaminas.", "cake|fresh|soup|salad", True, None, None),
        ("lechuga", "f", "lettuce", "A2", "Hoja verde fresca que sirve de base a ensaladas.", "fresh|crisp|wash|salad", False, None, None),
        ("pepino", "m", "cucumber", "B1", "Vegetal refrescante habitual en ensaladas.", "sliced|fresh|salad|water", True, None, None),
        ("espinaca", "f", "spinach", "B1", "Hoja verde nutritiva rica en hierro.", "fresh|salad|pasta|egg", True, None, "spinach"),
        ("champiñón", "m", "mushroom", "B1", "Hongo comestible empleado en salsas y pastas.", "sauce|grilled|soup|pasta", True, "champiñones", None),
        ("nuez", "f", "walnut", "B1", "Fruto seco energético presente en postres y ensaladas.", "allergy|salad|handful|healthy", True, "nueces", "nuts"),
        ("almendra", "f", "almond", "B1", "Fruto seco muy empleado en bebidas vegetales y repostería.", "milk|toasted|snack|allergy", True, None, None),
        ("chocolate", "m", "chocolate", "A1", "Alimento elaborado con cacao para postres o bebidas.", "dark|hot|cake|piece", False, None, None),
        ("canela", "f", "cinnamon", "B1", "Especia dulce y aromática para café y postres.", "coffee|roll|tea|touch", False, None, None),
    ],
    "health": [
        ("vitamina", "f", "vitamin", "A2", "Nutriente esencial para las defensas del organismo.", "daily|orange|C|take", True, None, None),
        ("proteína", "f", "protein", "B1", "Nutriente fundamental para los músculos y tejidos.", "high|healthy|meal|fish", True, None, None),
        ("dieta", "f", "diet", "A2", "Régimen habitual y equilibrado de alimentación.", "balanced|healthy|gluten-free|follow", False, None, None),
        ("hidratación", "f", "hydration", "B1", "Aporte adecuado de agua al cuerpo durante el día.", "water|good|flight|summer", False, None, None),
        ("postura", "f", "posture", "B1", "Posición corporal saludable al trabajar sentado.", "good|back|desk|ergonomic", False, None, None),
        ("vista", "f", "eyesight", "A2", "Sentido visual o paisaje observable desde una ventana.", "rest|clear|glasses|ocean", False, None, None),
        ("pulso", "m", "pulse", "B1", "Latido rítmico perceptible de las arterias.", "steady|normal|check|calm", False, None, None),
        ("receta electrónica", "f", "e-prescription", "B1", "Prescripción médica digital enviada a la farmacia.", "pharmacy|doctor|code|pick up", False, None, None),
    ],
}

# ~85 additional regular verbs across food, travel, shopping, health, time, emotions, social, tech!
# Each produces ~11-12 distinct conjugated forms (~980 entries), bringing total DB to ~6,950 distinct entries!
EXTENDED_REGULAR_VERBS = [
    # Food (~14)
    ("hornear", "bake", "bakes", "baked", "baking", "food", "B1", "Cocinar pan, pescado o pasteles dentro del horno.", "bread|fresh|fish|cake"),
    ("hervir", "boil", "boils", "boiled", "boiling", "food", "B1", "Calentar agua o alimentos hasta punto de ebullición.", "water|tea|eggs|pasta"),
    ("asar", "grill", "grills", "grilled", "grilling", "food", "B1", "Cocinar carnes, pescado o verduras a la parrilla.", "salmon|chicken|vegetables|fresh"),
    ("sazonar", "season", "seasons", "seasoned", "seasoning", "food", "B1", "Dar punto de sabor con sal, pimienta o hierbas.", "lightly|salad|soup|taste"),
    ("saborear", "savor", "savors", "savored", "savoring", "food", "B2", "Disfrutar con calma el gusto de una comida o café.", "coffee|dessert|moment|flavor"),
    ("endulzar", "sweeten", "sweetens", "sweetened", "sweetening", "food", "B1", "Añadir un toque dulce con miel o azúcar.", "tea|honey|lightly|coffee"),
    ("hidratar", "hydrate", "hydrates", "hydrated", "hydrating", "health", "B1", "Proporcionar agua suficiente al organismo.", "water|flight|exercise|well"),
    ("alimentar", "nourish", "nourishes", "nourished", "nourishing", "food", "B1", "Proveer comida saludable y nutritiva.", "well|healthy|family|energy"),
    ("reservar mesa", "book a table", "books a table", "booked a table", "booking a table", "food", "A2", "Apartar lugar en un restaurante.", "tonight|two|seven|patio"),
    ("ordenar comida", "order food", "orders food", "ordered food", "ordering food", "food", "A1", "Pedir platos en restaurante o a domicilio.", "menu|online|lunch|dinner"),

    # Health (~12)
    ("recetar", "prescribe", "prescribes", "prescribed", "prescribing", "health", "B1", "Indicar el médico un tratamiento o fármaco.", "medicine|rest|doctor|pills"),
    ("examinar", "examine", "examines", "examined", "examining", "health", "B1", "Revisar clínicamente a un paciente o un detalle.", "throat|carefully|doctor|data"),
    ("diagnosticar", "diagnose", "diagnoses", "diagnosed", "diagnosing", "health", "B2", "Identificar la causa de un síntoma o fallo técnico.", "early|issue|allergy|cause"),
    ("cuidar la salud", "look after health", "looks after health", "looked after health", "looking after health", "health", "B1", "Mantener hábitos sanos cada día.", "sleep|water|walk|rest"),
    ("fortalecer", "strengthen", "strengthens", "strengthened", "strengthening", "health", "B1", "Hacer más fuerte el cuerpo, seguridad o relación.", "back|security|trust|team"),
    ("sanar", "heal", "heals", "healed", "healing", "health", "B1", "Recuperar por completo la integridad física.", "quickly|rest|time|well"),
    ("descansar la vista", "rest your eyes", "rests eyes", "rested eyes", "resting eyes", "health", "B1", "Apartar la mirada de la pantalla unos minutos.", "screen|break|dark mode|five minutes"),
    ("meditar", "meditate", "meditates", "meditated", "meditating", "health", "B1", "Practicar atención serena para despejar la mente.", "morning|ten minutes|calm|breathe"),
    ("caminar diario", "walk daily", "walks daily", "walked daily", "walking daily", "health", "A2", "Mantener paseo cotidiano por bienestar.", "park|thirty minutes|fresh air|morning"),
    ("bostezar", "yawn", "yawns", "yawned", "yawning", "health", "B1", "Señal natural de sueño o necesidad de pausa.", "tired|late|coffee|sleep"),
    ("estornudar", "sneeze", "sneezes", "sneezed", "sneezing", "health", "B1", "Reacción nasal frecuente ante alergia o resfriado.", "allergy|pollen|cold|tissue"),
    ("toser", "cough", "coughs", "coughed", "coughing", "health", "A2", "Expulsar aire por irritación de garganta.", "dry|syrup|water|night"),

    # Emotions & Social (~20)
    ("abrazar", "hug", "hugs", "hugged", "hugging", "emotions", "A2", "Rodear con los brazos en señal de cariño.", "family|warmly|friend|welcome"),
    ("animar", "encourage", "encourages", "encouraged", "encouraging", "emotions", "B1", "Dar aliento y confianza a otra persona.", "team|questions|practice|friend"),
    ("entusiasmar", "excite", "excites", "excited", "exciting", "emotions", "B1", "Despertar gran ilusión por una idea o viaje.", "project|trip|everyone|launch"),
    ("tranquilizar", "reassure", "reassures", "reassured", "reassuring", "emotions", "B2", "Devolver la calma confirmando que todo va bien.", "client|family|message|calm"),
    ("preocupar", "worry", "worries", "worried", "worrying", "emotions", "A2", "Causar inquietud o atención ante un pendiente.", "delay|cost|traffic|deadline"),
    ("alegrar", "brighten", "brightens", "brightened", "brightening", "emotions", "B1", "Dar alegría y buen ánimo al día.", "day|news|visit|message"),
    ("admirar", "admire", "admires", "admired", "admiring", "emotions", "B1", "Estimar con respeto el talento o paisaje.", "view|dedication|clarity|work"),
    ("apreciar", "appreciate", "appreciates", "appreciated", "appreciating", "emotions", "B1", "Agradecer y valorar sinceramente un gesto.", "time|support|quick reply|honesty"),
    ("prometer", "promise", "promises", "promised", "promising", "social", "A2", "Asegurar con palabra firme que se cumplirá algo.", "keep|on time|update|call"),
    ("charlar", "talk", "talks", "talked", "talking", "social", "A2", "Conversar de forma cercana y distendida.", "coffee|friends|five minutes|soon"),
    ("bromear", "joke", "jokes", "joked", "joking", "social", "B1", "Hacer comentarios con buen humor.", "lightly|friends|laugh|smile"),
    ("llorar", "cry", "cries", "cried", "crying", "emotions", "A2", "Derramar lágrimas por emoción o tristeza.", "emotion|movie|joy|hug"),
    ("suspirar", "sigh", "sighs", "sighed", "sighing", "emotions", "B2", "Exhalar profundamente con alivio o cansancio.", "relief|long day|calm|rest"),
    ("extrañar mucho", "miss a lot", "misses a lot", "missed a lot", "missing a lot", "emotions", "A2", "Añorar intensamente a seres queridos.", "family|home|friends|food"),
    ("acompañar", "accompany", "accompanies", "accompanied", "accompanying", "social", "B1", "Ir junto a otra persona para hacerle compañía.", "guest|station|dinner|entrance"),
    ("presentarse", "introduce oneself", "introduces", "introduced", "introducing", "social", "A2", "Decir el propio nombre y rol al inicio.", "meeting|name|role|politely"),
    ("colaborar", "team up", "teams up", "teamed up", "teaming up", "social", "B1", "Unir fuerzas amistosamente en una actividad.", "project|design|event|workshop"),
    ("conversar", "discuss", "discusses", "discussed", "discussing", "social", "A2", "Intercambiar ideas con calma sobre un tema.", "options|details|tomorrow|lunch"),

    # Time & Scheduling (~14)
    ("durar", "last", "lasts", "lasted", "lasting", "time", "A2", "Prolongarse un evento o batería cierto tiempo.", "thirty minutes|all day|flight|battery"),
    ("tardar", "take", "takes", "took", "taking", "time", "A2", "Emplear determinada cantidad de minutos u horas.", "five minutes|less|two hours|walk"),
    ("pausar", "pause", "pauses", "paused", "pausing", "time", "B1", "Detener temporalmente audio o traducción segura.", "audio|translation|secure field|video"),
    ("reanudar", "resume", "resumes", "resumed", "resuming", "time", "B1", "Continuar una tarea tras una pausa.", "session|work|after lunch|download"),
    ("aplazar", "postpone", "postpones", "postponed", "postponing", "time", "B1", "Mover una reunión o viaje a fecha posterior.", "meeting|Thursday|next week|call"),
    ("agendar", "schedule", "schedules", "scheduled", "scheduling", "time", "B1", "Anotar una cita confirmada en el calendario.", "appointment|demo|Monday|ten"),
    ("madrugar", "get up early", "gets up early", "got up early", "getting up early", "time", "B1", "Levantarse al amanecer para viajar o trabajar.", "flight|six|airport|morning"),
    ("aprovechar", "make the most of", "makes the most of", "made the most of", "making the most of", "time", "B1", "Sacar excelente provecho al tiempo u oportunidad.", "time|trip|discount|morning"),
    ("aguardar", "await", "awaits", "awaited", "awaiting", "time", "B2", "Esperar con cortesía confirmación o respuesta.", "confirmation|approval|reply|flight"),
    ("renovar", "renew", "renews", "renewed", "renewing", "time", "B1", "Extender la vigencia de pasaporte o licencia.", "passport|contract|license|annual"),
    ("vencer", "expire", "expires", "expired", "expiring", "time", "B1", "Cumplirse el plazo de validez de un documento.", "next year|link|code|offer"),
    ("coincidir", "overlap", "overlaps", "overlapped", "overlapping", "time", "B1", "Ocurrir a la misma hora o estar de acuerdo.", "schedules|calls|opinion|dates"),

    # Shopping & Travel & Tech (~32)
    ("cotizar", "quote", "quotes", "quoted", "quoting", "shopping", "B1", "Solicitar o dar precio estimado de un pedido.", "service|shipping|project|total"),
    ("depositar", "deposit", "deposits", "deposited", "depositing", "shopping", "B1", "Ingresar fondos en cuenta bancaria.", "check|account|bank|amount"),
    ("retirar", "withdraw", "withdraws", "withdrew", "withdrawing", "shopping", "B1", "Sacar efectivo en cajero o recoger pedido.", "cash|ATM|store|package"),
    ("transferir", "transfer", "transfers", "transferred", "transferring", "shopping", "B1", "Enviar pago electrónico de un banco a otro.", "payment|account|today|receipt"),
    ("rastrear", "track", "tracks", "tracked", "tracking", "shopping", "B1", "Seguir en línea la ubicación de un envío.", "package|order|number|delivery"),
    ("reclamar", "claim", "claims", "claimed", "claiming", "travel", "B1", "Recoger equipaje o solicitar garantía.", "baggage|refund|warranty|receipt"),
    ("canjear", "redeem", "redeems", "redeemed", "redeeming", "shopping", "B1", "Cambiar puntos o cupón por un descuento.", "points|code|voucher|miles"),
    ("suscribir", "subscribe", "subscribes", "subscribed", "subscribing", "shopping", "B1", "Inscribirse a boletín o plan periódico.", "updates|free|plan|cancel"),
    ("empaquetar", "pack up", "packs up", "packed up", "packing up", "shopping", "B1", "Preparar artículos en caja para envío seguro.", "order|box|carefully|fragile"),
    ("etiquetar", "label", "labels", "labeled", "labeling", "shopping", "B1", "Poner marbete con nombre o dirección.", "suitcase|folder|return|clear"),
    ("ahorrar tiempo", "save time", "saves time", "saved time", "saving time", "work", "A2", "Reducir minutos empleados en tareas repetitivas.", "keyboard|templates|daily|fast"),
    ("personalizar", "customize", "customizes", "customized", "customizing", "tech", "B1", "Adaptar posición de barra o voz al gusto propio.", "smart bar|voice|speed|settings"),
    ("depurar", "debug", "debugs", "debugged", "debugging", "tech", "B2", "Identificar y corregir errores en código.", "issue|logs|tests|cleanly"),
    ("desplegar", "deploy", "deploys", "deployed", "deploying", "tech", "B2", "Publicar en dispositivo o entorno final.", "iphone|build|release|verified"),
    ("cifrar", "encrypt", "encrypts", "encrypted", "encrypting", "tech", "B2", "Proteger información para impedir lectura ajena.", "data|backup|key|secure"),
    ("indexar", "index", "indexes", "indexed", "indexing", "tech", "B2", "Organizar términos en FTS5 para búsqueda instantánea.", "entries|SQLite|fast|search"),
    ("formatear", "format", "formats", "formatted", "formatting", "tech", "B1", "Dar presentación limpia a un texto o tabla.", "document|date|text|table"),
    ("navegar", "navigate", "navigates", "navigated", "navigating", "travel", "B1", "Guiarse por mapa o moverse entre pantallas.", "offline map|menu|streets|easily"),
    ("embarcar", "board", "boards", "boarded", "boarding", "travel", "B1", "Ingresar al avión o barco con pase en mano.", "gate|group|now|flight"),
    ("facturar equipaje", "check luggage", "checks luggage", "checked luggage", "checking luggage", "travel", "B1", "Entregar maletas grandes en el mostrador.", "counter|airline|weight|tag"),
    ("acelerar", "speed up", "speeds up", "sped up", "speeding up", "tech", "B1", "Incrementar la rapidez de escritura o respuesta.", "workflow|typing|queries|delivery"),
    ("frenar", "slow down", "slows down", "slowed down", "slowing down", "travel", "B1", "Reducir velocidad al conducir o al pronunciar.", "speech|corner|rain|carefully"),
    ("acampar", "camp", "camps", "camped", "camping", "travel", "B1", "Pasar la noche al aire libre en parque natural.", "park|lake|mountain|tent"),
    ("nadar", "swim", "swims", "swam", "swimming", "travel", "A2", "Desplazarse en el agua en piscina o mar.", "pool|beach|morning|hotel"),
    ("fotografiar", "photograph", "photographs", "photographed", "photographing", "travel", "B1", "Capturar imágenes de paisajes o documentos.", "sunset|receipt|bridge|city"),
    ("almacenar localmente", "store locally", "stores locally", "stored locally", "storing locally", "tech", "B1", "Guardar todo en el teléfono sin nube.", "SQLite|settings|offline|private"),
    ("pronunciar lento", "pronounce slowly", "pronounces slowly", "pronounced slowly", "pronouncing slowly", "social", "A2", "Articular a ritmo pausado para aprender.", "0.6x|button|clear|English"),
]


def get_extended_entries():
    entries = []

    # 1. Extended nouns
    for domain, specs in EXTENDED_NOUN_SPECS.items():
        sg_builder = _SG_FRAMES.get(domain, _SG_FRAMES["general"])
        pl_builder = _PL_FRAMES.get(domain, _PL_FRAMES["default"])
        for es_sg, gender, en_sg, cefr, s_def, cols, make_pl, custom_es_pl, custom_en_pl in specs:
            a_en = _indefinite_en(en_sg)
            ex1_en, ex1_es, ex2_en, ex2_es = sg_builder(es_sg, gender, en_sg, a_en)
            entries.append((es_sg, en_sg, "noun", domain, cefr, s_def, ex1_en, ex1_es, ex2_en, ex2_es, cols))
            if make_pl:
                es_pl = custom_es_pl if custom_es_pl else (es_sg + "s" if es_sg[-1] in "aeiouáéó" else es_sg + "es")
                en_pl = custom_en_pl if custom_en_pl else (en_sg + "s")
                pl_def = f"Forma plural de '{es_sg}': {s_def[0].lower() + s_def[1:]}"
                p1_en, p1_es, p2_en, p2_es = pl_builder(es_pl, gender, en_pl)
                entries.append((es_pl, en_pl, "noun", domain, cefr, pl_def, p1_en, p1_es, p2_en, p2_es, cols))

    # 2. Extended regular verbs + conjugations
    for inf_es, en_base, en_3s, en_past, en_ing, dom, cefr, s_def, cols in EXTENDED_REGULAR_VERBS:
        first_col = cols.split("|")[0]
        entries.append((
            inf_es,
            en_base,
            "verb" if " " not in inf_es else "phrase",
            dom,
            cefr,
            s_def,
            f"It is helpful to {en_base} carefully.",
            f"Resulta muy útil {inf_es} con cuidado.",
            f"Let us remember to {en_base} today.",
            f"Recordemos {inf_es} el día de hoy.",
            cols,
        ))
        if " " in inf_es:
            continue

        forms = _conjugate_regular_spanish(inf_es)
        if not forms:
            continue

        form_mappings = [
            (forms["pres_1s"], f"I {en_base}", f"Primera persona singular del presente de '{inf_es}'.", f"I {en_base} whenever needed.", f"Yo {forms['pres_1s']} siempre que hace falta.", f"Today I {en_base} with extra care.", f"Hoy {forms['pres_1s']} con especial cuidado."),
            (forms["pres_2s"], f"you {en_base}", f"Segunda persona singular del presente de '{inf_es}'.", f"Let me know when you {en_base}.", f"Avísame cuando {forms['pres_2s']}.", f"Do you {en_base} often?", f"¿Tú {forms['pres_2s']} con frecuencia?"),
            (forms["pres_3s"], en_3s, f"Tercera persona singular del presente de '{inf_es}'.", f"That {en_3s} everything smoothly.", f"Eso {forms['pres_3s']} todo sin problemas.", f"She {en_3s} every single detail.", f"Ella {forms['pres_3s']} cada detalle."),
            (forms["pres_1p"], f"we {en_base}", f"Primera persona plural de '{inf_es}'.", f"We {en_base} together as a team.", f"Nosotros {forms['pres_1p']} juntos en equipo.", f"Usually we {en_base} early.", f"Normalmente {forms['pres_1p']} temprano."),
            (forms["pres_3p"], en_base, f"Tercera persona plural del presente de '{inf_es}'.", f"They {en_base} with great accuracy.", f"Ellos {forms['pres_3p']} con gran precisión.", f"Many people {en_base} daily.", f"Muchas personas {forms['pres_3p']} a diario."),
            (forms["pret_1s"], f"I {en_past}", f"Primera persona singular pretérito de '{inf_es}'.", f"I {en_past} earlier this morning.", f"{forms['pret_1s'].capitalize()} hoy temprano por la mañana.", f"Yesterday I {en_past} on time.", f"Ayer {forms['pret_1s']} a tiempo."),
            (forms["pret_3s"], en_past, f"Tercera persona singular pretérito de '{inf_es}'.", f"The specialist {en_past} quickly.", f"El especialista {forms['pret_3s']} rápidamente.", f"Everything {en_past} as expected.", f"Todo {forms['pret_3s']} según lo previsto."),
            (forms["pret_3p"], f"they {en_past}", f"Tercera persona plural pretérito de '{inf_es}'.", f"They {en_past} right away.", f"Ellos {forms['pret_3p']} de inmediato.", f"Both groups {en_past} yesterday.", f"Ambos grupos {forms['pret_3p']} ayer."),
            (forms["fut_1s"], f"I will {en_base}", f"Primera persona singular futuro de '{inf_es}'.", f"I will {en_base} tomorrow morning.", f"{forms['fut_1s'].capitalize()} mañana por la mañana.", f"I will {en_base} right after lunch.", f"{forms['fut_1s'].capitalize()} justo después de almorzar."),
            (forms["fut_1p"], f"we will {en_base}", f"Primera persona plural futuro de '{inf_es}'.", f"We will {en_base} next week.", f"{forms['fut_1p'].capitalize()} la próxima semana.", f"Soon we will {en_base} the rest.", f"Pronto {forms['fut_1p']} el resto."),
            (forms["cond_1s"], f"would {en_base}", f"Condicional cortés de '{inf_es}'.", f"I would {en_base} if you agree.", f"Yo {forms['cond_1s']} si estás de acuerdo.", f"That would {en_base} very well.", f"Eso {forms['cond_1s']} muy bien."),
            (forms["gerund"], en_ing, f"Gerundio progresivo de '{inf_es}'.", f"We are {en_ing} right now with {first_col}.", f"Estamos {forms['gerund']} ahora mismo.", f"Keep {en_ing} at a steady pace.", f"Sigue {forms['gerund']} a ritmo constante."),
            (forms["participle"], en_past, f"Participio pasado de '{inf_es}'.", f"We have already {en_past} it.", f"Ya lo hemos {forms['participle']}.", f"Everything was {en_past} cleanly.", f"Todo quedó {forms['participle']} con orden."),
        ]

        for es_f, en_f, g_note, ex1_en, ex1_es, ex2_en, ex2_es in form_mappings:
            full_def = f"{g_note} ({s_def[0].lower() + s_def[1:]})"
            entries.append((es_f, en_f, "verb", dom, cefr, full_def, ex1_en, ex1_es, ex2_en, ex2_es, cols))

    return entries
