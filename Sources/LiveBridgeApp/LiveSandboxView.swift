import SwiftUI
import LiveBridgeCore

/// Interactive live preview & XCUITest verification sandbox calibrated for iPhone 14 (`390×844 pt`).
/// Exercises 350 ms debouncing, hybrid translation, 3-5 contextual English chips, inline `?` Word Inspector,
/// Normal / `0.6x` TTS playback, Smart Bar Top/Bottom positioning, and `isSecureTextEntry` memory purge.
public struct LiveSandboxView: View {
    private enum FocusedField: Hashable {
        case previewSpanish
        case systemKeyboardTest
        case securePassword
    }

    @ObservedObject var settings: SettingsStore
    @ObservedObject var speechEngine: SpeechEngine
    @ObservedObject var bridge: TranslationSessionBridge

    @FocusState private var focusedField: FocusedField?

    @State private var spanishInput: String = ""
    @State private var composedEnglishOutput: String = ""
    @State private var systemKeyboardText: String = ""
    @State private var securePasswordText: String = ""
    @State private var simulateSecureFocus: Bool = false
    @State private var showsPasswordField: Bool = false

    @State private var debouncer = DebounceController(defaultDelayNanoseconds: 350_000_000)
    @State private var translationResult: TranslationResult? = nil
    @State private var isTranslating: Bool = false
    @State private var suggestions: [ContextualSuggestion] = []
    @State private var inspectedEntry: LexiconEntry? = nil
    @State private var lastPurgeStatusNote: String? = nil

    private static let samplePrompts: [String] = [
        "Necesito una reunión urgente",
        "Por si acaso",
        "¿Dónde está el aeropuerto?"
    ]

    public init(
        settings: SettingsStore,
        speechEngine: SpeechEngine,
        bridge: TranslationSessionBridge
    ) {
        self.settings = settings
        self.speechEngine = speechEngine
        self.bridge = bridge
    }

    private static let systemKeyboardFieldID = "system_keyboard_field"

    private var isSecureLockActive: Bool {
        simulateSecureFocus || focusedField == .securePassword
    }

    public var body: some View {
        NavigationStack {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        interactivePreviewCard
                        systemKeyboardAndSecureSectionCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                // Switching to LiveBridge makes the keyboard taller and would cover the field.
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidChangeFrameNotification)) { _ in
                    guard focusedField == .systemKeyboardTest else { return }
                    withAnimation { scroller.scrollTo(Self.systemKeyboardFieldID, anchor: .top) }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Probar en Vivo")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if suggestions.isEmpty && !isSecureLockActive {
                    suggestions = OfflineNLPContextEngine.shared.suggestContextualWords(
                        spanishContext: "",
                        englishTranslation: "",
                        limit: 5
                    )
                }
            }
            .onChange(of: spanishInput) { _, newValue in
                scheduleLiveTranslation(for: newValue)
            }
            .onChange(of: simulateSecureFocus) { _, _ in
                handleSecureLockTransition()
            }
            .onChange(of: focusedField) { _, _ in
                handleSecureLockTransition()
            }
        }
    }

    // MARK: - Section 1: Interactive LiveBridge Preview Simulator

    private var interactivePreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Simulador Interactivo LiveBridge", systemImage: "bolt.horizontal.circle.fill")
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.blue)

                Spacer()

                Text(settings.smartBarPosition == .top ? "Barra: Arriba" : "Barra: Abajo")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.indigo.opacity(0.14), in: Capsule())
                    .accessibilityIdentifier("sandbox_bar_position_badge")
            }

            // Quick sample Spanish prompts
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Self.samplePrompts, id: \.self) { sample in
                        Button {
                            spanishInput = sample
                        } label: {
                            Text(sample)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Dynamic Smart Bar Ordering: Top vs Bottom relative to Spanish input stage
            VStack(spacing: 10) {
                if settings.smartBarPosition == .top {
                    sandboxSmartBarContainer
                    if !isSecureLockActive, let entry = inspectedEntry {
                        sandboxInspectorCard(entry: entry)
                    }
                    spanishInputStage
                } else {
                    spanishInputStage
                    if !isSecureLockActive, let entry = inspectedEntry {
                        sandboxInspectorCard(entry: entry)
                    }
                    sandboxSmartBarContainer
                }
            }

            if !composedEnglishOutput.isEmpty && !isSecureLockActive {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.system(size: 13))
                    Text("Insertado: \(composedEnglishOutput)")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Spacer()
                    Button("Limpiar") {
                        composedEnglishOutput = ""
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                }
                .padding(9)
                .background(Color.green.opacity(0.11), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityIdentifier("sandbox_inserted_output_banner")
            }
        }
        .padding(15)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var spanishInputStage: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Entrada en español (Debounce 350 ms)")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !spanishInput.isEmpty {
                    Button {
                        spanishInput = ""
                        composedEnglishOutput = ""
                        inspectedEntry = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Borrar texto en español")
                }
            }

            TextField("Escribe aquí en español...", text: $spanishInput)
                .textFieldStyle(.roundedBorder)
                .focused($focusedField, equals: .previewSpanish)
                .submitLabel(.done)
                .accessibilityIdentifier("sandbox_spanish_textfield")
        }
    }

    private var sandboxSmartBarContainer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if isSecureLockActive {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.green)
                        .font(.system(size: 15, weight: .bold))

                    Text("Campo seguro protegido — Traducción pausada")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("sandbox_translated_text")

                    Spacer()
                }
                .padding(.vertical, 6)
            } else {
                // Row 1: Translated Output + `?` Inspector + Normal Speaker + `0.6x` Slow Speaker + `⇅` Flip
                HStack(spacing: 6) {
                    Button {
                        applyCurrentTranslationInSandbox()
                    } label: {
                        HStack(spacing: 5) {
                            if isTranslating {
                                ProgressView()
                                    .controlSize(.mini)
                            } else {
                                Image(systemName: hasTranslation ? "arrow.turn.down.left" : "character.bubble")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(hasTranslation ? Color.blue : Color.secondary)
                            }

                            Text(displayedTranslatedText)
                                .font(.system(
                                    size: hasTranslation ? 14 : 12.5,
                                    weight: hasTranslation ? .semibold : .regular,
                                    design: .rounded
                                ))
                                .foregroundStyle(hasTranslation ? Color.primary : Color.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .accessibilityIdentifier("sandbox_translated_text")

                            Spacer(minLength: 2)

                            if let result = translationResult, hasTranslation {
                                Text(result.source == .appleNeural ? "Apple" : "FTS5")
                                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(.teal)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.teal.opacity(0.14), in: Capsule())
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("sandbox_apply_translation_button")

                    Button(action: toggleSandboxInspector) {
                        Image(systemName: "questionmark.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(inspectedEntry != nil ? .white : .blue)
                            .frame(width: 32, height: 32)
                            .background(
                                inspectedEntry != nil ? Color.blue : Color(.systemBackground),
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Inspector de palabra")
                    .accessibilityIdentifier("sandbox_inspector_button")

                    Button {
                        speakCurrentSandboxText(mode: .normal)
                    } label: {
                        let active = speechEngine.isSpeaking && speechEngine.activeMode == .normal
                        Image(systemName: active ? "waveform" : "speaker.wave.2.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(active ? Color.white : Color.primary)
                            .frame(width: 32, height: 32)
                            .background(
                                active ? Color.blue : Color(.systemBackground),
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Pronunciación normal")
                    .accessibilityIdentifier("sandbox_speak_normal_button")

                    Button {
                        speakCurrentSandboxText(mode: .slow)
                    } label: {
                        let active = speechEngine.isSpeaking && speechEngine.activeMode == .slow
                        Text("0.6x")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(active ? .white : .orange)
                            .padding(.horizontal, 7)
                            .frame(height: 32)
                            .background(
                                active ? Color.orange : Color.orange.opacity(0.16),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Pronunciación lenta 0.6x")
                    .accessibilityIdentifier("sandbox_speak_slow_button")

                    Button {
                        settings.smartBarPosition = (settings.smartBarPosition == .top) ? .bottom : .top
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(.secondary)
                            .frame(width: 30, height: 30)
                            .background(Color(.systemBackground), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Alternar posición de barra")
                    .accessibilityIdentifier("sandbox_flip_position_button")
                }

                // Row 2: 3-5 Tappable Contextual English Word Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(suggestions.prefix(5).enumerated()), id: \.element.id) { idx, suggestion in
                            HStack(spacing: 4) {
                                Button {
                                    appendSuggestionToOutput(suggestion.englishTerm)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(suggestion.englishTerm)
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.primary)
                                        Text(suggestion.spanishMeaning)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.leading, 9)
                                    .padding(.trailing, 3)
                                    .padding(.vertical, 5)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("sandbox_suggestion_chip_\(idx)")

                                Button {
                                    inspectSuggestionInSandbox(suggestion)
                                } label: {
                                    Image(systemName: "questionmark.circle")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(.blue)
                                        .padding(.trailing, 7)
                                        .padding(.vertical, 5)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("sandbox_suggestion_inspect_\(idx)")
                            }
                            .background(Color(.systemBackground), in: Capsule())
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sandbox_smartbar_container")
    }

    private func sandboxInspectorCard(entry: LexiconEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(entry.english)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Text(entry.localizedPOS)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.14), in: Capsule())
                Text(entry.cefrLevel)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(.teal)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.teal.opacity(0.14), in: Capsule())

                Spacer()

                Button {
                    speechEngine.speak(entry.english, mode: .normal, settings: settings)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .padding(6)
                        .background(Color(.tertiarySystemGroupedBackground), in: Circle())
                }
                .buttonStyle(.plain)

                Button {
                    speechEngine.speak(entry.english, mode: .slow, settings: settings)
                } label: {
                    Text("0.6x")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.16), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    inspectedEntry = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sandbox_inspector_close_button")
            }

            Text("ES: \(entry.spanish) — \(entry.spanishDefinition)")
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)

            ForEach(Array(entry.examples.prefix(2))) { ex in
                Text("• \(ex.english) (\(ex.spanish))")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.primary)
            }
        }
        .padding(11)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.blue.opacity(0.25), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sandbox_inspector_card")
    }

    // MARK: - Section 2: System Keyboard & `isSecureTextEntry` Verification

    private var systemKeyboardAndSecureSectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Teclado del Sistema & Privacidad Segura", systemImage: "lock.laptopcomputer")
                .font(.system(size: 15.5, weight: .bold, design: .rounded))
                .foregroundStyle(.green)

            VStack(alignment: .leading, spacing: 5) {
                Text("Probar teclado instalado (pulsa 🌐 en el teclado iOS):")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)

                TextField("Toca aquí para usar LiveBridge ES→EN del sistema...", text: $systemKeyboardText)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .systemKeyboardTest)
                    .accessibilityIdentifier("sandbox_system_keyboard_textfield")
            }
            .id(Self.systemKeyboardFieldID)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("Verificación `isSecureTextEntry` (Contraseñas / PIN):")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)

                // iOS refuses third-party keyboards in text fields next to a password field,
                // so it stays hidden until requested or LiveBridge could not be tried above.
                Toggle("Mostrar campo de contraseña", isOn: $showsPasswordField)
                    .font(.system(size: 13, weight: .medium))
                    .tint(.green)
                    .accessibilityIdentifier("sandbox_show_password_toggle")

                if showsPasswordField {
                    Text("Mientras esté visible, iOS usa su propio teclado también en el campo de arriba.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)

                    SecureField("Campo de contraseña (isSecureTextEntry)", text: $securePasswordText)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.password)
                        .focused($focusedField, equals: .securePassword)
                        .accessibilityIdentifier("sandbox_secure_textfield")
                }

                Toggle(
                    "Simular foco en campo seguro (purga inmediata)",
                    isOn: $simulateSecureFocus
                )
                .font(.system(size: 13, weight: .medium))
                .tint(.green)
                .accessibilityIdentifier("sandbox_simulate_secure_toggle")

                if let purgeNote = lastPurgeStatusNote {
                    HStack(spacing: 6) {
                        Image(systemName: "shield.lefthalf.filled.badge.checkmark")
                            .foregroundStyle(.green)
                            .font(.system(size: 12.5))
                        Text(purgeNote)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityIdentifier("sandbox_secure_purge_note")
                }
            }
        }
        .padding(15)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Live Engine Coordination

    private var hasTranslation: Bool {
        guard let text = translationResult?.translatedText else { return false }
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var displayedTranslatedText: String {
        if let text = translationResult?.translatedText,
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return text
        }
        if isTranslating && !spanishInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Traduciendo offline..."
        }
        return "Escribe en español para ver la traducción al inglés..."
    }

    private func scheduleLiveTranslation(for rawInput: String) {
        guard !isSecureLockActive else {
            enforceSandboxSecurePurge()
            return
        }

        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            debouncer.cancel()
            isTranslating = false
            translationResult = nil
            suggestions = OfflineNLPContextEngine.shared.suggestContextualWords(
                spanishContext: "",
                englishTranslation: "",
                limit: 5
            )
            return
        }

        // The field now holds the English we just applied: nothing left to translate.
        if trimmed == composedEnglishOutput {
            debouncer.cancel()
            isTranslating = false
            return
        }

        isTranslating = true
        let captured = trimmed

        debouncer.schedule {
            guard !isSecureLockActive else { return }
            let result = await TranslationEngine.shared.translate(
                captured,
                bridge: bridge,
                allowAppleNeural: true
            )
            guard !Task.isCancelled, !isSecureLockActive else { return }
            guard spanishInput.trimmingCharacters(in: .whitespacesAndNewlines) == captured else { return }

            translationResult = result
            suggestions = OfflineNLPContextEngine.shared.suggestContextualWords(
                spanishContext: captured,
                englishTranslation: result.translatedText,
                limit: 5
            )
            isTranslating = false
        }
    }

    private func handleSecureLockTransition() {
        if isSecureLockActive {
            enforceSandboxSecurePurge()
        } else {
            lastPurgeStatusNote = nil
            scheduleLiveTranslation(for: spanishInput)
        }
    }

    private func enforceSandboxSecurePurge() {
        debouncer.cancel()
        speechEngine.stop()
        translationResult = nil
        isTranslating = false
        suggestions = []
        inspectedEntry = nil
        TranslationEngine.shared.purgeMemory()
        OfflineNLPContextEngine.shared.purgeMemory()
        lastPurgeStatusNote = "Traducción pausada • LRUCache (\(TranslationEngine.shared.cachedCount) entradas) y audio purgados."
    }

    private func applyCurrentTranslationInSandbox() {
        guard !isSecureLockActive else { return }
        let trimmed = spanishInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != composedEnglishOutput else { return }

        if let current = translationResult,
           current.sourceText == trimmed,
           !current.translatedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            composedEnglishOutput = current.translatedText
            if settings.autoReplaceSpanishText {
                spanishInput = current.translatedText
            }
        } else if !trimmed.isEmpty {
            let instant = TranslationEngine.shared.translateWithOfflineComposer(trimmed)
            translationResult = instant
            composedEnglishOutput = instant.translatedText
            if settings.autoReplaceSpanishText {
                spanishInput = instant.translatedText
            }
        }
    }

    private func appendSuggestionToOutput(_ englishTerm: String) {
        guard !isSecureLockActive else { return }
        if composedEnglishOutput.isEmpty {
            composedEnglishOutput = englishTerm
        } else {
            composedEnglishOutput += " \(englishTerm)"
        }
    }

    private func toggleSandboxInspector() {
        guard !isSecureLockActive else { return }
        if inspectedEntry != nil {
            inspectedEntry = nil
            return
        }

        if let primary = translationResult?.primaryEntry {
            inspectedEntry = primary
            return
        }

        let candidateText = translationResult?.translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        if let candidateText, !candidateText.isEmpty {
            if let hit = LexiconRepository.shared.inspectWordOrPhrase(candidateText) {
                inspectedEntry = hit
                return
            }
            inspectedEntry = LexiconEntry(
                id: -1,
                spanish: spanishInput.isEmpty ? candidateText : spanishInput,
                english: candidateText,
                partOfSpeech: "phrase",
                domain: "general",
                frequencyRank: 1000,
                cefrLevel: "B1",
                spanishDefinition: "Traducción contextual generada 100% offline en tu iPhone.",
                examples: [
                    BilingualExample(
                        english: candidateText,
                        spanish: spanishInput.isEmpty ? candidateText : spanishInput
                    )
                ]
            )
            return
        }

        let trimmedES = spanishInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedES.isEmpty {
            let instant = TranslationEngine.shared.translateWithOfflineComposer(trimmedES)
            if let entry = instant.primaryEntry ?? LexiconRepository.shared.inspectWordOrPhrase(trimmedES) {
                inspectedEntry = entry
                return
            }
            inspectedEntry = LexiconEntry(
                id: -1,
                spanish: trimmedES,
                english: instant.translatedText,
                partOfSpeech: "phrase",
                domain: "general",
                frequencyRank: 1000,
                cefrLevel: "B1",
                spanishDefinition: "Traducción contextual generada 100% offline en tu iPhone.",
                examples: [
                    BilingualExample(english: instant.translatedText, spanish: trimmedES)
                ]
            )
            return
        }

        if let first = suggestions.first {
            inspectSuggestionInSandbox(first)
        }
    }

    private func inspectSuggestionInSandbox(_ suggestion: ContextualSuggestion) {
        guard !isSecureLockActive else { return }
        if let entry = suggestion.entry ?? LexiconRepository.shared.inspectWordOrPhrase(suggestion.englishTerm) {
            inspectedEntry = entry
        } else {
            inspectedEntry = LexiconEntry(
                id: -1,
                spanish: suggestion.spanishMeaning,
                english: suggestion.englishTerm,
                partOfSpeech: suggestion.partOfSpeech,
                domain: "general",
                frequencyRank: 500,
                cefrLevel: "B1",
                spanishDefinition: "Sugerencia contextual en inglés para completar tu idea.",
                examples: [
                    BilingualExample(
                        english: suggestion.englishTerm,
                        spanish: suggestion.spanishMeaning
                    )
                ]
            )
        }
    }

    private func speakCurrentSandboxText(mode: SpeechSpeedMode) {
        guard !isSecureLockActive else { return }
        let target: String
        if let entry = inspectedEntry {
            target = entry.english
        } else if let translated = translationResult?.translatedText,
                  !translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            target = translated
        } else if !spanishInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            target = TranslationEngine.shared.translateWithOfflineComposer(spanishInput).translatedText
        } else if let first = suggestions.first {
            target = first.englishTerm
        } else {
            target = "I need an urgent meeting tomorrow, just in case."
        }
        speechEngine.speak(target, mode: mode, settings: settings)
    }
}
