import Foundation
import NaturalLanguage
#if canImport(UIKit)
import UIKit
#endif

/// Offline contextual suggestion engine engineered for iPhone 14 (A15 Bionic, zero Apple Intelligence dependency).
/// Combines `NLTagger`, lazy `NLEmbedding.wordEmbedding(for: .english)`, `UITextChecker` (`en_US`),
/// and `LexiconRepository` collocations + domain inference within the < 35 MB extension memory budget.
public final class OfflineNLPContextEngine: @unchecked Sendable {
    public static let shared = OfflineNLPContextEngine()

    private let lexicon: LexiconRepository
    private let suggestionCache: LRUCache<String, [ContextualSuggestion]>
    private let embeddingLock = NSLock()
    private var cachedEnglishEmbedding: NLEmbedding?
    private var didAttemptEmbeddingLoad = false

    private static let englishStopwords: Set<String> = [
        "a", "an", "the", "to", "of", "in", "on", "at", "for", "with", "by", "from",
        "and", "or", "but", "is", "are", "am", "was", "were", "be", "been", "i",
        "you", "he", "she", "it", "we", "they", "my", "your", "our", "this", "that",
        "do", "does", "did", "not", "no", "yes", "so", "if", "as"
    ]

    private static let domainKeywordSignals: [String: Set<String>] = [
        "work": [
            "reunion", "proyecto", "presupuesto", "informe", "factura", "contrato", "cliente",
            "oficina", "jefe", "gerente", "equipo", "plazo", "propuesta", "agenda", "salario",
            "meeting", "project", "budget", "report", "invoice", "contract", "client", "deadline"
        ],
        "travel": [
            "aeropuerto", "vuelo", "avion", "hotel", "pasaporte", "maleta", "equipaje", "boleto",
            "tren", "taxi", "estacion", "embarque", "habitacion", "reserva", "reservacion", "aduana",
            "airport", "flight", "passport", "luggage", "suitcase", "ticket", "hotel", "boarding"
        ],
        "food": [
            "comida", "restaurante", "cafe", "agua", "menu", "cena", "almuerzo", "desayuno",
            "cuenta", "mesa", "pollo", "ensalada", "sopa", "postre", "bebida", "propina",
            "food", "restaurant", "coffee", "menu", "dinner", "lunch", "breakfast", "dish"
        ],
        "tech": [
            "teclado", "computadora", "aplicacion", "codigo", "contrasena", "archivo", "servidor",
            "pantalla", "bateria", "cargador", "red", "sistema", "enlace", "correo", "actualizacion",
            "keyboard", "computer", "app", "password", "file", "server", "battery", "update"
        ],
        "health": [
            "medico", "doctor", "hospital", "farmacia", "salud", "dolor", "fiebre", "medicina",
            "pastilla", "alergia", "descanso", "clinica", "emergencia", "receta",
            "doctor", "hospital", "pharmacy", "health", "pain", "fever", "medicine", "allergy"
        ],
        "shopping": [
            "tienda", "precio", "descuento", "tarjeta", "efectivo", "compra", "comprar", "pagar",
            "reembolso", "recibo", "envio", "pedido", "talla", "oferta", "banco",
            "store", "price", "discount", "card", "cash", "refund", "receipt", "shipping"
        ],
        "time": [
            "hora", "manana", "semana", "mes", "calendario", "temprano", "tarde", "lunes", "viernes",
            "tomorrow", "schedule", "week", "month", "early", "late", "Monday", "Friday"
        ],
        "emotions": [
            "feliz", "triste", "cansado", "preocupado", "emocionado", "calma", "estres", "orgullo",
            "agradecido", "alegria", "miedo", "animo",
            "happy", "tired", "worried", "excited", "grateful", "calm", "stress"
        ],
        "social": [
            "hola", "amigo", "familia", "cumpleanos", "fiesta", "invitacion", "gracias", "charla",
            "hello", "friend", "family", "birthday", "party", "thank", "welcome"
        ]
    ]

    private static let conversationalStarterSeeds: [(english: String, spanish: String, pos: String)] = [
        ("I would like", "me gustaría", "phrase"),
        ("thank you", "gracias", "phrase"),
        ("just in case", "por si acaso", "idiom"),
        ("let me know", "avísame", "phrase"),
        ("how are you?", "¿cómo estás?", "phrase"),
        ("as soon as possible", "lo antes posible", "phrase")
    ]

    public init(lexicon: LexiconRepository = .shared, cacheCapacity: Int = 64) {
        self.lexicon = lexicon
        self.suggestionCache = LRUCache(capacity: cacheCapacity)
    }

    /// Immediately releases cached suggestions and the lazy `NLEmbedding` reference upon memory warning.
    public func purgeMemory() {
        suggestionCache.removeAll()
        embeddingLock.lock()
        cachedEnglishEmbedding = nil
        didAttemptEmbeddingLoad = false
        embeddingLock.unlock()
    }

    /// Infers the most relevant domain (`work`, `travel`, `food`, `tech`, `health`, `shopping`, `time`, `emotions`, `social`, or `general`)
    /// from the active Spanish and English context.
    public func inferDomain(spanishContext: String, englishTranslation: String) -> String {
        let esTokens = LexiconRepository.normalize(spanishContext).split(separator: " ").map(String.init)
        let enTokens = LexiconRepository.normalize(englishTranslation).split(separator: " ").map(String.init)
        let allTokens = esTokens + enTokens

        guard !allTokens.isEmpty else { return "general" }

        var domainScores: [String: Int] = [:]

        // 1. Direct keyword signals (weighted toward the end of the user's current sentence)
        for (idx, token) in allTokens.suffix(12).enumerated() {
            let recencyWeight = 2 + (idx / 3)
            for (domain, keywords) in Self.domainKeywordSignals where keywords.contains(token) {
                domainScores[domain, default: 0] += recencyWeight * 2
            }
        }

        // 2. Lexicon entry domain votes for the last salient Spanish/English tokens
        for token in esTokens.suffix(5) where token.count >= 3 {
            if let entry = lexicon.lookupExactSpanish(token), entry.domain != "general" {
                domainScores[entry.domain, default: 0] += 3
            }
        }
        for token in enTokens.suffix(5) where token.count >= 3 && !Self.englishStopwords.contains(token) {
            if let entry = lexicon.lookupExactEnglish(token), entry.domain != "general" {
                domainScores[entry.domain, default: 0] += 3
            }
        }

        return domainScores.max(by: { $0.value < $1.value })?.key ?? "general"
    }

    /// Returns 3 to 5 high-value, deduplicated English contextual suggestions with Spanish meanings and optional `LexiconEntry`.
    public func suggestContextualWords(
        spanishContext: String,
        englishTranslation: String,
        limit: Int = 5
    ) -> [ContextualSuggestion] {
        let targetLimit = max(3, min(limit, 5))
        let trimmedES = spanishContext.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEN = englishTranslation.trimmingCharacters(in: .whitespacesAndNewlines)

        let cacheKey = "\(LexiconRepository.normalize(trimmedES))||\(LexiconRepository.normalize(trimmedEN))||\(targetLimit)"
        if let cached = suggestionCache.value(forKey: cacheKey), cached.count >= 3 {
            return cached
        }

        // Empty or minimal context -> high-utility conversational starters
        if trimmedES.isEmpty && trimmedEN.isEmpty {
            let starters = buildConversationalStarters(limit: targetLimit)
            suggestionCache.setValue(starters, forKey: cacheKey)
            return starters
        }

        let activeEnglishTokens = Set(
            LexiconRepository.normalize(trimmedEN)
                .split(separator: " ")
                .map(String.init)
        )
        let normalizedFullEN = LexiconRepository.normalize(trimmedEN)

        var collected: [ContextualSuggestion] = []
        var seenTerms = activeEnglishTokens
        if !normalizedFullEN.isEmpty {
            seenTerms.insert(normalizedFullEN)
        }

        func appendCandidate(
            englishTerm: String,
            spanishMeaning: String,
            pos: String,
            score: Double,
            entry: LexiconEntry?
        ) {
            guard collected.count < targetLimit else { return }
            let cleanEN = englishTerm.trimmingCharacters(in: .whitespacesAndNewlines)
            let normEN = LexiconRepository.normalize(cleanEN)
            guard !cleanEN.isEmpty, !normEN.isEmpty else { return }
            guard !seenTerms.contains(normEN) else { return }

            seenTerms.insert(normEN)
            collected.append(
                ContextualSuggestion(
                    englishTerm: cleanEN,
                    spanishMeaning: spanishMeaning,
                    partOfSpeech: pos,
                    score: score,
                    entry: entry
                )
            )
        }

        let domain = inferDomain(spanishContext: trimmedES, englishTranslation: trimmedEN)
        let taggedEnglish = extractSalientEnglishTokens(from: trimmedEN)
        let esTokens = LexiconRepository.normalize(trimmedES).split(separator: " ").map(String.init)

        // Stage 1: Exact phrase & recent token collocations from LexiconRepository
        var anchorEntries: [LexiconEntry] = []
        if !trimmedES.isEmpty, let fullEntry = lexicon.lookupExactSpanish(trimmedES) {
            anchorEntries.append(fullEntry)
        }
        for esToken in esTokens.suffix(4).reversed() where esToken.count >= 3 {
            if let entry = lexicon.lookupExactSpanish(esToken) {
                anchorEntries.append(entry)
            }
        }
        for item in taggedEnglish.suffix(3).reversed() {
            if let entry = lexicon.inspectWordOrPhrase(item.lemma) ?? lexicon.inspectWordOrPhrase(item.word) {
                anchorEntries.append(entry)
            }
        }

        var collocationRank = 0
        for anchor in anchorEntries {
            for col in anchor.relatedCollocations {
                guard collected.count < targetLimit else { break }
                let linked = lexicon.inspectWordOrPhrase(col)
                let esMeaning = linked?.spanish ?? anchor.spanish
                let pos = linked?.partOfSpeech ?? "phrase"
                let score = max(0.72, 0.98 - Double(collocationRank) * 0.03)
                appendCandidate(
                    englishTerm: col,
                    spanishMeaning: esMeaning,
                    pos: pos,
                    score: score,
                    entry: linked
                )
                collocationRank += 1
            }
        }

        // Stage 2: UITextChecker (`en_US`) partial completion when last English token is a prefix (Main Thread safe)
        if collected.count < targetLimit,
           let lastRawWord = trimmedEN.split(separator: " ").last.map(String.init) {
            let normLast = LexiconRepository.normalize(lastRawWord)
            if normLast.count >= 3 && lexicon.lookupExactEnglish(normLast) == nil {
                for completion in spellCompletions(forPrefix: normLast, maxCount: 3) {
                    guard collected.count < targetLimit else { break }
                    if let entry = lexicon.lookupExactEnglish(completion) {
                        appendCandidate(
                            englishTerm: entry.english,
                            spanishMeaning: entry.spanish,
                            pos: entry.partOfSpeech,
                            score: 0.86,
                            entry: entry
                        )
                    }
                }
            }
        }

        // Stage 3: Native iOS `NLEmbedding.wordEmbedding(for: .english)` semantic neighbors
        if collected.count < targetLimit,
           let focusToken = taggedEnglish.last?.lemma ?? taggedEnglish.last?.word,
           let embedding = loadEnglishEmbeddingIfAvailable() {
            let neighbors = embedding.neighbors(for: focusToken.lowercased(), maximumCount: 6)
            for (neighborWord, distance) in neighbors {
                guard collected.count < targetLimit else { break }
                guard !Self.englishStopwords.contains(neighborWord.lowercased()) else { continue }
                if let entry = lexicon.lookupExactEnglish(neighborWord) {
                    let similarity = max(0.60, min(0.92, 1.0 - (distance / 2.0)))
                    appendCandidate(
                        englishTerm: entry.english,
                        spanishMeaning: entry.spanish,
                        pos: entry.partOfSpeech,
                        score: similarity,
                        entry: entry
                    )
                }
            }
        }

        // Stage 4: High-frequency domain vocabulary from LexiconRepository
        if collected.count < targetLimit {
            let domainEntries = lexicon.topEntriesForDomain(
                domain,
                excluding: seenTerms,
                limit: targetLimit + 3
            )
            for (idx, entry) in domainEntries.enumerated() {
                guard collected.count < targetLimit else { break }
                appendCandidate(
                    englishTerm: entry.english,
                    spanishMeaning: entry.spanish,
                    pos: entry.partOfSpeech,
                    score: max(0.55, 0.78 - Double(idx) * 0.03),
                    entry: entry
                )
            }
        }

        // Stage 5: Guaranteed fallback fill (never fewer than 3 suggestions)
        if collected.count < targetLimit {
            for starter in buildConversationalStarters(limit: 6) {
                guard collected.count < targetLimit else { break }
                appendCandidate(
                    englishTerm: starter.englishTerm,
                    spanishMeaning: starter.spanishMeaning,
                    pos: starter.partOfSpeech,
                    score: starter.score,
                    entry: starter.entry
                )
            }
        }

        suggestionCache.setValue(collected, forKey: cacheKey)
        return collected
    }

    // MARK: - Internal NLP Helpers

    private func extractSalientEnglishTokens(from text: String) -> [(word: String, lemma: String, pos: String)] {
        guard !text.isEmpty else { return [] }

        let tagger = NLTagger(tagSchemes: [.lexicalClass, .lemma])
        tagger.string = text
        let fullRange = text.startIndex..<text.endIndex
        tagger.setLanguage(.english, range: fullRange)

        var tokens: [(word: String, lemma: String, pos: String)] = []
        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .omitOther]

        tagger.enumerateTags(in: fullRange, unit: .word, scheme: .lexicalClass, options: options) { tag, tokenRange in
            let word = String(text[tokenRange])
            let lower = word.lowercased()
            guard lower.count >= 2, !Self.englishStopwords.contains(lower) else {
                return true
            }

            let lemmaTag = tagger.tag(at: tokenRange.lowerBound, unit: .word, scheme: .lemma).0
            let lemma = lemmaTag?.rawValue.lowercased() ?? lower

            let posName: String
            switch tag {
            case .noun: posName = "noun"
            case .verb: posName = "verb"
            case .adjective: posName = "adjective"
            case .adverb: posName = "adverb"
            default: posName = "word"
            }

            tokens.append((word: lower, lemma: lemma, pos: posName))
            return true
        }
        return tokens
    }

    private func loadEnglishEmbeddingIfAvailable() -> NLEmbedding? {
        embeddingLock.lock()
        defer { embeddingLock.unlock() }

        if let cachedEnglishEmbedding {
            return cachedEnglishEmbedding
        }
        if didAttemptEmbeddingLoad {
            return nil
        }
        didAttemptEmbeddingLoad = true
        let loaded = NLEmbedding.wordEmbedding(for: .english)
        cachedEnglishEmbedding = loaded
        return loaded
    }

    private func spellCompletions(forPrefix prefix: String, maxCount: Int) -> [String] {
        #if canImport(UIKit)
        guard Thread.isMainThread else { return [] }
        let checker = UITextChecker()
        let nsRange = NSRange(location: 0, length: prefix.utf16.count)
        guard let completions = checker.completions(
            forPartialWordRange: nsRange,
            in: prefix,
            language: "en_US"
        ) else {
            return []
        }
        return Array(completions.prefix(maxCount))
        #else
        return []
        #endif
    }

    private func buildConversationalStarters(limit: Int) -> [ContextualSuggestion] {
        var starters: [ContextualSuggestion] = []
        for (idx, seed) in Self.conversationalStarterSeeds.prefix(limit).enumerated() {
            let entry = lexicon.inspectWordOrPhrase(seed.english) ?? lexicon.lookupExactSpanish(seed.spanish)
            starters.append(
                ContextualSuggestion(
                    englishTerm: entry?.english ?? seed.english,
                    spanishMeaning: entry?.spanish ?? seed.spanish,
                    partOfSpeech: entry?.partOfSpeech ?? seed.pos,
                    score: 0.90 - Double(idx) * 0.04,
                    entry: entry
                )
            )
        }
        return starters
    }
}
