import Foundation
import NaturalLanguage
import Combine
#if canImport(SwiftUI)
import SwiftUI
#endif
#if canImport(Translation)
import Translation
#endif

public enum TranslationBridgeError: Error, LocalizedError, Sendable {
    case sessionUnavailable
    case timedOut
    case emptyInput

    public var errorDescription: String? {
        switch self {
        case .sessionUnavailable:
            return "La sesión on-device de Apple Translation no está activa."
        case .timedOut:
            return "Apple Translation superó el presupuesto de latencia de 650 ms."
        case .emptyInput:
            return "El texto de entrada está vacío."
        }
    }
}

// MARK: - Apple Translation Framework Bridge (iOS 18.0+)

/// Coordinates async translation jobs and offline language pack checks between SwiftUI's `.translationTask`
/// and `TranslationEngine` without crossing non-Sendable `TranslationSession` instances across actors.
@MainActor
public final class TranslationSessionBridge: ObservableObject {
    fileprivate struct TranslationJob: Sendable {
        let id: UUID
        let text: String
    }

    @Published public private(set) var isReady: Bool = false
    public var isSessionReady: Bool { isReady }

    @Published public private(set) var packStatus: OfflinePackStatus = .checking
    @Published fileprivate private(set) var downloadCompletionCount: Int = 0

    private var activeSessionToken: UUID?
    private var jobStreamContinuation: AsyncStream<TranslationJob>.Continuation?
    private var pendingContinuations: [UUID: CheckedContinuation<String, Error>] = [:]

    public init() {}

    #if canImport(Translation)
    @available(iOS 18.0, *)
    public static func makeDefaultConfiguration() -> TranslationSession.Configuration {
        TranslationSession.Configuration(
            source: Locale.Language(identifier: "es"),
            target: Locale.Language(identifier: "en")
        )
    }
    #endif

    /// Checks on-device ES -> EN offline pack installation status.
    /// Safely detects iOS Simulator where `com.apple.translationd` does not execute neural inference.
    @discardableResult
    public func checkLanguagePackStatus() async -> OfflinePackStatus {
        #if targetEnvironment(simulator)
        self.packStatus = .unsupportedOrSimulator
        return .unsupportedOrSimulator
        #elseif canImport(Translation)
        if #available(iOS 18.0, *) {
            let availability = LanguageAvailability()
            let source = Locale.Language(identifier: "es")
            let target = Locale.Language(identifier: "en")
            let status = await availability.status(from: source, to: target)
            let mapped: OfflinePackStatus
            switch status {
            case .installed:
                mapped = .installed
            case .supported:
                mapped = .supportedNeedsDownload
            case .unsupported:
                mapped = .unsupportedOrSimulator
            @unknown default:
                mapped = .unsupportedOrSimulator
            }
            self.packStatus = mapped
            return mapped
        } else {
            self.packStatus = .unsupportedOrSimulator
            return .unsupportedOrSimulator
        }
        #else
        self.packStatus = .unsupportedOrSimulator
        return .unsupportedOrSimulator
        #endif
    }

    /// Sends a translation request to the active `.translationTask` session loop.
    public func translateViaAppleSession(_ text: String) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TranslationBridgeError.emptyInput }
        guard isReady, let streamContinuation = jobStreamContinuation else {
            throw TranslationBridgeError.sessionUnavailable
        }

        let jobID = UUID()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                pendingContinuations[jobID] = continuation
                let yieldResult = streamContinuation.yield(TranslationJob(id: jobID, text: trimmed))
                if case .terminated = yieldResult {
                    pendingContinuations.removeValue(forKey: jobID)?
                        .resume(throwing: TranslationBridgeError.sessionUnavailable)
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.completeJob(id: jobID, result: .failure(CancellationError()))
            }
        }
    }

    /// Tears down the active translation stream and cancels any pending requests (e.g., on `viewWillDisappear` or secure field).
    public func detachSession() {
        activeSessionToken = nil
        isReady = false
        jobStreamContinuation?.finish()
        jobStreamContinuation = nil
        failAllPendingJobs(with: CancellationError())
    }

    // MARK: - Internal Stream Coordination

    fileprivate func openJobStream() -> (UUID, AsyncStream<TranslationJob>) {
        detachSession()
        let token = UUID()
        activeSessionToken = token

        var capturedContinuation: AsyncStream<TranslationJob>.Continuation?
        let stream = AsyncStream<TranslationJob> { continuation in
            capturedContinuation = continuation
        }
        self.jobStreamContinuation = capturedContinuation
        self.isReady = true
        return (token, stream)
    }

    fileprivate func closeJobStream(token: UUID) {
        guard activeSessionToken == token else { return }
        detachSession()
    }

    fileprivate func completeJob(id: UUID, result: Result<String, Error>) {
        guard let continuation = pendingContinuations.removeValue(forKey: id) else { return }
        continuation.resume(with: result)
    }

    fileprivate func recordDownloadCompletion() {
        downloadCompletionCount &+= 1
    }

    private func failAllPendingJobs(with error: Error) {
        let current = pendingContinuations
        pendingContinuations.removeAll()
        for (_, continuation) in current {
            continuation.resume(throwing: error)
        }
    }
}

#if canImport(SwiftUI) && canImport(Translation)
@available(iOS 18.0, *)
private struct LiveBridgeTranslationSessionModifier: ViewModifier {
    @ObservedObject var bridge: TranslationSessionBridge
    let triggerDownloadConfig: TranslationSession.Configuration?
    let onDownloadFinished: ((OfflinePackStatus) -> Void)?

    @State private var passiveInstalledConfig: TranslationSession.Configuration?

    private var effectiveConfiguration: TranslationSession.Configuration? {
        triggerDownloadConfig ?? passiveInstalledConfig
    }

    func body(content: Content) -> some View {
        let shouldDownload = (triggerDownloadConfig != nil)
        let activeBridge = bridge

        return content
            .task {
                let status = await activeBridge.checkLanguagePackStatus()
                if status == .installed && passiveInstalledConfig == nil {
                    passiveInstalledConfig = TranslationSessionBridge.makeDefaultConfiguration()
                }
            }
            .onChange(of: bridge.downloadCompletionCount) { _, _ in
                if bridge.packStatus == .installed && passiveInstalledConfig == nil {
                    passiveInstalledConfig = TranslationSessionBridge.makeDefaultConfiguration()
                }
                onDownloadFinished?(bridge.packStatus)
            }
            .translationTask(effectiveConfiguration) { session in
                if shouldDownload {
                    try? await session.prepareTranslation()
                    let updatedStatus = await activeBridge.checkLanguagePackStatus()
                    await activeBridge.recordDownloadCompletion()
                    guard updatedStatus == .installed else { return }
                } else {
                    let currentStatus = await activeBridge.checkLanguagePackStatus()
                    guard currentStatus == .installed else { return }
                }

                let (token, stream) = await activeBridge.openJobStream()
                defer {
                    Task { @MainActor in
                        activeBridge.closeJobStream(token: token)
                    }
                }

                for await job in stream {
                    if Task.isCancelled {
                        await activeBridge.completeJob(id: job.id, result: .failure(CancellationError()))
                        break
                    }
                    do {
                        let response = try await session.translate(job.text)
                        await activeBridge.completeJob(id: job.id, result: .success(response.targetText))
                    } catch {
                        await activeBridge.completeJob(id: job.id, result: .failure(error))
                    }
                }
            }
    }
}

@available(iOS 18.0, *)
public extension View {
    /// Attaches an iOS 18 `.translationTask` ES -> EN session to `TranslationSessionBridge`.
    /// When `triggerDownloadConfig` is provided from `LiveBridgeApp`, triggers `session.prepareTranslation()`
    /// to download offline models and reports completion via `onDownloadFinished`.
    func attachLiveBridgeTranslationSession(
        bridge: TranslationSessionBridge,
        triggerDownloadConfig: TranslationSession.Configuration? = nil,
        onDownloadFinished: ((OfflinePackStatus) -> Void)? = nil
    ) -> some View {
        modifier(
            LiveBridgeTranslationSessionModifier(
                bridge: bridge,
                triggerDownloadConfig: triggerDownloadConfig,
                onDownloadFinished: onDownloadFinished
            )
        )
    }
}
#endif

// MARK: - Hybrid Offline Translation Engine (LRU Cache -> Apple Neural 650ms -> SQLite FTS5/NLP Composer)

public final class TranslationEngine: @unchecked Sendable {
    public static let shared = TranslationEngine()

    public static let neuralTimeoutNanoseconds: UInt64 = 650_000_000

    private let lexicon: LexiconRepository
    private let cache: LRUCache<String, TranslationResult>

    public init(lexicon: LexiconRepository = .shared, cacheCapacity: Int = 64) {
        self.lexicon = lexicon
        self.cache = LRUCache(capacity: cacheCapacity)
    }

    public var cachedCount: Int {
        cache.count
    }

    /// Immediately clears all cached translations on memory warning or `isSecureTextEntry`.
    public func purgeMemory() {
        cache.removeAll()
    }

    /// Hybrid offline translation pipeline:
    /// - Tier 1: O(1) `LRUCache` (< 0.05 ms)
    /// - Tier 2: Apple `TranslationSession` via `TranslationSessionBridge` with strict 650 ms timeout
    /// - Tier 3: Deterministic `OfflineLexiconComposer` over SQLite FTS5 + `NLTagger` (< 6 ms)
    public func translate(
        _ spanishText: String,
        bridge: TranslationSessionBridge? = nil,
        allowAppleNeural: Bool = true
    ) async -> TranslationResult {
        let startTime = CFAbsoluteTimeGetCurrent()
        let trimmed = spanishText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            return TranslationResult(
                sourceText: spanishText,
                translatedText: "",
                source: .localLexiconFTS5,
                latencyMs: 0.0,
                primaryEntry: nil
            )
        }

        // Tier 1: LRU Cache
        if let cached = cache.value(forKey: trimmed) {
            let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
            return TranslationResult(
                sourceText: spanishText,
                translatedText: cached.translatedText,
                source: .cache,
                latencyMs: elapsedMs,
                primaryEntry: cached.primaryEntry
            )
        }

        // Tier 2: Apple on-device TranslationSession with strict 650 ms timeout
        if allowAppleNeural, let bridge, await bridge.isReady {
            if let neuralTranslation = await attemptNeuralTranslationWithTimeout(trimmed, bridge: bridge) {
                let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                let primary = resolvePrimaryEntry(for: trimmed)
                let result = TranslationResult(
                    sourceText: spanishText,
                    translatedText: neuralTranslation,
                    source: .appleNeural,
                    latencyMs: elapsedMs,
                    primaryEntry: primary
                )
                cache.setValue(result, forKey: trimmed)
                return result
            }
        }

        // Tier 3: Instant Offline SQLite FTS5 + NLTagger Morphosyntactic Composer
        let composed = translateWithOfflineComposer(spanishText)
        let totalElapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
        let finalResult = TranslationResult(
            sourceText: spanishText,
            translatedText: composed.translatedText,
            source: .localLexiconFTS5,
            latencyMs: totalElapsedMs,
            primaryEntry: composed.primaryEntry
        )
        cache.setValue(finalResult, forKey: trimmed)
        return finalResult
    }

    private func attemptNeuralTranslationWithTimeout(
        _ text: String,
        bridge: TranslationSessionBridge
    ) async -> String? {
        let timeoutNs = Self.neuralTimeoutNanoseconds
        return await withThrowingTaskGroup(of: String?.self) { group in
            group.addTask {
                let output = try await bridge.translateViaAppleSession(text)
                let clean = output.trimmingCharacters(in: .whitespacesAndNewlines)
                return clean.isEmpty ? nil : clean
            }
            group.addTask {
                try await Task.sleep(nanoseconds: timeoutNs)
                return nil
            }

            var resolved: String? = nil
            do {
                if let first = try await group.next() {
                    resolved = first
                }
            } catch {
                resolved = nil
            }
            group.cancelAll()
            return resolved
        }
    }

    // MARK: - Tier 3: Resilient Offline Composer (< 6 ms)

    private struct ComposedUnit {
        var english: String
        var pos: String
        var entry: LexiconEntry?
        var isMultiWord: Bool
    }

    /// Translates Spanish words, idioms, and multi-clause sentences using greedy longest n-gram lookup (5 -> 2 words),
    /// `NLTagger` Spanish lemma/POS analysis, Spanish negation fusion, and `Noun + Adjective -> Adjective + Noun` inversion.
    public func translateWithOfflineComposer(_ spanishText: String) -> TranslationResult {
        let t0 = CFAbsoluteTimeGetCurrent()
        let trimmed = spanishText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            return TranslationResult(
                sourceText: spanishText,
                translatedText: "",
                source: .localLexiconFTS5,
                latencyMs: 0.0,
                primaryEntry: nil
            )
        }

        let (bodyWithoutOuterPunct, trailingPunct, startsUppercase) = Self.extractPunctuationEnvelope(from: trimmed)

        guard !bodyWithoutOuterPunct.isEmpty else {
            return TranslationResult(
                sourceText: spanishText,
                translatedText: trailingPunct,
                source: .localLexiconFTS5,
                latencyMs: (CFAbsoluteTimeGetCurrent() - t0) * 1000.0,
                primaryEntry: nil
            )
        }

        // 1. Direct full-phrase / single-word hit in SQLite index
        if let exactMatch = lexicon.lookupExactSpanish(bodyWithoutOuterPunct) {
            let formatted = Self.formatFinalSentence(
                rawEnglish: Self.stripTerminalPunctuation(exactMatch.english),
                capitalizeFirst: startsUppercase,
                trailingPunctuation: trailingPunct.isEmpty
                    ? Self.extractTerminalPunctuation(from: exactMatch.english, sourceHadQuestion: trimmed.contains("?"))
                    : trailingPunct
            )
            return TranslationResult(
                sourceText: spanishText,
                translatedText: formatted,
                source: .localLexiconFTS5,
                latencyMs: (CFAbsoluteTimeGetCurrent() - t0) * 1000.0,
                primaryEntry: exactMatch
            )
        }

        // 2. Clause-aware greedy n-gram segmentation + token translation
        let clauses = Self.splitIntoClausesPreservingDelimiters(bodyWithoutOuterPunct)
        var renderedClauses: [String] = []
        var candidateEntries: [LexiconEntry] = []

        for (clauseText, delimiter) in clauses {
            let (translatedClause, clauseEntries) = translateClause(clauseText)
            if !translatedClause.isEmpty {
                renderedClauses.append(translatedClause + delimiter)
            } else if !delimiter.isEmpty {
                renderedClauses.append(delimiter)
            }
            candidateEntries.append(contentsOf: clauseEntries)
        }

        let joinedEnglish = renderedClauses
            .joined(separator: " ")
            .replacingOccurrences(of: " ,", with: ",")
            .replacingOccurrences(of: " ;", with: ";")
            .replacingOccurrences(of: " :", with: ":")

        let finalEnglish = Self.formatFinalSentence(
            rawEnglish: joinedEnglish,
            capitalizeFirst: startsUppercase,
            trailingPunctuation: trailingPunct
        )

        let salientEntry = Self.selectMostSalientEntry(from: candidateEntries)
        return TranslationResult(
            sourceText: spanishText,
            translatedText: finalEnglish,
            source: .localLexiconFTS5,
            latencyMs: (CFAbsoluteTimeGetCurrent() - t0) * 1000.0,
            primaryEntry: salientEntry
        )
    }

    private func translateClause(_ clause: String) -> (String, [LexiconEntry]) {
        let rawTokens = clause
            .replacingOccurrences(of: "¿", with: " ")
            .replacingOccurrences(of: "¡", with: " ")
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
            .filter { !$0.isEmpty }

        guard !rawTokens.isEmpty else { return ("", []) }

        // Pre-compute NLTagger Spanish lemmas & lexical classes for the clause
        let taggerInfo = Self.analyzeSpanishTokens(in: clause)
        var units: [ComposedUnit] = []
        var matchedEntries: [LexiconEntry] = []

        var index = 0
        while index < rawTokens.count {
            let maxWindow = min(5, rawTokens.count - index)
            var matchedMultiWord = false

            if maxWindow >= 2 {
                for window in stride(from: maxWindow, through: 2, by: -1) {
                    let ngram = rawTokens[index..<(index + window)].joined(separator: " ")
                    if let phraseEntry = lexicon.lookupExactSpanish(ngram) {
                        let cleanEN = Self.stripTerminalPunctuation(phraseEntry.english)
                        units.append(
                            ComposedUnit(
                                english: cleanEN,
                                pos: phraseEntry.partOfSpeech.lowercased(),
                                entry: phraseEntry,
                                isMultiWord: true
                            )
                        )
                        matchedEntries.append(phraseEntry)
                        index += window
                        matchedMultiWord = true
                        break
                    }
                }
            }

            if matchedMultiWord {
                continue
            }

            let singleUnit = translateSingleToken(rawTokens[index], taggerHints: taggerInfo)
            if let entry = singleUnit.entry {
                matchedEntries.append(entry)
            }
            units.append(singleUnit)
            index += 1
        }

        // Morphosyntactic transformations (Spanish -> English)
        let afterPronounDedup = Self.deduplicateSubjectPronouns(units)
        let afterNegation = Self.applyEnglishNegationFusion(afterPronounDedup)
        let afterAdjectiveSwap = Self.applyNounAdjectiveInversion(afterNegation)
        let words = afterAdjectiveSwap.map(\.english).filter { !$0.isEmpty }
        let fixedArticles = Self.fixEnglishIndefiniteArticles(in: words.joined(separator: " "))

        return (fixedArticles, matchedEntries)
    }

    private func translateSingleToken(
        _ rawToken: String,
        taggerHints: [String: (lemma: String?, pos: String?)]
    ) -> ComposedUnit {
        let strippedToken = rawToken.trimmingCharacters(in: CharacterSet.punctuationCharacters)
        guard !strippedToken.isEmpty else {
            return ComposedUnit(english: "", pos: "other", entry: nil, isMultiWord: false)
        }

        let norm = LexiconRepository.normalize(strippedToken)

        // Spanish contractions
        if norm == "al" {
            return ComposedUnit(english: "to the", pos: "preposition", entry: nil, isMultiWord: true)
        }
        if norm == "del" {
            return ComposedUnit(english: "of the", pos: "preposition", entry: nil, isMultiWord: true)
        }

        // 1. Direct lookup in SQLite
        if let direct = lexicon.lookupExactSpanish(strippedToken) {
            return ComposedUnit(
                english: Self.stripTerminalPunctuation(direct.english),
                pos: direct.partOfSpeech.lowercased(),
                entry: direct,
                isMultiWord: direct.english.contains(" ")
            )
        }

        // 2. Verb with Spanish enclitic object pronoun (e.g., "ayudarme" -> "help me", "revisarlo" -> "review it")
        let enclitics: [(suffix: String, englishObj: String)] = [
            ("arme", "me"), ("erme", "me"), ("irme", "me"),
            ("arte", "you"), ("erte", "you"), ("irte", "you"),
            ("arnos", "us"), ("ernos", "us"), ("irnos", "us"),
            ("arlo", "it"), ("erlo", "it"), ("irlo", "it"),
            ("arla", "it"), ("erla", "it"), ("irla", "it"),
            ("arlos", "them"), ("erlos", "them"), ("irlos", "them"),
            ("arlas", "them"), ("erlas", "them"), ("irlas", "them")
        ]
        for item in enclitics where norm.hasSuffix(item.suffix) && norm.count > item.suffix.count + 1 {
            let infCandidate = String(norm.dropLast(item.suffix.count - 2))
            if let verbEntry = lexicon.lookupExactSpanish(infCandidate) {
                let baseVerb = Self.stripLeadingTo(Self.stripTerminalPunctuation(verbEntry.english))
                return ComposedUnit(
                    english: "\(baseVerb) \(item.englishObj)",
                    pos: "verb",
                    entry: verbEntry,
                    isMultiWord: true
                )
            }
        }

        let hint = taggerHints[norm]

        // 3. NLTagger Spanish lemma lookup
        if let lemma = hint?.lemma, let lemmaEntry = lexicon.lookupExactSpanish(lemma) {
            let pos = lemmaEntry.partOfSpeech.lowercased()
            var englishWord = Self.stripTerminalPunctuation(lemmaEntry.english)
            if pos == "noun" && Self.looksPluralSpanish(norm, singularNorm: LexiconRepository.normalize(lemmaEntry.spanish)) {
                englishWord = Self.pluralizeEnglishNoun(englishWord)
            }
            return ComposedUnit(
                english: englishWord,
                pos: pos,
                entry: lemmaEntry,
                isMultiWord: englishWord.contains(" ")
            )
        }

        // 4. Morphological suffix stripping (plural nouns & feminine/plural adjectives)
        for (stem, isPluralCandidate) in Self.spanishMorphologicalCandidates(for: norm) {
            if let entry = lexicon.lookupExactSpanish(stem) {
                let pos = entry.partOfSpeech.lowercased()
                var englishWord = Self.stripTerminalPunctuation(entry.english)
                if pos == "noun" && isPluralCandidate && !englishWord.contains(" ") {
                    englishWord = Self.pluralizeEnglishNoun(englishWord)
                }
                return ComposedUnit(
                    english: englishWord,
                    pos: pos,
                    entry: entry,
                    isMultiWord: englishWord.contains(" ")
                )
            }
        }

        // 5. Preserve proper nouns / numbers / unknown words cleanly
        return ComposedUnit(
            english: strippedToken,
            pos: hint?.pos ?? "noun",
            entry: nil,
            isMultiWord: false
        )
    }

    private func resolvePrimaryEntry(for spanishText: String) -> LexiconEntry? {
        if let direct = lexicon.lookupExactSpanish(spanishText) {
            return direct
        }
        let tokens = LexiconRepository.normalize(spanishText)
            .split(separator: " ")
            .map(String.init)
            .filter { $0.count >= 3 }
        var entries: [LexiconEntry] = []
        for token in tokens {
            if let hit = lexicon.lookupExactSpanish(token) {
                entries.append(hit)
            }
        }
        return Self.selectMostSalientEntry(from: entries)
    }

    // MARK: - Morphosyntactic Rules

    private static func deduplicateSubjectPronouns(_ units: [ComposedUnit]) -> [ComposedUnit] {
        guard units.count >= 2 else { return units }
        var output: [ComposedUnit] = []
        var i = 0
        while i < units.count {
            if i + 1 < units.count && units[i].pos == "pronoun" {
                let pron = units[i].english.lowercased()
                let nextLower = units[i + 1].english.lowercased()
                if (pron == "i" && nextLower.hasPrefix("i "))
                    || (pron == "we" && nextLower.hasPrefix("we "))
                    || (pron == "you" && nextLower.hasPrefix("you "))
                    || (pron == "they" && nextLower.hasPrefix("they ")) {
                    output.append(units[i + 1])
                    i += 2
                    continue
                }
            }
            output.append(units[i])
            i += 1
        }
        return output
    }

    private static func applyEnglishNegationFusion(_ units: [ComposedUnit]) -> [ComposedUnit] {
        guard units.count >= 2 else { return units }
        var output: [ComposedUnit] = []
        var i = 0

        let directAuxNegations: [String: String] = [
            "i am": "I am not",
            "you are": "you are not",
            "we are": "we are not",
            "they are": "they are not",
            "is": "is not",
            "are": "are not",
            "was": "was not",
            "were": "were not",
            "i can": "I cannot",
            "you can": "you cannot",
            "we can": "we cannot",
            "can": "cannot",
            "could": "could not",
            "should": "should not",
            "would": "would not",
            "must": "must not"
        ]

        while i < units.count {
            if i + 1 < units.count && units[i].english.lowercased() == "no" && units[i + 1].pos == "verb" {
                let nextVerb = units[i + 1].english
                let lowerVerb = nextVerb.lowercased()

                if let fused = directAuxNegations[lowerVerb] {
                    var updated = units[i + 1]
                    updated.english = fused
                    updated.isMultiWord = true
                    output.append(updated)
                    i += 2
                    continue
                }

                if lowerVerb.hasPrefix("i will ") {
                    let rest = String(nextVerb.dropFirst("i will ".count))
                    var updated = units[i + 1]
                    updated.english = "I will not \(rest)"
                    updated.isMultiWord = true
                    output.append(updated)
                    i += 2
                    continue
                }

                if lowerVerb.hasPrefix("we will ") {
                    let rest = String(nextVerb.dropFirst("we will ".count))
                    var updated = units[i + 1]
                    updated.english = "we will not \(rest)"
                    updated.isMultiWord = true
                    output.append(updated)
                    i += 2
                    continue
                }

                if lowerVerb.hasPrefix("i ") {
                    let rest = String(nextVerb.dropFirst(2))
                    var updated = units[i + 1]
                    updated.english = "I do not \(rest)"
                    updated.isMultiWord = true
                    output.append(updated)
                    i += 2
                    continue
                }

                if lowerVerb.hasPrefix("we ") {
                    let rest = String(nextVerb.dropFirst(3))
                    var updated = units[i + 1]
                    updated.english = "we do not \(rest)"
                    updated.isMultiWord = true
                    output.append(updated)
                    i += 2
                    continue
                }

                if lowerVerb.hasPrefix("you ") {
                    let rest = String(nextVerb.dropFirst(4))
                    var updated = units[i + 1]
                    updated.english = "you do not \(rest)"
                    updated.isMultiWord = true
                    output.append(updated)
                    i += 2
                    continue
                }
            }

            output.append(units[i])
            i += 1
        }
        return output
    }

    /// Swaps Spanish `Noun + Adjective` -> English `Adjective + Noun`
    /// (and `Noun + "very" + Adjective` -> `"very" + Adjective + Noun`).
    private static func applyNounAdjectiveInversion(_ units: [ComposedUnit]) -> [ComposedUnit] {
        guard units.count >= 2 else { return units }
        var output: [ComposedUnit] = []
        var i = 0

        let preNominalOnlyAdjectives: Set<String> = [
            "first", "second", "third", "last", "next", "same", "other", "another"
        ]

        while i < units.count {
            let current = units[i]
            if current.pos == "noun" {
                // Pattern A: Noun + "very" + Adjective -> "very" + Adjective + Noun
                if i + 2 < units.count,
                   units[i + 1].english.lowercased() == "very",
                   (units[i + 2].pos == "adjective" || units[i + 2].pos == "adj"),
                   !units[i + 2].english.contains(" ") {
                    output.append(units[i + 1])
                    output.append(units[i + 2])
                    output.append(current)
                    i += 3
                    continue
                }

                // Pattern B: Noun + Adjective -> Adjective + Noun
                if i + 1 < units.count,
                   (units[i + 1].pos == "adjective" || units[i + 1].pos == "adj"),
                   !units[i + 1].english.contains(" "),
                   !preNominalOnlyAdjectives.contains(current.english.lowercased()) {
                    output.append(units[i + 1])
                    output.append(current)
                    i += 2
                    continue
                }
            }

            output.append(current)
            i += 1
        }
        return output
    }

    private static func fixEnglishIndefiniteArticles(in text: String) -> String {
        let words = text.split(separator: " ").map(String.init)
        guard words.count >= 2 else { return text }

        var fixed = words
        for i in 0..<(fixed.count - 1) where fixed[i].lowercased() == "a" {
            let nextClean = fixed[i + 1].lowercased().trimmingCharacters(in: .punctuationCharacters)
            guard let firstChar = nextClean.first else { continue }
            let needsAn: Bool
            if nextClean.hasPrefix("hour") || nextClean.hasPrefix("honest") {
                needsAn = true
            } else if nextClean.hasPrefix("user") || nextClean.hasPrefix("uni") || nextClean.hasPrefix("euro") || nextClean.hasPrefix("one") {
                needsAn = false
            } else {
                needsAn = "aeiou".contains(firstChar)
            }
            if needsAn {
                fixed[i] = (fixed[i] == "A") ? "An" : "an"
            }
        }
        return fixed.joined(separator: " ")
    }

    // MARK: - Formatting, Tokenization & Salience Helpers

    private static func extractPunctuationEnvelope(from text: String) -> (body: String, trailing: String, startsUpper: Bool) {
        var working = text
            .replacingOccurrences(of: "¿", with: "")
            .replacingOccurrences(of: "¡", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let firstLetter = working.first(where: { $0.isLetter })
        let startsUpper = firstLetter?.isUppercase ?? false

        var trailingChars: [Character] = []
        while let last = working.last, "?!.".contains(last) {
            trailingChars.insert(last, at: 0)
            working.removeLast()
        }
        let body = working.trimmingCharacters(in: .whitespacesAndNewlines)
        return (body, String(trailingChars), startsUpper)
    }

    private static func extractTerminalPunctuation(from english: String, sourceHadQuestion: Bool) -> String {
        if let last = english.last, "?!.".contains(last) {
            return String(last)
        }
        return sourceHadQuestion ? "?" : ""
    }

    private static func stripTerminalPunctuation(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = result.last, "?!.".contains(last) {
            result.removeLast()
        }
        return result
    }

    private static func stripLeadingTo(_ verb: String) -> String {
        if verb.lowercased().hasPrefix("to ") {
            return String(verb.dropFirst(3))
        }
        return verb
    }

    private static func splitIntoClausesPreservingDelimiters(_ text: String) -> [(clause: String, delimiter: String)] {
        var segments: [(String, String)] = []
        var current = ""
        for ch in text {
            if ch == "," || ch == ";" || ch == ":" {
                segments.append((current.trimmingCharacters(in: .whitespaces), String(ch)))
                current = ""
            } else {
                current.append(ch)
            }
        }
        let tail = current.trimmingCharacters(in: .whitespaces)
        if !tail.isEmpty || segments.isEmpty {
            segments.append((tail, ""))
        }
        return segments
    }

    private static func formatFinalSentence(
        rawEnglish: String,
        capitalizeFirst: Bool,
        trailingPunctuation: String
    ) -> String {
        let collapsed = rawEnglish
            .split(whereSeparator: { $0.isWhitespace })
            .map { token -> String in
                let s = String(token)
                if s == "i" { return "I" }
                if s.hasPrefix("i'") { return "I" + s.dropFirst() }
                return s
            }
            .joined(separator: " ")

        guard !collapsed.isEmpty else { return trailingPunctuation }

        var formatted = collapsed
        if capitalizeFirst, let first = formatted.first {
            formatted = String(first).uppercased() + formatted.dropFirst()
        }
        return formatted + trailingPunctuation
    }

    private static func analyzeSpanishTokens(in clause: String) -> [String: (lemma: String?, pos: String?)] {
        var info: [String: (lemma: String?, pos: String?)] = [:]
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .lemma])
        tagger.string = clause
        let range = clause.startIndex..<clause.endIndex
        tagger.setLanguage(.spanish, range: range)

        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .omitOther]
        tagger.enumerateTags(in: range, unit: .word, scheme: .lexicalClass, options: options) { tag, tokenRange in
            let token = String(clause[tokenRange])
            let norm = LexiconRepository.normalize(token)
            guard !norm.isEmpty else { return true }

            let lemma = tagger.tag(at: tokenRange.lowerBound, unit: .word, scheme: .lemma).0?.rawValue
            let mappedPOS: String?
            switch tag {
            case .noun: mappedPOS = "noun"
            case .verb: mappedPOS = "verb"
            case .adjective: mappedPOS = "adjective"
            case .adverb: mappedPOS = "adverb"
            default: mappedPOS = nil
            }
            info[norm] = (lemma: lemma, pos: mappedPOS)
            return true
        }
        return info
    }

    private static func spanishMorphologicalCandidates(for norm: String) -> [(stem: String, isPlural: Bool)] {
        var candidates: [(String, Bool)] = []
        guard norm.count >= 4 else { return candidates }

        if norm.hasSuffix("ces") && norm.count > 4 {
            candidates.append((String(norm.dropLast(3)) + "z", true))
        }
        if norm.hasSuffix("as") {
            let base = String(norm.dropLast(2))
            candidates.append((base + "a", true))
            candidates.append((base + "o", true))
        }
        if norm.hasSuffix("os") {
            candidates.append((String(norm.dropLast(2)) + "o", true))
        }
        if norm.hasSuffix("es") && norm.count > 4 {
            candidates.append((String(norm.dropLast(2)), true))
        }
        if norm.hasSuffix("s") {
            candidates.append((String(norm.dropLast()), true))
        }
        if norm.hasSuffix("a") {
            candidates.append((String(norm.dropLast()) + "o", false))
        }
        return candidates
    }

    private static func looksPluralSpanish(_ tokenNorm: String, singularNorm: String) -> Bool {
        guard tokenNorm != singularNorm else { return false }
        return tokenNorm.hasSuffix("s")
    }

    private static func pluralizeEnglishNoun(_ noun: String) -> String {
        let lower = noun.lowercased()
        let invariable: Set<String> = ["information", "advice", "luggage", "furniture", "water", "feedback", "data", "news", "seafood"]
        if invariable.contains(lower) || lower.hasSuffix("s") {
            return noun
        }
        let irregulars: [String: String] = [
            "person": "people",
            "child": "children",
            "man": "men",
            "woman": "women",
            "foot": "feet",
            "tooth": "teeth"
        ]
        if let irreg = irregulars[lower] {
            return irreg
        }
        if lower.hasSuffix("y") && lower.count > 2 {
            let beforeY = lower[lower.index(lower.endIndex, offsetBy: -2)]
            if !"aeiou".contains(beforeY) {
                return String(noun.dropLast()) + "ies"
            }
        }
        if lower.hasSuffix("ch") || lower.hasSuffix("sh") || lower.hasSuffix("x") || lower.hasSuffix("z") {
            return noun + "es"
        }
        return noun + "s"
    }

    private static func selectMostSalientEntry(from entries: [LexiconEntry]) -> LexiconEntry? {
        guard !entries.isEmpty else { return nil }

        func priorityScore(for entry: LexiconEntry) -> Int {
            switch entry.partOfSpeech.lowercased() {
            case "idiom": return 60
            case "phrase": return entry.spanish.contains(" ") ? 55 : 35
            case "noun": return 50
            case "verb": return 45
            case "adjective", "adj": return 40
            case "adverb", "adv": return 30
            default: return 10
            }
        }

        return entries.max { lhs, rhs in
            let lScore = priorityScore(for: lhs)
            let rScore = priorityScore(for: rhs)
            if lScore != rScore {
                return lScore < rScore
            }
            return lhs.spanish.count < rhs.spanish.count
        }
    }
}
