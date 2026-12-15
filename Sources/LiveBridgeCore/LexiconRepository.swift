import Foundation
import SQLite3
import NaturalLanguage

private let SQLITE_TRANSIENT_BIND = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// Read-only, low-memory SQLite3 + FTS5 bilingual lexicon repository (< 1 MB dirty RAM).
/// Opens `LiveBridgeLexicon.sqlite` with `SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX`
/// and `PRAGMA cache_size = -512`.
public final class LexiconRepository: @unchecked Sendable {
    public static let shared = LexiconRepository()

    private let lock = NSLock()
    private var db: OpaquePointer?
    public let databaseURL: URL?

    public var isDatabaseLoaded: Bool {
        lock.lock()
        defer { lock.unlock() }
        return db != nil
    }

    private static let selectColumns = """
        id, spanish, english, pos, domain, freq_rank, cefr,
        spanish_def, ex1_en, ex1_es, ex2_en, ex2_es, collocations
        """

    public init(databaseURL: URL? = nil) {
        let resolvedURL = Self.resolveDatabaseURL(explicitURL: databaseURL)
        self.databaseURL = resolvedURL

        if let url = resolvedURL {
            var handle: OpaquePointer?
            let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX
            if sqlite3_open_v2(url.path, &handle, flags, nil) == SQLITE_OK, let handle {
                self.db = handle
                sqlite3_exec(handle, "PRAGMA cache_size = -512;", nil, nil, nil)
                sqlite3_exec(handle, "PRAGMA mmap_size = 4194304;", nil, nil, nil)
                sqlite3_exec(handle, "PRAGMA temp_store = MEMORY;", nil, nil, nil)
            } else {
                if let handle {
                    sqlite3_close(handle)
                }
                self.db = nil
            }
        }
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    // MARK: - Normalization (Deterministic Parity with Scripts/build_lexicon.py)

    /// Lowercases, trims, folds all Unicode diacritics (including accents and ñ -> n),
    /// strips punctuation, and collapses whitespace.
    public static func normalize(_ text: String) -> String {
        let decomposed = text
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .decomposedStringWithCanonicalMapping

        var output = String.UnicodeScalarView()
        output.reserveCapacity(decomposed.unicodeScalars.count)

        var previousWasSpace = true
        for scalar in decomposed.unicodeScalars {
            if scalar.properties.generalCategory == .nonspacingMark {
                continue
            }
            if scalar == "-" || scalar == "_" || scalar == "/" || CharacterSet.whitespacesAndNewlines.contains(scalar) {
                if !previousWasSpace {
                    output.append(" ")
                    previousWasSpace = true
                }
                continue
            }
            if CharacterSet.alphanumerics.contains(scalar) {
                output.append(scalar)
                previousWasSpace = false
            }
        }

        return String(output).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Public Query APIs

    public func totalEntryCount() -> Int {
        lock.lock()
        defer { lock.unlock() }

        guard let db else {
            return Self.emergencyFallbackEntries.count
        }

        let sql = "SELECT COUNT(*) FROM entries;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            return 0
        }
        defer { sqlite3_finalize(stmt) }

        if sqlite3_step(stmt) == SQLITE_ROW {
            return Int(sqlite3_column_int64(stmt, 0))
        }
        return 0
    }

    public func lookupExactSpanish(_ query: String) -> LexiconEntry? {
        let norm = Self.normalize(query)
        guard !norm.isEmpty else { return nil }
        let loweredExact = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        lock.lock()
        defer { lock.unlock() }

        guard let db else {
            return Self.emergencyFallbackEntries.first { Self.normalize($0.spanish) == norm }
        }

        let sql = """
            SELECT \(Self.selectColumns)
            FROM entries
            WHERE spanish_norm = ?
            ORDER BY CASE WHEN lower(spanish) = ? THEN 0 ELSE 1 END, freq_rank ASC
            LIMIT 1;
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            return nil
        }
        defer { sqlite3_finalize(stmt) }

        bindText(stmt, index: 1, value: norm)
        bindText(stmt, index: 2, value: loweredExact)

        if sqlite3_step(stmt) == SQLITE_ROW {
            return readEntry(from: stmt)
        }
        return nil
    }

    public func lookupExactEnglish(_ query: String) -> LexiconEntry? {
        let norm = Self.normalize(query)
        guard !norm.isEmpty else { return nil }
        let loweredExact = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        lock.lock()
        defer { lock.unlock() }

        guard let db else {
            return Self.emergencyFallbackEntries.first { Self.normalize($0.english) == norm }
        }

        let sql = """
            SELECT \(Self.selectColumns)
            FROM entries
            WHERE english_norm = ?
            ORDER BY CASE WHEN lower(english) = ? THEN 0 ELSE 1 END, freq_rank ASC
            LIMIT 1;
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            return nil
        }
        defer { sqlite3_finalize(stmt) }

        bindText(stmt, index: 1, value: norm)
        bindText(stmt, index: 2, value: loweredExact)

        if sqlite3_step(stmt) == SQLITE_ROW {
            return readEntry(from: stmt)
        }
        return nil
    }

    /// Resolves a rich `LexiconEntry` for the `?` Word Inspector when the user taps any English or Spanish word/phrase.
    public func inspectWordOrPhrase(_ term: String) -> LexiconEntry? {
        let cleaned = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !Self.normalize(cleaned).isEmpty else { return nil }

        // 1. Exact English match
        if let exactEN = lookupExactEnglish(cleaned) {
            return exactEN
        }

        // 2. Strip leading English auxiliary / article prefixes (e.g., "to work" -> "work", "an urgent" -> "urgent")
        let normEN = Self.normalize(cleaned)
        for prefix in ["to ", "the ", "an ", "a ", "i ", "we ", "you ", "they "] where normEN.hasPrefix(prefix) {
            let stripped = String(normEN.dropFirst(prefix.count))
            if let hit = lookupExactEnglish(stripped) {
                return hit
            }
        }

        // 3. NaturalLanguage English lemma + common suffix stems
        for candidate in Self.englishStemCandidates(for: cleaned) {
            if let hit = lookupExactEnglish(candidate) {
                return hit
            }
        }

        // 4. Exact Spanish match
        if let exactES = lookupExactSpanish(cleaned) {
            return exactES
        }

        // 5. Spanish lemma + singular/masculine stem candidates
        for candidate in Self.spanishStemCandidates(for: cleaned) {
            if let hit = lookupExactSpanish(candidate) {
                return hit
            }
        }

        // 6. Best FTS5 match
        return searchFTS(cleaned, limit: 1).first
    }

    public func searchFTS(_ query: String, limit: Int = 8) -> [LexiconEntry] {
        let clampedLimit = max(1, min(limit, 32))
        let norm = Self.normalize(query)
        guard !norm.isEmpty else { return [] }

        var results: [LexiconEntry] = []
        var seenIDs = Set<Int64>()

        if let exactES = lookupExactSpanish(query) {
            results.append(exactES)
            seenIDs.insert(exactES.id)
        }
        if results.count < clampedLimit, let exactEN = lookupExactEnglish(query), !seenIDs.contains(exactEN.id) {
            results.append(exactEN)
            seenIDs.insert(exactEN.id)
        }
        if results.count >= clampedLimit {
            return Array(results.prefix(clampedLimit))
        }

        let tokens = norm.split(separator: " ").map(String.init).filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return results }

        // Safe FTS5 prefix expression: `"token1" AND "token2"*`
        let ftsExpression = tokens.enumerated().map { idx, tok in
            let safeTok = tok.replacingOccurrences(of: "\"", with: "")
            return idx == tokens.count - 1 ? "\"\(safeTok)\"*" : "\"\(safeTok)\""
        }.joined(separator: " AND ")

        lock.lock()
        defer { lock.unlock() }

        guard let db else {
            for item in Self.emergencyFallbackEntries where !seenIDs.contains(item.id) {
                let hay = "\(Self.normalize(item.spanish)) \(Self.normalize(item.english)) \(Self.normalize(item.spanishDefinition))"
                if tokens.allSatisfy({ hay.contains($0) }) {
                    results.append(item)
                    seenIDs.insert(item.id)
                    if results.count >= clampedLimit { break }
                }
            }
            return results
        }

        let sql = """
            SELECT e.id, e.spanish, e.english, e.pos, e.domain, e.freq_rank, e.cefr,
                   e.spanish_def, e.ex1_en, e.ex1_es, e.ex2_en, e.ex2_es, e.collocations
            FROM entries_fts f
            JOIN entries e ON e.id = f.rowid
            WHERE entries_fts MATCH ?
            ORDER BY bm25(entries_fts), e.freq_rank ASC
            LIMIT ?;
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            return results
        }
        defer { sqlite3_finalize(stmt) }

        bindText(stmt, index: 1, value: ftsExpression)
        sqlite3_bind_int(stmt, 2, Int32(clampedLimit + 4))

        while sqlite3_step(stmt) == SQLITE_ROW {
            let entry = readEntry(from: stmt)
            if !seenIDs.contains(entry.id) {
                results.append(entry)
                seenIDs.insert(entry.id)
                if results.count >= clampedLimit {
                    break
                }
            }
        }
        return results
    }

    public func topEntriesForDomain(
        _ domain: String,
        excluding: Set<String> = [],
        limit: Int = 6
    ) -> [LexiconEntry] {
        let clampedLimit = max(1, min(limit, 24))
        let normalizedExclusions = Set(excluding.map { Self.normalize($0) })
        let targetDomain = domain.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        lock.lock()
        defer { lock.unlock() }

        guard let db else {
            return Self.emergencyFallbackEntries
                .filter { ($0.domain == targetDomain || targetDomain == "general") && !normalizedExclusions.contains(Self.normalize($0.english)) }
                .prefix(clampedLimit)
                .map { $0 }
        }

        let sql = """
            SELECT \(Self.selectColumns)
            FROM entries
            WHERE domain = ?
            ORDER BY freq_rank ASC
            LIMIT ?;
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            return []
        }
        defer { sqlite3_finalize(stmt) }

        bindText(stmt, index: 1, value: targetDomain)
        sqlite3_bind_int(stmt, 2, Int32(clampedLimit + normalizedExclusions.count + 8))

        var results: [LexiconEntry] = []
        var seenEnglish = Set<String>()
        while sqlite3_step(stmt) == SQLITE_ROW {
            let entry = readEntry(from: stmt)
            let enNorm = Self.normalize(entry.english)
            let esNorm = Self.normalize(entry.spanish)
            if normalizedExclusions.contains(enNorm) || normalizedExclusions.contains(esNorm) || seenEnglish.contains(enNorm) {
                continue
            }
            seenEnglish.insert(enNorm)
            results.append(entry)
            if results.count >= clampedLimit {
                break
            }
        }
        return results
    }

    // MARK: - Bundle Resolution

    private static func resolveDatabaseURL(explicitURL: URL?) -> URL? {
        let fm = FileManager.default
        let fileName = "LiveBridgeLexicon"
        let ext = "sqlite"
        let fullName = "\(fileName).\(ext)"

        // 1. Explicit URL injection (for unit tests or custom containers)
        if let explicitURL, fm.fileExists(atPath: explicitURL.path) {
            return explicitURL
        }

        // 2. Main bundle (Host App or Keyboard Extension bundle resources)
        if let mainURL = Bundle.main.url(forResource: fileName, withExtension: ext),
           fm.fileExists(atPath: mainURL.path) {
            return mainURL
        }

        // 3. Parent .app bundle when running inside PlugIns/LiveBridgeKeyboard.appex
        let parentAppURL = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let directParentFile = parentAppURL.appendingPathComponent(fullName)
        if fm.fileExists(atPath: directParentFile.path) {
            return directParentFile
        }
        if let parentBundle = Bundle(url: parentAppURL),
           let parentResURL = parentBundle.url(forResource: fileName, withExtension: ext),
           fm.fileExists(atPath: parentResURL.path) {
            return parentResURL
        }

        // 4. Bundle(for: LexiconRepository.self)
        let classBundle = Bundle(for: LexiconRepository.self)
        if let classURL = classBundle.url(forResource: fileName, withExtension: ext),
           fm.fileExists(atPath: classURL.path) {
            return classURL
        }

        // 5. Loaded test / framework bundles (e.g., LiveBridgeCoreTests.xctest)
        for bundle in Bundle.allBundles + Bundle.allFrameworks {
            if let url = bundle.url(forResource: fileName, withExtension: ext),
               fm.fileExists(atPath: url.path) {
                return url
            }
        }

        // 6. Workspace relative fallback for CLI test runners
        let cwdCandidate = URL(fileURLWithPath: fm.currentDirectoryPath)
            .appendingPathComponent("Resources")
            .appendingPathComponent(fullName)
        if fm.fileExists(atPath: cwdCandidate.path) {
            return cwdCandidate
        }

        return nil
    }

    // MARK: - SQLite Row Mapping & Binding

    private func bindText(_ stmt: OpaquePointer?, index: Int32, value: String) {
        value.withCString { cStr in
            _ = sqlite3_bind_text(stmt, index, cStr, -1, SQLITE_TRANSIENT_BIND)
        }
    }

    private func columnString(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let cPtr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: cPtr)
    }

    private func readEntry(from stmt: OpaquePointer?) -> LexiconEntry {
        let id = sqlite3_column_int64(stmt, 0)
        let spanish = columnString(stmt, 1)
        let english = columnString(stmt, 2)
        let pos = columnString(stmt, 3)
        let domain = columnString(stmt, 4)
        let freqRank = Int(sqlite3_column_int(stmt, 5))
        let cefr = columnString(stmt, 6)
        let spanishDef = columnString(stmt, 7)
        let ex1EN = columnString(stmt, 8)
        let ex1ES = columnString(stmt, 9)
        let ex2EN = columnString(stmt, 10)
        let ex2ES = columnString(stmt, 11)
        let rawCollocations = columnString(stmt, 12)

        var examples: [BilingualExample] = []
        if !ex1EN.isEmpty && !ex1ES.isEmpty {
            examples.append(BilingualExample(english: ex1EN, spanish: ex1ES))
        }
        if !ex2EN.isEmpty && !ex2ES.isEmpty {
            examples.append(BilingualExample(english: ex2EN, spanish: ex2ES))
        }

        let collocations = rawCollocations
            .split(whereSeparator: { $0 == "|" || $0 == "," })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return LexiconEntry(
            id: id,
            spanish: spanish,
            english: english,
            partOfSpeech: pos,
            domain: domain,
            frequencyRank: freqRank,
            cefrLevel: cefr,
            spanishDefinition: spanishDef,
            examples: examples,
            relatedCollocations: collocations
        )
    }

    // MARK: - Stemming Helpers for Inspector

    private static func englishStemCandidates(for text: String) -> [String] {
        let norm = normalize(text)
        guard !norm.isEmpty else { return [] }
        var candidates: [String] = []

        let tagger = NLTagger(tagSchemes: [.lemma])
        tagger.string = norm
        tagger.setLanguage(.english, range: norm.startIndex..<norm.endIndex)
        tagger.enumerateTags(in: norm.startIndex..<norm.endIndex, unit: .word, scheme: .lemma) { tag, _ in
            if let lemma = tag?.rawValue.lowercased(), !lemma.isEmpty, lemma != norm {
                candidates.append(lemma)
            }
            return false
        }

        if norm.hasSuffix("ies") && norm.count > 4 {
            candidates.append(String(norm.dropLast(3)) + "y")
        }
        if norm.hasSuffix("ing") && norm.count > 5 {
            let base = String(norm.dropLast(3))
            candidates.append(base)
            candidates.append(base + "e")
        }
        if norm.hasSuffix("ed") && norm.count > 4 {
            let base = String(norm.dropLast(2))
            candidates.append(base)
            candidates.append(base + "e")
        }
        if norm.hasSuffix("es") && norm.count > 4 {
            candidates.append(String(norm.dropLast(2)))
        }
        if norm.hasSuffix("s") && norm.count > 3 {
            candidates.append(String(norm.dropLast()))
        }

        return candidates
    }

    private static func spanishStemCandidates(for text: String) -> [String] {
        let norm = normalize(text)
        guard !norm.isEmpty else { return [] }
        var candidates: [String] = []

        let tagger = NLTagger(tagSchemes: [.lemma])
        tagger.string = text
        tagger.setLanguage(.spanish, range: text.startIndex..<text.endIndex)
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lemma) { tag, _ in
            if let lemma = tag?.rawValue.lowercased(), !lemma.isEmpty {
                candidates.append(lemma)
            }
            return false
        }

        if norm.hasSuffix("ces") && norm.count > 4 {
            candidates.append(String(norm.dropLast(3)) + "z")
        }
        if norm.hasSuffix("es") && norm.count > 4 {
            candidates.append(String(norm.dropLast(2)))
        }
        if norm.hasSuffix("as") && norm.count > 3 {
            candidates.append(String(norm.dropLast(2)) + "o")
        }
        if norm.hasSuffix("s") && norm.count > 3 {
            candidates.append(String(norm.dropLast()))
        }
        if norm.hasSuffix("a") && norm.count > 3 {
            candidates.append(String(norm.dropLast()) + "o")
        }

        return candidates
    }

    // MARK: - 30-Item In-Memory Emergency Fallback (Only Evaluated When SQLite File Is Absent)

    private static let emergencyFallbackEntries: [LexiconEntry] = [
        LexiconEntry(id: 1, spanish: "por si acaso", english: "just in case", partOfSpeech: "idiom", domain: "general", frequencyRank: 10, cefrLevel: "B1", spanishDefinition: "Como medida de precaución ante algo eventual.", examples: [BilingualExample(english: "Bring an umbrella just in case.", spanish: "Lleva un paraguas por si acaso.")], relatedCollocations: ["bring", "save", "check", "keep"]),
        LexiconEntry(id: 2, spanish: "necesito ayuda", english: "I need help", partOfSpeech: "phrase", domain: "general", frequencyRank: 12, cefrLevel: "A1", spanishDefinition: "Expresión directa para solicitar asistencia.", examples: [BilingualExample(english: "I need help with this reservation.", spanish: "Necesito ayuda con esta reserva.")], relatedCollocations: ["please", "with", "now", "urgent"]),
        LexiconEntry(id: 3, spanish: "reunión", english: "meeting", partOfSpeech: "noun", domain: "work", frequencyRank: 15, cefrLevel: "A1", spanishDefinition: "Encuentro profesional para tratar temas o tomar decisiones.", examples: [BilingualExample(english: "We have a meeting tomorrow.", spanish: "Tenemos una reunión mañana.")], relatedCollocations: ["schedule", "agenda", "team", "tomorrow"]),
        LexiconEntry(id: 4, spanish: "casa", english: "house", partOfSpeech: "noun", domain: "general", frequencyRank: 18, cefrLevel: "A1", spanishDefinition: "Vivienda donde habita una persona o familia.", examples: [BilingualExample(english: "They bought a big house.", spanish: "Compraron una casa grande.")], relatedCollocations: ["home", "big", "family", "clean"]),
        LexiconEntry(id: 5, spanish: "grande", english: "big", partOfSpeech: "adjective", domain: "general", frequencyRank: 20, cefrLevel: "A1", spanishDefinition: "De tamaño o importancia superior a lo común.", examples: [BilingualExample(english: "That is a big opportunity.", spanish: "Esa es una gran oportunidad.")], relatedCollocations: ["house", "change", "step", "idea"]),
        LexiconEntry(id: 6, spanish: "urgente", english: "urgent", partOfSpeech: "adjective", domain: "work", frequencyRank: 22, cefrLevel: "A2", spanishDefinition: "Que requiere atención inmediata.", examples: [BilingualExample(english: "This is an urgent request.", spanish: "Esta es una solicitud urgente.")], relatedCollocations: ["meeting", "call", "reply", "task"]),
        LexiconEntry(id: 7, spanish: "hola", english: "hello", partOfSpeech: "phrase", domain: "social", frequencyRank: 5, cefrLevel: "A1", spanishDefinition: "Saludo cordial universal.", examples: [BilingualExample(english: "Hello! How are you?", spanish: "¡Hola! ¿Cómo estás?")], relatedCollocations: ["everyone", "how are you", "good morning"]),
        LexiconEntry(id: 8, spanish: "gracias", english: "thank you", partOfSpeech: "phrase", domain: "social", frequencyRank: 6, cefrLevel: "A1", spanishDefinition: "Expresión fundamental para agradecer.", examples: [BilingualExample(english: "Thank you for your time.", spanish: "Gracias por tu tiempo.")], relatedCollocations: ["very much", "for your help", "so much"]),
        LexiconEntry(id: 9, spanish: "por favor", english: "please", partOfSpeech: "phrase", domain: "social", frequencyRank: 7, cefrLevel: "A1", spanishDefinition: "Fórmula de cortesía al solicitar algo.", examples: [BilingualExample(english: "One coffee, please.", spanish: "Un café, por favor.")], relatedCollocations: ["send", "confirm", "help", "wait"]),
        LexiconEntry(id: 10, spanish: "presupuesto", english: "budget", partOfSpeech: "noun", domain: "work", frequencyRank: 30, cefrLevel: "B1", spanishDefinition: "Cálculo anticipado de costos e ingresos.", examples: [BilingualExample(english: "The budget was approved.", spanish: "El presupuesto fue aprobado.")], relatedCollocations: ["approve", "annual", "review", "cost"]),
        LexiconEntry(id: 11, spanish: "informe", english: "report", partOfSpeech: "noun", domain: "work", frequencyRank: 32, cefrLevel: "A2", spanishDefinition: "Documento que expone avances o resultados.", examples: [BilingualExample(english: "I sent the monthly report.", spanish: "Envié el informe mensual.")], relatedCollocations: ["send", "summary", "final", "PDF"]),
        LexiconEntry(id: 12, spanish: "proyecto", english: "project", partOfSpeech: "noun", domain: "work", frequencyRank: 28, cefrLevel: "A1", spanishDefinition: "Conjunto planificado de tareas hacia una meta.", examples: [BilingualExample(english: "The project starts Monday.", spanish: "El proyecto comienza el lunes.")], relatedCollocations: ["team", "deadline", "manager", "plan"]),
        LexiconEntry(id: 13, spanish: "aeropuerto", english: "airport", partOfSpeech: "noun", domain: "travel", frequencyRank: 35, cefrLevel: "A1", spanishDefinition: "Terminal aérea de salida y llegada de vuelos.", examples: [BilingualExample(english: "We arrived at the airport early.", spanish: "Llegamos temprano al aeropuerto.")], relatedCollocations: ["flight", "terminal", "taxi", "gate"]),
        LexiconEntry(id: 14, spanish: "vuelo", english: "flight", partOfSpeech: "noun", domain: "travel", frequencyRank: 36, cefrLevel: "A1", spanishDefinition: "Trayecto aéreo entre dos destinos.", examples: [BilingualExample(english: "My flight is on time.", spanish: "Mi vuelo está a tiempo.")], relatedCollocations: ["direct", "boarding", "ticket", "gate"]),
        LexiconEntry(id: 15, spanish: "hotel", english: "hotel", partOfSpeech: "noun", domain: "travel", frequencyRank: 38, cefrLevel: "A1", spanishDefinition: "Establecimiento que ofrece alojamiento.", examples: [BilingualExample(english: "The hotel is downtown.", spanish: "El hotel está en el centro.")], relatedCollocations: ["room", "reservation", "lobby", "check in"]),
        LexiconEntry(id: 16, spanish: "pasaporte", english: "passport", partOfSpeech: "noun", domain: "travel", frequencyRank: 40, cefrLevel: "A1", spanishDefinition: "Documento oficial para viajes internacionales.", examples: [BilingualExample(english: "Please show your passport.", spanish: "Por favor muestre su pasaporte.")], relatedCollocations: ["valid", "border", "check", "travel"]),
        LexiconEntry(id: 17, spanish: "café", english: "coffee", partOfSpeech: "noun", domain: "food", frequencyRank: 42, cefrLevel: "A1", spanishDefinition: "Infusión aromática de granos tostados.", examples: [BilingualExample(english: "I would like a hot coffee.", spanish: "Me gustaría un café caliente.")], relatedCollocations: ["cup", "morning", "milk", "hot"]),
        LexiconEntry(id: 18, spanish: "restaurante", english: "restaurant", partOfSpeech: "noun", domain: "food", frequencyRank: 44, cefrLevel: "A1", spanishDefinition: "Establecimiento donde se sirven comidas.", examples: [BilingualExample(english: "We booked a quiet restaurant.", spanish: "Reservamos un restaurante tranquilo.")], relatedCollocations: ["menu", "table", "dinner", "check"]),
        LexiconEntry(id: 19, spanish: "agua", english: "water", partOfSpeech: "noun", domain: "food", frequencyRank: 45, cefrLevel: "A1", spanishDefinition: "Líquido esencial para hidratarse.", examples: [BilingualExample(english: "A glass of cold water, please.", spanish: "Un vaso de agua fría, por favor.")], relatedCollocations: ["glass", "cold", "bottle", "still"]),
        LexiconEntry(id: 20, spanish: "teclado", english: "keyboard", partOfSpeech: "noun", domain: "tech", frequencyRank: 48, cefrLevel: "A2", spanishDefinition: "Conjunto de teclas para introducir texto.", examples: [BilingualExample(english: "This keyboard works offline.", spanish: "Este teclado funciona sin conexión.")], relatedCollocations: ["type", "smart bar", "offline", "Spanish"]),
        LexiconEntry(id: 21, spanish: "contraseña", english: "password", partOfSpeech: "noun", domain: "tech", frequencyRank: 50, cefrLevel: "A2", spanishDefinition: "Clave secreta de acceso.", examples: [BilingualExample(english: "Never share your password.", spanish: "Nunca compartas tu contraseña.")], relatedCollocations: ["secure", "privacy", "account", "reset"]),
        LexiconEntry(id: 22, spanish: "archivo", english: "file", partOfSpeech: "noun", domain: "tech", frequencyRank: 52, cefrLevel: "A2", spanishDefinition: "Documento digital guardado en memoria.", examples: [BilingualExample(english: "Please open the attached file.", spanish: "Por favor abre el archivo adjunto.")], relatedCollocations: ["attach", "PDF", "save", "folder"]),
        LexiconEntry(id: 23, spanish: "médico", english: "doctor", partOfSpeech: "noun", domain: "health", frequencyRank: 54, cefrLevel: "A1", spanishDefinition: "Profesional de la medicina.", examples: [BilingualExample(english: "I have a doctor appointment.", spanish: "Tengo cita con el médico.")], relatedCollocations: ["clinic", "appointment", "health", "medicine"]),
        LexiconEntry(id: 24, spanish: "farmacia", english: "pharmacy", partOfSpeech: "noun", domain: "health", frequencyRank: 56, cefrLevel: "A1", spanishDefinition: "Local donde se dispensan medicamentos.", examples: [BilingualExample(english: "Where is the nearest pharmacy?", spanish: "¿Dónde está la farmacia más cercana?")], relatedCollocations: ["medicine", "open", "prescription", "nearby"]),
        LexiconEntry(id: 25, spanish: "precio", english: "price", partOfSpeech: "noun", domain: "shopping", frequencyRank: 58, cefrLevel: "A1", spanishDefinition: "Valor monetario de un producto o servicio.", examples: [BilingualExample(english: "Taxes are included in the price.", spanish: "Los impuestos están incluidos en el precio.")], relatedCollocations: ["total", "fair", "discount", "cost"]),
        LexiconEntry(id: 26, spanish: "tarjeta", english: "card", partOfSpeech: "noun", domain: "shopping", frequencyRank: 60, cefrLevel: "A1", spanishDefinition: "Medio de pago bancario o identificación.", examples: [BilingualExample(english: "Can I pay by card?", spanish: "¿Puedo pagar con tarjeta?")], relatedCollocations: ["credit", "pay", "receipt", "accept"]),
        LexiconEntry(id: 27, spanish: "mañana", english: "tomorrow", partOfSpeech: "adverb", domain: "time", frequencyRank: 14, cefrLevel: "A1", spanishDefinition: "En el día siguiente a hoy.", examples: [BilingualExample(english: "See you tomorrow morning.", spanish: "Nos vemos mañana por la mañana.")], relatedCollocations: ["morning", "afternoon", "meeting", "early"]),
        LexiconEntry(id: 28, spanish: "hoy", english: "today", partOfSpeech: "adverb", domain: "time", frequencyRank: 13, cefrLevel: "A1", spanishDefinition: "En el día actual.", examples: [BilingualExample(english: "Everything is ready today.", spanish: "Todo está listo hoy.")], relatedCollocations: ["morning", "now", "schedule", "ready"]),
        LexiconEntry(id: 29, spanish: "feliz", english: "happy", partOfSpeech: "adjective", domain: "emotions", frequencyRank: 62, cefrLevel: "A1", spanishDefinition: "Que siente alegría o satisfacción.", examples: [BilingualExample(english: "I am very happy with the result.", spanish: "Estoy muy feliz con el resultado.")], relatedCollocations: ["very", "glad", "team", "today"]),
        LexiconEntry(id: 30, spanish: "necesito", english: "I need", partOfSpeech: "verb", domain: "general", frequencyRank: 11, cefrLevel: "A1", spanishDefinition: "Primera persona singular de necesitar.", examples: [BilingualExample(english: "I need more details, please.", spanish: "Necesito más detalles, por favor.")], relatedCollocations: ["help", "time", "information", "confirm"]),
        LexiconEntry(id: 31, spanish: "una", english: "a", partOfSpeech: "determiner", domain: "general", frequencyRank: 4, cefrLevel: "A1", spanishDefinition: "Artículo indeterminado femenino singular.", examples: [BilingualExample(english: "I have a question.", spanish: "Tengo una pregunta.")], relatedCollocations: ["question", "meeting", "option"]),
        LexiconEntry(id: 32, spanish: "un", english: "a", partOfSpeech: "determiner", domain: "general", frequencyRank: 3, cefrLevel: "A1", spanishDefinition: "Artículo indeterminado masculino singular.", examples: [BilingualExample(english: "Give me a moment.", spanish: "Dame un momento.")], relatedCollocations: ["moment", "minute", "project"]),
    ]
}
