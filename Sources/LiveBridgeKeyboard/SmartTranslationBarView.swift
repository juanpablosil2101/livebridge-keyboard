import SwiftUI
import LiveBridgeCore

/// Compact, high-contrast bilingual smart bar rendered at the top or bottom of `LiveBridgeKeyboard`.
public struct SmartTranslationBarView: View {
    @ObservedObject var viewModel: KeyboardViewModel
    @ObservedObject private var settings: SettingsStore
    @ObservedObject private var speechEngine: SpeechEngine

    @Environment(\.colorScheme) private var colorScheme

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
        self.settings = viewModel.settings
        self.speechEngine = viewModel.speechEngine
    }

    public var body: some View {
        Group {
            if viewModel.isSecureFieldLocked {
                secureLockBanner
            } else {
                unlockedSmartBar
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("keyboard_smartbar_container")
    }

    // MARK: - Secure Field Privacy Lockout Banner

    private var secureLockBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.green)

            Text("Campo seguro protegido — Traducción pausada")
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button(action: viewModel.toggleSmartBarPosition) {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(chipSurfaceColor, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cambiar posición de barra")
            .accessibilityIdentifier("smartbar_flip_position")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(barSurfaceColor)
        .overlay(alignment: dividerEdge) {
            Divider().opacity(0.45)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("smartbar_secure_banner")
    }

    // MARK: - Active Bilingual Smart Bar (Row 1 + Row 2)

    private var unlockedSmartBar: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let statusHint = viewModel.inlineStatusHint {
                HStack(spacing: 5) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.orange)
                    Text(statusHint)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .accessibilityIdentifier("smartbar_status_hint")
                }
                .padding(.horizontal, 8)
            }

            // Row 1: 1-Tap Translation + Engine Badge + `?` + Speaker (Normal/Long-press) + `0.6x` + `⇅`
            HStack(spacing: 5) {
                Button(action: viewModel.applyTranslationToDocument) {
                    HStack(spacing: 5) {
                        if viewModel.isTranslating {
                            ProgressView()
                                .controlSize(.mini)
                        } else if hasActiveTranslation {
                            Image(systemName: "arrow.turn.down.left")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.blue)
                        } else {
                            Image(systemName: "character.bubble.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }

                        Text(displayedTranslationText)
                            .font(.system(
                                size: hasActiveTranslation ? 13.5 : 12,
                                weight: hasActiveTranslation ? .semibold : .regular,
                                design: .rounded
                            ))
                            .foregroundStyle(hasActiveTranslation ? Color.primary : Color.secondary)
                            .lineLimit(1)
                            .truncationMode(hasActiveTranslation ? .head : .tail)

                        Spacer(minLength: 2)

                        if let badge = engineBadgeText {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(badge == "Apple" ? .indigo : .teal)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(
                                    (badge == "Apple" ? Color.indigo : Color.teal).opacity(0.15),
                                    in: Capsule()
                                )
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(translationPillColor, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("smartbar_apply_translation")

                // `?` Word Inspector Toggle Button
                Button(action: viewModel.inspectCurrentTranslation) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(viewModel.inspectedEntry != nil ? .white : .blue)
                        .frame(width: 30, height: 30)
                        .background(
                            viewModel.inspectedEntry != nil ? Color.blue : chipSurfaceColor,
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Inspector de palabra")
                .accessibilityIdentifier("smartbar_inspector_button")

                // Speaker Button: Short tap = Normal (~0.50), Long press = Lento (~0.30)
                speakerDualActionButton

                // Compact `0.6x` Pill Button for 1-Tap Slow Pronunciation
                Button {
                    viewModel.speakCurrentOrInspected(mode: .slow)
                } label: {
                    Text("0.6x")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(isSlowSpeaking ? .white : .orange)
                        .padding(.horizontal, 6)
                        .frame(height: 28)
                        .background(
                            isSlowSpeaking ? Color.orange : Color.orange.opacity(0.16),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pronunciación lenta 0.6x")
                .accessibilityIdentifier("smartbar_speak_slow_button")

                // `⇅` Smart Bar Top / Bottom Toggle Button
                // Long press shows the memory used by the keyboard.
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(chipSurfaceColor, in: Circle())
                    .contentShape(Circle())
                    .onTapGesture(perform: viewModel.toggleSmartBarPosition)
                    .onLongPressGesture(minimumDuration: 0.8, perform: viewModel.showMemoryFootprint)
                    .accessibilityElement(children: .ignore)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel("Alternar barra arriba o abajo")
                    .accessibilityAction(.default, viewModel.toggleSmartBarPosition)
                    .accessibilityAction(named: "Ver memoria del teclado", viewModel.showMemoryFootprint)
                    .accessibilityIdentifier("smartbar_flip_position")
            }
            .padding(.horizontal, 6)

            // Row 2: 3-5 Contextual Missing-Word Suggestions
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(viewModel.suggestions.prefix(5).enumerated()), id: \.element.id) { idx, suggestion in
                        contextualSuggestionChip(suggestion, index: idx)
                    }
                }
                .padding(.horizontal, 6)
            }
        }
        .padding(.vertical, 5)
        .background(barSurfaceColor)
        .overlay(alignment: dividerEdge) {
            Divider().opacity(0.45)
        }
    }

    // MARK: - Subviews & Styling Helpers

    private var speakerDualActionButton: some View {
        let isNormalSpeaking = speechEngine.isSpeaking && speechEngine.activeMode == .normal

        return Image(systemName: isNormalSpeaking ? "waveform" : "speaker.wave.2.fill")
            .font(.system(size: 13.5, weight: .semibold))
            .foregroundStyle(isNormalSpeaking ? Color.white : Color.primary)
            .frame(width: 30, height: 30)
            .background(
                isNormalSpeaking ? Color.blue : chipSurfaceColor,
                in: Circle()
            )
            .contentShape(Circle())
            .onTapGesture {
                viewModel.speakCurrentOrInspected(mode: .normal)
            }
            .onLongPressGesture(minimumDuration: 0.45) {
                viewModel.speakCurrentOrInspected(mode: .slow)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Escuchar pronunciación normal")
            .accessibilityHint("Toque corto para velocidad normal, mantener pulsado para velocidad lenta")
            .accessibilityIdentifier("smartbar_speak_normal_button")
    }

    private func contextualSuggestionChip(_ suggestion: ContextualSuggestion, index: Int) -> some View {
        HStack(spacing: 3) {
            Button {
                viewModel.insertContextualSuggestion(suggestion)
            } label: {
                HStack(spacing: 4) {
                    Text(suggestion.englishTerm)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(suggestion.spanishMeaning)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.leading, 8)
                .padding(.trailing, 3)
                .padding(.vertical, 4.5)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("smartbar_suggestion_chip_\(index)")

            Button {
                viewModel.inspectSuggestion(suggestion)
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.blue.opacity(0.85))
                    .padding(.trailing, 6)
                    .padding(.vertical, 4.5)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Inspeccionar \(suggestion.englishTerm)")
            .accessibilityIdentifier("smartbar_suggestion_inspect_\(index)")
        }
        .background(chipSurfaceColor, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
        )
    }

    private var hasActiveTranslation: Bool {
        guard let text = viewModel.translationResult?.translatedText else { return false }
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var displayedTranslationText: String {
        if let text = viewModel.translationResult?.translatedText,
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return text
        }
        if viewModel.isTranslating && !viewModel.activeSpanishSegment.isEmpty {
            return viewModel.activeSpanishSegment
        }
        return "Escribe en español…"
    }

    private var engineBadgeText: String? {
        guard hasActiveTranslation, let source = viewModel.translationResult?.source else {
            return nil
        }
        switch source {
        case .appleNeural:
            return "Apple"
        case .localLexiconFTS5, .cache:
            return "FTS5"
        }
    }

    private var isSlowSpeaking: Bool {
        speechEngine.isSpeaking && speechEngine.activeMode == .slow
    }

    private var dividerEdge: Alignment {
        settings.smartBarPosition == .top ? .bottom : .top
    }

    private var barSurfaceColor: Color {
        colorScheme == .dark
            ? Color(white: 0.12).opacity(0.96)
            : Color(white: 0.93).opacity(0.98)
    }

    private var translationPillColor: Color {
        colorScheme == .dark
            ? Color(white: 0.21)
            : Color.white
    }

    private var chipSurfaceColor: Color {
        colorScheme == .dark
            ? Color(white: 0.23)
            : Color.white.opacity(0.92)
    }
}
