import Foundation
import Combine
import LiveBridgeCore

public enum KeyboardLayer: String, Equatable, Sendable {
    case letters
    case numbers
    case symbols
}

public enum ShiftState: String, Equatable, Sendable {
    case lower
    case shifted
    case capsLocked

    public var isUppercase: Bool {
        self == .shifted || self == .capsLocked
    }
}

/// Central `@MainActor` coordinator for `LiveBridgeKeyboard`.
/// Enforces `< 35 MB` memory discipline, 350 ms cooperative keystroke debouncing,
/// hybrid offline translation, contextual English suggestions, and strict `isSecureTextEntry` blackout.
@MainActor
public final class KeyboardViewModel: ObservableObject {
    // MARK: - Core Engine Dependencies

    public let settings: SettingsStore
    public let translationEngine: TranslationEngine
    public let contextEngine: OfflineNLPContextEngine
    public let lexicon: LexiconRepository
    public let speechEngine: SpeechEngine
    public let debouncer: DebounceController
    public let translationBridge: TranslationSessionBridge

    // MARK: - Keyboard Layout & Layer State

    @Published public var layer: KeyboardLayer = .letters
    @Published public var shiftState: ShiftState = .shifted
    @Published public var showAccentStrip: Bool = false
    @Published public var activeAccentPopupKey: String? = nil
    /// False when iOS already draws its own globe key below the keyboard.
    @Published public var needsGlobeKey: Bool = true

    // MARK: - Live Context, Privacy & Translation State

    @Published public private(set) var isSecureFieldLocked: Bool = false
    @Published public private(set) var hasFullAccess: Bool = true
    @Published public private(set) var activeSpanishSegment: String = ""
    @Published public private(set) var translationResult: TranslationResult? = nil
    @Published public private(set) var isTranslating: Bool = false
    @Published public private(set) var suggestions: [ContextualSuggestion] = []
    @Published public var inspectedEntry: LexiconEntry? = nil
    @Published public private(set) var inlineStatusHint: String? = nil

    // MARK: - Document Proxy Callbacks

    public var onInsertText: (String) -> Void = { _ in }
    public var onDeleteBackward: (Int) -> Void = { _ in }
    public var onAdvanceInputMode: () -> Void = {}

    // MARK: - Internal Bookkeeping (Strictly Purged on Secure Fields)

    private var rawBeforeInputTail: String = ""
    private var replaceableBackwardCount: Int = 0
    private var lastInsertedEnglishSnapshot: String? = nil
    private var lastSpaceTapUptime: TimeInterval = 0
    private var lastShiftTapUptime: TimeInterval = 0
    private var hintDismissTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    public static let quickSpanishAccents: [String] = [
        "á", "é", "í", "ó", "ú", "ü", "¿", "¡"
    ]

    public static let keyAccentVariants: [String: [String]] = [
        "a": ["á", "à", "ä", "â"],
        "e": ["é", "è", "ë", "ê"],
        "i": ["í", "ì", "ï", "î"],
        "o": ["ó", "ò", "ö", "ô"],
        "u": ["ú", "ü", "ù", "û"],
        "n": ["ñ"],
        "?": ["¿", "?"],
        "!": ["¡", "!"]
    ]

    public init(
        settings: SettingsStore = .shared,
        translationEngine: TranslationEngine = .shared,
        contextEngine: OfflineNLPContextEngine = .shared,
        lexicon: LexiconRepository = .shared,
        speechEngine: SpeechEngine? = nil,
        debouncer: DebounceController? = nil,
        translationBridge: TranslationSessionBridge? = nil
    ) {
        self.settings = settings
        self.translationEngine = translationEngine
        self.contextEngine = contextEngine
        self.lexicon = lexicon
        let speechEngine = speechEngine ?? .shared
        self.speechEngine = speechEngine
        self.debouncer = debouncer ?? DebounceController(defaultDelayNanoseconds: 350_000_000)
        self.translationBridge = translationBridge ?? TranslationSessionBridge()

        self.suggestions = contextEngine.suggestContextualWords(
            spanishContext: "",
            englishTranslation: "",
            limit: 5
        )

        settings.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        speechEngine.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    // MARK: - Privacy Enforcement & Live Context Sync

    /// Synchronizes keyboard state with the active `UITextDocumentProxy`.
    /// When `isSecure == true`, immediately locks translation/suggestions/audio, purges transient caches,
    /// and NEVER reads, stores, or translates `beforeInput` or `afterInput`.
    public func syncDocumentContext(
        beforeInput: String?,
        afterInput: String?,
        isSecure: Bool,
        hasFullAccess: Bool
    ) {
        self.hasFullAccess = hasFullAccess

        if isSecure {
            enforceSecureFieldLockdown()
            return
        }

        if isSecureFieldLocked {
            isSecureFieldLocked = false
        }

        let safeBefore = beforeInput ?? ""
        rawBeforeInputTail = String(safeBefore.suffix(12))

        if shiftState != .capsLocked {
            if safeBefore.isEmpty || Self.shouldAutoCapitalize(after: rawBeforeInputTail) {
                shiftState = .shifted
            }
        }

        // Ignore English already inserted by the keyboard; only text typed after it is pending Spanish.
        // The snapshot is kept when missing because the proxy context can lag behind an insertion.
        let pendingAfterCommit = lastInsertedEnglishSnapshot.flatMap {
            CommittedTextTracker.pendingText(in: safeBefore, after: $0)
        }
        let extracted = Self.extractActiveSegment(from: pendingAfterCommit ?? safeBefore, maxLength: 140)
        let segment = extracted.segment
        self.replaceableBackwardCount = extracted.replaceableCharacterCount

        guard !segment.isEmpty else {
            debouncer.cancel()
            activeSpanishSegment = ""
            isTranslating = false
            // Right after a commit, keep the result so it can still be heard and inspected.
            let committedEnglish = pendingAfterCommit != nil ? (lastInsertedEnglishSnapshot ?? "") : ""
            if committedEnglish.isEmpty {
                translationResult = nil
            }
            suggestions = contextEngine.suggestContextualWords(
                spanishContext: "",
                englishTranslation: committedEnglish,
                limit: 5
            )
            return
        }

        if segment == activeSpanishSegment && translationResult != nil {
            return
        }

        activeSpanishSegment = segment
        isTranslating = true

        let capturedSegment = segment
        let allowNeural = hasFullAccess

        debouncer.schedule { [weak self] in
            guard let self, !self.isSecureFieldLocked else { return }
            guard self.activeSpanishSegment == capturedSegment else { return }

            let result = await self.translationEngine.translate(
                capturedSegment,
                bridge: self.translationBridge,
                allowAppleNeural: allowNeural
            )

            guard !Task.isCancelled,
                  !self.isSecureFieldLocked,
                  self.activeSpanishSegment == capturedSegment else {
                return
            }

            self.translationResult = result
            self.suggestions = self.contextEngine.suggestContextualWords(
                spanishContext: capturedSegment,
                englishTranslation: result.translatedText,
                limit: 5
            )
            self.isTranslating = false
        }
    }

    private func enforceSecureFieldLockdown() {
        isSecureFieldLocked = true
        debouncer.cancel()
        hintDismissTask?.cancel()
        hintDismissTask = nil
        inlineStatusHint = nil
        speechEngine.stop()

        rawBeforeInputTail = ""
        replaceableBackwardCount = 0
        lastInsertedEnglishSnapshot = nil
        activeSpanishSegment = ""
        translationResult = nil
        isTranslating = false
        suggestions = []
        inspectedEntry = nil
        showAccentStrip = false
        activeAccentPopupKey = nil

        translationEngine.purgeMemory()
        contextEngine.purgeMemory()
    }

    // MARK: - 1-Tap Translation & Contextual Suggestion Insertion

    public func applyTranslationToDocument() {
        // Without pending Spanish the visible result is already in the document.
        guard !isSecureFieldLocked, !activeSpanishSegment.isEmpty else { return }

        let resolvedResult: TranslationResult?
        if let current = translationResult,
           current.sourceText == activeSpanishSegment,
           !current.translatedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            resolvedResult = current
        } else {
            resolvedResult = translationEngine.translateWithOfflineComposer(activeSpanishSegment)
            translationResult = resolvedResult
        }

        guard let result = resolvedResult else { return }
        let translated = result.translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !translated.isEmpty else { return }

        debouncer.cancel()
        isTranslating = false
        inspectedEntry = nil

        let deleteCount = replaceableBackwardCount > 0
            ? replaceableBackwardCount
            : activeSpanishSegment.count

        if settings.autoReplaceSpanishText && deleteCount > 0 {
            let trailingSpace = deleteCount > activeSpanishSegment.count ? " " : ""
            onDeleteBackward(deleteCount)
            lastInsertedEnglishSnapshot = translated
            onInsertText(translated + trailingSpace)
        } else {
            let prefix = needsLeadingSpaceBeforeInsertion() ? " " : ""
            lastInsertedEnglishSnapshot = translated
            onInsertText(prefix + translated)
        }
        // Deleting the Spanish text syncs an empty context, which clears the result; keep it for audio and `?`.
        translationResult = result
        updateShift(afterInserting: translated)
    }

    /// The field may have been empty (and shift on) before the insertion.
    private func updateShift(afterInserting text: String) {
        guard shiftState != .capsLocked else { return }
        shiftState = Self.shouldAutoCapitalize(after: text) ? .shifted : .lower
    }

    public func insertContextualSuggestion(_ suggestion: ContextualSuggestion) {
        guard !isSecureFieldLocked else { return }
        let cleanTerm = suggestion.englishTerm.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTerm.isEmpty else { return }

        let prefix = needsLeadingSpaceBeforeInsertion() ? " " : ""
        inspectedEntry = nil
        onInsertText(prefix + cleanTerm)
        updateShift(afterInserting: cleanTerm)
    }

    public func insertInspectedEntry(_ entry: LexiconEntry) {
        guard !isSecureFieldLocked else { return }
        let cleanTerm = entry.english.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTerm.isEmpty else { return }

        let prefix = needsLeadingSpaceBeforeInsertion() ? " " : ""
        inspectedEntry = nil
        onInsertText(prefix + cleanTerm)
        updateShift(afterInserting: cleanTerm)
    }

    // MARK: - Word Inspector (`?`)

    public func inspectWord(_ wordOrPhrase: String) {
        guard !isSecureFieldLocked else { return }
        let cleaned = wordOrPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            inspectCurrentTranslation()
            return
        }

        if let hit = lexicon.inspectWordOrPhrase(cleaned) {
            inspectedEntry = hit
            return
        }

        inspectedEntry = makeFallbackEntry(
            englishTerm: cleaned,
            spanishSource: activeSpanishSegment.isEmpty ? cleaned : activeSpanishSegment
        )
    }

    public func inspectSuggestion(_ suggestion: ContextualSuggestion) {
        guard !isSecureFieldLocked else { return }
        if let current = inspectedEntry,
           current.english.caseInsensitiveCompare(suggestion.englishTerm) == .orderedSame {
            inspectedEntry = nil
            return
        }

        if let entry = suggestion.entry ?? lexicon.inspectWordOrPhrase(suggestion.englishTerm) {
            inspectedEntry = entry
        } else {
            inspectedEntry = LexiconEntry(
                id: -1,
                spanish: suggestion.spanishMeaning,
                english: suggestion.englishTerm,
                partOfSpeech: suggestion.partOfSpeech,
                domain: contextEngine.inferDomain(
                    spanishContext: activeSpanishSegment,
                    englishTranslation: suggestion.englishTerm
                ),
                frequencyRank: 500,
                cefrLevel: "B1",
                spanishDefinition: "Sugerencia contextual en inglés para enriquecer tu frase actual.",
                examples: [
                    BilingualExample(
                        english: "Try using \"\(suggestion.englishTerm)\" in your message.",
                        spanish: "Prueba usar «\(suggestion.spanishMeaning)» en tu mensaje."
                    )
                ],
                relatedCollocations: []
            )
        }
    }

    public func inspectCurrentTranslation() {
        guard !isSecureFieldLocked else { return }

        if inspectedEntry != nil {
            inspectedEntry = nil
            return
        }

        if let primary = translationResult?.primaryEntry {
            inspectedEntry = primary
            return
        }

        if let translated = translationResult?.translatedText,
           !translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let hit = lexicon.inspectWordOrPhrase(translated) {
                inspectedEntry = hit
                return
            }
            if !activeSpanishSegment.isEmpty, let esHit = lexicon.inspectWordOrPhrase(activeSpanishSegment) {
                inspectedEntry = esHit
                return
            }
            inspectedEntry = makeFallbackEntry(
                englishTerm: translated,
                spanishSource: activeSpanishSegment.isEmpty ? translated : activeSpanishSegment
            )
            return
        }

        if !activeSpanishSegment.isEmpty {
            if let esHit = lexicon.inspectWordOrPhrase(activeSpanishSegment) {
                inspectedEntry = esHit
                return
            }
            let instant = translationEngine.translateWithOfflineComposer(activeSpanishSegment)
            if let primary = instant.primaryEntry {
                inspectedEntry = primary
                return
            }
            inspectedEntry = makeFallbackEntry(
                englishTerm: instant.translatedText.isEmpty ? activeSpanishSegment : instant.translatedText,
                spanishSource: activeSpanishSegment
            )
            return
        }

        if let firstSuggestion = suggestions.first {
            inspectSuggestion(firstSuggestion)
        }
    }

    public func closeInspector() {
        inspectedEntry = nil
    }

    private func makeFallbackEntry(englishTerm: String, spanishSource: String) -> LexiconEntry {
        let inferredDomain = contextEngine.inferDomain(
            spanishContext: spanishSource,
            englishTranslation: englishTerm
        )
        return LexiconEntry(
            id: -1,
            spanish: spanishSource,
            english: englishTerm,
            partOfSpeech: englishTerm.contains(" ") ? "phrase" : "word",
            domain: inferredDomain,
            frequencyRank: 1000,
            cefrLevel: "B1",
            spanishDefinition: "Traducción generada 100% offline en tu iPhone (toca el parlante para escuchar la pronunciación).",
            examples: [
                BilingualExample(
                    english: englishTerm,
                    spanish: spanishSource
                )
            ],
            relatedCollocations: []
        )
    }

    // MARK: - Pronunciation Playback (Normal & Slow 0.6x)

    public func speakCurrentOrInspected(mode: SpeechSpeedMode) {
        guard !isSecureFieldLocked else { return }

        let targetText: String
        if let entry = inspectedEntry {
            targetText = entry.english
        } else if let translated = translationResult?.translatedText,
                  !translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            targetText = translated
        } else if !activeSpanishSegment.isEmpty {
            let instant = translationEngine.translateWithOfflineComposer(activeSpanishSegment)
            targetText = instant.translatedText
        } else if let firstSuggestion = suggestions.first {
            targetText = firstSuggestion.englishTerm
        } else {
            return
        }

        speakText(targetText, mode: mode)
    }

    public func speakText(_ text: String, mode: SpeechSpeedMode) {
        guard !isSecureFieldLocked else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if !hasFullAccess {
            presentInlineHint("Activa «Permitir acceso completo» en Ajustes para habilitar el audio.")
        }

        speechEngine.speak(trimmed, mode: mode, settings: settings)
    }

    /// The < 35 MB budget applies to this process, and only the keyboard itself can read it on the iPhone.
    public func showMemoryFootprint() {
        let budget = MemoryFootprintMonitor.keyboardExtensionBudgetMB
        presentInlineHint(String(
            format: "Memoria del teclado: %.1f MB (meta: menos de %.0f)",
            MemoryFootprintMonitor.currentFootprintMB(),
            budget
        ), seconds: 10)
    }

    private func presentInlineHint(_ message: String, seconds: Double = 3.2) {
        hintDismissTask?.cancel()
        inlineStatusHint = message
        hintDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.inlineStatusHint = nil
        }
    }

    // MARK: - Keystroke & Layer Actions

    public func handleKeyPress(_ key: String) {
        activeAccentPopupKey = nil
        lastSpaceTapUptime = 0

        let output: String
        if layer == .letters && shiftState.isUppercase {
            output = key.uppercased(with: Locale(identifier: "es_ES"))
        } else {
            output = key
        }

        onInsertText(output)

        if layer == .letters && shiftState == .shifted {
            shiftState = .lower
        }
    }

    public func handleAccentVariantSelection(_ variant: String) {
        handleKeyPress(variant)
    }

    public func presentAccentPopupIfSupported(for key: String) {
        let lower = key.lowercased()
        if Self.keyAccentVariants[lower] != nil {
            activeAccentPopupKey = lower
        }
    }

    public func accentVariantsForActivePopup() -> [String] {
        guard let key = activeAccentPopupKey,
              let baseVariants = Self.keyAccentVariants[key] else {
            return []
        }
        if layer == .letters && shiftState.isUppercase {
            return baseVariants.map { $0.uppercased(with: Locale(identifier: "es_ES")) }
        }
        return baseVariants
    }

    public func handleShiftTap() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = now - lastShiftTapUptime

        if delta < 0.35 && shiftState != .capsLocked {
            shiftState = .capsLocked
            lastShiftTapUptime = 0
            return
        }

        lastShiftTapUptime = now
        switch shiftState {
        case .lower:
            shiftState = .shifted
        case .shifted:
            shiftState = .lower
        case .capsLocked:
            shiftState = .lower
        }
    }

    public func handleSpaceTap() {
        activeAccentPopupKey = nil
        let now = ProcessInfo.processInfo.systemUptime
        let delta = now - lastSpaceTapUptime

        if delta < 0.34, canApplyDoubleSpacePeriod(in: rawBeforeInputTail) {
            lastSpaceTapUptime = 0
            onDeleteBackward(1)
            onInsertText(". ")
            if shiftState == .lower {
                shiftState = .shifted
            }
            return
        }

        lastSpaceTapUptime = now
        onInsertText(" ")
    }

    public func handleReturnTap() {
        activeAccentPopupKey = nil
        lastSpaceTapUptime = 0
        onInsertText("\n")
        if shiftState == .lower {
            shiftState = .shifted
        }
    }

    /// Handles single-tap delete (`tickIndex == 0`) and continuous press-and-hold delete
    /// (repeating every 90 ms with word-level acceleration after 12 ticks).
    public func handleBackspaceTick(tickIndex: Int = 0) {
        activeAccentPopupKey = nil
        lastSpaceTapUptime = 0

        if tickIndex < 12 {
            onDeleteBackward(1)
            return
        }

        // Word-acceleration after 12 ticks (never reads document text when secure lock is active)
        if isSecureFieldLocked || rawBeforeInputTail.isEmpty {
            onDeleteBackward(2)
            return
        }

        let deleteCount = Self.wordAcceleratedDeleteCount(forTail: rawBeforeInputTail)
        onDeleteBackward(deleteCount)
    }

    public func toggleNumericLayer() {
        activeAccentPopupKey = nil
        switch layer {
        case .letters:
            layer = .numbers
        case .numbers, .symbols:
            layer = .letters
        }
    }

    public func toggleSymbolsSubLayer() {
        activeAccentPopupKey = nil
        layer = (layer == .symbols) ? .numbers : .symbols
    }

    public func toggleAccentStrip() {
        activeAccentPopupKey = nil
        showAccentStrip.toggle()
    }

    public func toggleSmartBarPosition() {
        settings.smartBarPosition = (settings.smartBarPosition == .top) ? .bottom : .top
    }

    // MARK: - Memory Warning & Lifecycle Teardown (< 35 MB Ceiling)

    public func handleMemoryWarning() {
        debouncer.cancel()
        speechEngine.stop()
        translationEngine.purgeMemory()
        contextEngine.purgeMemory()
        inspectedEntry = nil
        activeAccentPopupKey = nil
    }

    public func tearDown() {
        handleMemoryWarning()
        hintDismissTask?.cancel()
        hintDismissTask = nil
        inlineStatusHint = nil
        lastInsertedEnglishSnapshot = nil
        translationBridge.detachSession()
    }

    // MARK: - Text Segmentation & Spacing Helpers

    private func needsLeadingSpaceBeforeInsertion() -> Bool {
        guard let lastChar = rawBeforeInputTail.last else { return false }
        if lastChar.isWhitespace || lastChar.isNewline {
            return false
        }
        let noSpaceAfter: Set<Character> = ["(", "[", "{", "\"", "'", "¿", "¡", "/"]
        return !noSpaceAfter.contains(lastChar)
    }

    private func canApplyDoubleSpacePeriod(in tail: String) -> Bool {
        guard tail.count >= 2, tail.last == " " else { return false }
        let beforeSpace = tail[tail.index(tail.endIndex, offsetBy: -2)]
        return beforeSpace.isLetter || beforeSpace.isNumber
    }

    private static func shouldAutoCapitalize(after tail: String) -> Bool {
        if tail.hasSuffix("\n") || tail.hasSuffix("\r") {
            return true
        }
        let trimmedSpaces = tail.replacingOccurrences(
            of: "\\s+$",
            with: "",
            options: .regularExpression
        )
        guard trimmedSpaces.count < tail.count, let lastNonSpace = trimmedSpaces.last else {
            return false
        }
        return lastNonSpace == "." || lastNonSpace == "?" || lastNonSpace == "!"
    }

    private static func wordAcceleratedDeleteCount(forTail tail: String) -> Int {
        guard !tail.isEmpty else { return 2 }
        var count = 0
        var idx = tail.endIndex
        var consumedNonSpace = false

        while idx > tail.startIndex && count < 8 {
            let prev = tail.index(before: idx)
            let ch = tail[prev]
            if ch.isWhitespace {
                if consumedNonSpace {
                    break
                }
            } else {
                consumedNonSpace = true
            }
            count += 1
            idx = prev
        }
        return max(2, count)
    }

    /// Extracts the active Spanish clause/sentence up to `maxLength` characters (140 chars)
    /// along with the exact backward deletion character count so `applyTranslationToDocument()`
    /// cleanly replaces the Spanish phrase without corrupting preceding sentences.
    public static func extractActiveSegment(
        from beforeInput: String,
        maxLength: Int = 140
    ) -> (segment: String, replaceableCharacterCount: Int) {
        guard !beforeInput.isEmpty else { return ("", 0) }

        // 1. Isolate current paragraph after last newline
        let currentLine: Substring
        if let lastNewline = beforeInput.lastIndex(where: { $0 == "\n" || $0 == "\r" }) {
            currentLine = beforeInput[beforeInput.index(after: lastNewline)...]
        } else {
            currentLine = beforeInput[...]
        }

        guard !currentLine.isEmpty else { return ("", 0) }

        // 2. Count trailing horizontal whitespace
        var trailingSpaces = 0
        var trimEnd = currentLine.endIndex
        while trimEnd > currentLine.startIndex {
            let prev = currentLine.index(before: trimEnd)
            if currentLine[prev].isWhitespace {
                trailingSpaces += 1
                trimEnd = prev
            } else {
                break
            }
        }

        let trimmedRight = currentLine[..<trimEnd]
        guard !trimmedRight.isEmpty else { return ("", 0) }

        // 3. Locate the last completed sentence boundary BEFORE the end of `trimmedRight`
        // (keeps terminal `?`, `!`, `.` attached when it belongs to the sentence just finished)
        var sentenceStart = trimmedRight.startIndex
        if trimmedRight.count > 1 {
            var cursor = trimmedRight.index(before: trimmedRight.endIndex)
            while cursor > trimmedRight.startIndex {
                let prev = trimmedRight.index(before: cursor)
                let ch = trimmedRight[prev]
                if ch == "." || ch == "?" || ch == "!" {
                    let isDecimalDot: Bool
                    if ch == "." && prev > trimmedRight.startIndex {
                        let beforeDot = trimmedRight[trimmedRight.index(before: prev)]
                        let afterDot = trimmedRight[cursor]
                        isDecimalDot = beforeDot.isNumber && afterDot.isNumber
                    } else {
                        isDecimalDot = false
                    }

                    if !isDecimalDot {
                        let nextChar = trimmedRight[cursor]
                        if nextChar.isWhitespace || nextChar == "¿" || nextChar == "¡" || nextChar.isUppercase {
                            sentenceStart = cursor
                            break
                        }
                    }
                }
                cursor = prev
            }
        }

        // Trim leading whitespace of the active sentence
        while sentenceStart < trimmedRight.endIndex && trimmedRight[sentenceStart].isWhitespace {
            sentenceStart = trimmedRight.index(after: sentenceStart)
        }

        var activeSlice = trimmedRight[sentenceStart...]
        guard !activeSlice.isEmpty else { return ("", 0) }

        // 4. Cap at `maxLength` (140 characters) aligned to a word boundary when possible
        if activeSlice.count > maxLength {
            activeSlice = activeSlice.suffix(maxLength)
            if let firstSpaceOffset = activeSlice.prefix(24).firstIndex(where: { $0.isWhitespace }) {
                var afterSpace = activeSlice.index(after: firstSpaceOffset)
                while afterSpace < activeSlice.endIndex && activeSlice[afterSpace].isWhitespace {
                    afterSpace = activeSlice.index(after: afterSpace)
                }
                if afterSpace < activeSlice.endIndex {
                    activeSlice = activeSlice[afterSpace...]
                }
            }
        }

        let finalSegment = String(activeSlice)
        let replaceableCount = finalSegment.count + trailingSpaces
        return (finalSegment, replaceableCount)
    }
}
