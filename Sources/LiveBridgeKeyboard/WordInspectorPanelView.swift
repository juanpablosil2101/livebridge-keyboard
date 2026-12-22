import SwiftUI
import LiveBridgeCore

/// Compact inline dictionary & pronunciation card embedded inside `LiveBridgeKeyboard`
/// without exceeding the keyboard height or `< 35 MB` Jetsam budget.
public struct WordInspectorPanelView: View {
    public let entry: LexiconEntry
    public let isSpeaking: Bool
    public let activeSpeechMode: SpeechSpeedMode?
    public let onSpeakNormal: () -> Void
    public let onSpeakSlow: () -> Void
    public let onInsert: () -> Void
    public let onClose: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    public init(
        entry: LexiconEntry,
        isSpeaking: Bool,
        activeSpeechMode: SpeechSpeedMode?,
        onSpeakNormal: @escaping () -> Void,
        onSpeakSlow: @escaping () -> Void,
        onInsert: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.entry = entry
        self.isSpeaking = isSpeaking
        self.activeSpeechMode = activeSpeechMode
        self.onSpeakNormal = onSpeakNormal
        self.onSpeakSlow = onSpeakSlow
        self.onInsert = onInsert
        self.onClose = onClose
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            // Row 1: Headword, POS, CEFR + Audio / Insert / Close controls
            HStack(spacing: 5) {
                Text(entry.english)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .layoutPriority(1)

                Text(entry.localizedPOS)
                    .lineLimit(1)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.14), in: Capsule())

                Text(entry.cefrLevel)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.teal)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.teal.opacity(0.15), in: Capsule())

                Spacer(minLength: 2)

                Button(action: onSpeakNormal) {
                    HStack(spacing: 3) {
                        Image(systemName: isSpeaking && activeSpeechMode == .normal ? "waveform" : "speaker.wave.2.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text("1x")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(isSpeaking && activeSpeechMode == .normal ? Color.white : Color.primary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        isSpeaking && activeSpeechMode == .normal
                            ? Color.blue
                            : controlChipBackground,
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Parlante Normal")
                .accessibilityIdentifier("inspector_speak_normal")

                Button(action: onSpeakSlow) {
                    HStack(spacing: 2) {
                        Image(systemName: "speaker.wave.1.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text("0.6x")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(isSpeaking && activeSpeechMode == .slow ? .white : .orange)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        isSpeaking && activeSpeechMode == .slow
                            ? Color.orange
                            : Color.orange.opacity(0.16),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Parlante Lento 0.6x")
                .accessibilityIdentifier("inspector_speak_slow")

                Button(action: onInsert) {
                    Text("Insertar")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("inspector_insert_button")

                Button(action: onClose) {
                    Text("✕")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                        .background(controlChipBackground, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cerrar inspector")
                .accessibilityIdentifier("inspector_close_button")
            }

            // Row 2: Spanish meaning & concise explanation
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("ES:")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.secondary)

                Text(entry.spanish)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.blue)
                    .lineLimit(1)

                Text("— \(entry.spanishDefinition)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            // Row 3: 1-2 bilingual usage examples, EN above ES so neither is cut off
            if !entry.examples.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(entry.examples.prefix(2))) { example in
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("•")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.teal)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(example.english)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(.primary)
                                Text(example.spanish)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.8)
        )
        .padding(.horizontal, 6)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("keyboard_word_inspector_panel")
    }

    private var cardBackground: Color {
        colorScheme == .dark
            ? Color(white: 0.16)
            : Color.white.opacity(0.96)
    }

    private var controlChipBackground: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.13)
            : Color.black.opacity(0.07)
    }
}
