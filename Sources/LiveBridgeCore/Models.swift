import Foundation

// MARK: - User Preferences & UI Enums

public enum SmartBarPosition: String, Codable, CaseIterable, Identifiable, Sendable {
    case top
    case bottom

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .top: return "Arriba del teclado"
        case .bottom: return "Abajo del teclado"
        }
    }
}

public enum SpeechSpeedMode: String, Codable, CaseIterable, Sendable {
    case normal
    case slow
}

public enum VoiceQualityTier: Int, Codable, Comparable, Sendable {
    case standard = 0
    case enhanced = 1
    case premium = 2

    public static func < (lhs: VoiceQualityTier, rhs: VoiceQualityTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var badgeLabel: String {
        switch self {
        case .premium: return "Premium Neural"
        case .enhanced: return "Mejorada"
        case .standard: return "Estándar"
        }
    }
}

public struct VoiceOption: Equatable, Hashable, Identifiable, Codable, Sendable {
    public let id: String
    public let name: String
    public let language: String
    public let qualityTier: VoiceQualityTier

    public init(id: String, name: String, language: String, qualityTier: VoiceQualityTier) {
        self.id = id
        self.name = name
        self.language = language
        self.qualityTier = qualityTier
    }
}

// MARK: - Lexicon & Bilingual Dictionary Models

public struct BilingualExample: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String { "\(english)|\(spanish)" }
    public let english: String
    public let spanish: String

    public init(english: String, spanish: String) {
        self.english = english
        self.spanish = spanish
    }
}

public struct LexiconEntry: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let id: Int64
    public let spanish: String
    public let english: String
    public let partOfSpeech: String
    public let domain: String
    public let frequencyRank: Int
    public let cefrLevel: String
    public let spanishDefinition: String
    public let examples: [BilingualExample]
    public let relatedCollocations: [String]

    public init(
        id: Int64,
        spanish: String,
        english: String,
        partOfSpeech: String,
        domain: String = "general",
        frequencyRank: Int = 5000,
        cefrLevel: String = "B1",
        spanishDefinition: String,
        examples: [BilingualExample] = [],
        relatedCollocations: [String] = []
    ) {
        self.id = id
        self.spanish = spanish
        self.english = english
        self.partOfSpeech = partOfSpeech
        self.domain = domain
        self.frequencyRank = frequencyRank
        self.cefrLevel = cefrLevel
        self.spanishDefinition = spanishDefinition
        self.examples = examples
        self.relatedCollocations = relatedCollocations
    }

    public var localizedPOS: String {
        switch partOfSpeech.lowercased() {
        case "noun": return "Sustantivo"
        case "verb": return "Verbo"
        case "adjective", "adj": return "Adjetivo"
        case "adverb", "adv": return "Adverbio"
        case "phrase", "idiom": return "Expresión"
        case "connector", "conjunction": return "Conector"
        case "preposition": return "Preposición"
        case "pronoun": return "Pronombre"
        default: return partOfSpeech.capitalized
        }
    }
}

// MARK: - Translation & Contextual Suggestion Models

public enum TranslationSource: String, Codable, Equatable, Sendable {
    case appleNeural = "Apple Translation"
    case localLexiconFTS5 = "Offline FTS5 + NLP"
    case cache = "Cache Local"
}

public struct TranslationResult: Equatable, Sendable {
    public let sourceText: String
    public let translatedText: String
    public let source: TranslationSource
    public let latencyMs: Double
    public let primaryEntry: LexiconEntry?

    public init(
        sourceText: String,
        translatedText: String,
        source: TranslationSource,
        latencyMs: Double,
        primaryEntry: LexiconEntry? = nil
    ) {
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.source = source
        self.latencyMs = latencyMs
        self.primaryEntry = primaryEntry
    }
}

public struct ContextualSuggestion: Equatable, Hashable, Identifiable, Sendable {
    public var id: String { englishTerm.lowercased() }
    public let englishTerm: String
    public let spanishMeaning: String
    public let partOfSpeech: String
    public let score: Double
    public let entry: LexiconEntry?

    public init(
        englishTerm: String,
        spanishMeaning: String,
        partOfSpeech: String,
        score: Double,
        entry: LexiconEntry? = nil
    ) {
        self.englishTerm = englishTerm
        self.spanishMeaning = spanishMeaning
        self.partOfSpeech = partOfSpeech
        self.score = score
        self.entry = entry
    }
}

public enum OfflinePackStatus: String, Equatable, Sendable {
    case installed
    case supportedNeedsDownload
    case unsupportedOrSimulator
    case checking

    public var statusDescription: String {
        switch self {
        case .installed:
            return "Instalado y listo 100% offline (ES ↔ EN)"
        case .supportedNeedsDownload:
            return "Disponible para descarga offline"
        case .unsupportedOrSimulator:
            return "Modo Simulador / Respaldo FTS5 activo"
        case .checking:
            return "Verificando disponibilidad..."
        }
    }
}
