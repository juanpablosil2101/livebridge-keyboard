import SwiftUI
import LiveBridgeCore

/// Host settings screen for Smart Bar position, `en-US` neural voice & Normal / Slow (`0.6x`) speeds,
/// auto-replace behavior, and iPhone 14 `< 35 MB` diagnostics.
public struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var speechEngine: SpeechEngine

    @State private var installedVoices: [VoiceOption] = []
    @State private var footprintMB: Double = 0.0

    private static let sampleVoicePhrase = "Hello! Welcome to LiveBridge offline English pronunciation."

    public init(
        settings: SettingsStore,
        speechEngine: SpeechEngine
    ) {
        self.settings = settings
        self.speechEngine = speechEngine
    }

    public var body: some View {
        NavigationStack {
            Form {
                smartBarPositionSection
                pronunciationSection
                typingBehaviorSection
                diagnosticsSection
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                installedVoices = speechEngine.availableEnglishVoices()
                footprintMB = MemoryFootprintMonitor.currentFootprintMB()
            }
        }
    }

    // MARK: - 1. Posición de la Barra Inteligente

    private var smartBarPositionSection: some View {
        Section {
            Picker("Posición de la barra", selection: $settings.smartBarPosition) {
                ForEach(SmartBarPosition.allCases) { position in
                    Text(position.displayTitle).tag(position)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("settings_bar_position_picker")
        } header: {
            Text("Posición de la Barra Inteligente")
        } footer: {
            Text("Elige si prefieres ver la traducción y sugerencias arriba o abajo del teclado QWERTY. También puedes alternarla con «⇅» desde el teclado.")
        }
    }

    // MARK: - 2. Pronunciación `en-US` (`AVSpeechSynthesizer`)

    private var pronunciationSection: some View {
        Section {
            Picker("Voz en inglés", selection: $settings.preferredVoiceIdentifier) {
                Text("Automática (Mejor calidad instalada)")
                    .tag("")

                ForEach(installedVoices) { voice in
                    Text("\(voice.name) (\(voice.language)) • \(voice.qualityTier.badgeLabel)")
                        .tag(voice.id)
                }
            }
            .accessibilityIdentifier("settings_voice_picker")

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Velocidad Normal")
                        .font(.system(size: 14, weight: .medium))
                    Spacer()
                    Text(String(format: "%.2f", settings.normalSpeechRate))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(.blue)
                }

                Slider(
                    value: $settings.normalSpeechRate,
                    in: 0.38...0.60,
                    step: 0.01
                )
                .tint(.blue)
                .accessibilityIdentifier("settings_normal_rate_slider")
            }
            .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Velocidad Lenta (0.6x)")
                        .font(.system(size: 14, weight: .medium))
                    Spacer()
                    Text(String(format: "%.2f", settings.slowSpeechRate))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(.orange)
                }

                Slider(
                    value: $settings.slowSpeechRate,
                    in: 0.20...0.42,
                    step: 0.01
                )
                .tint(.orange)
                .accessibilityIdentifier("settings_slow_rate_slider")
            }
            .padding(.vertical, 2)

            HStack(spacing: 10) {
                Button {
                    speechEngine.speak(Self.sampleVoicePhrase, mode: .normal, settings: settings)
                } label: {
                    Label("Probar Normal", systemImage: "speaker.wave.2.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings_test_normal_audio")

                Button {
                    speechEngine.speak(Self.sampleVoicePhrase, mode: .slow, settings: settings)
                } label: {
                    Label("Probar Lento (0.6x)", systemImage: "tortoise.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.orange, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings_test_slow_audio")
            }
            .padding(.vertical, 2)
        } header: {
            Text("Pronunciación en-US (AVSpeechSynthesizer)")
        } footer: {
            Text("Para voces neuronales aún más naturales sin internet, descarga voces «Mejoradas / Premium» en Ajustes de iOS → Accesibilidad → Contenido leído → Voces → Inglés.")
        }
    }

    // MARK: - 3. Comportamiento de Escritura

    private var typingBehaviorSection: some View {
        Section {
            Toggle(
                "Reemplazar texto en español al tocar traducción",
                isOn: $settings.autoReplaceSpanishText
            )
            .accessibilityIdentifier("settings_autoreplace_toggle")
        } header: {
            Text("Comportamiento de Escritura")
        } footer: {
            Text("Cuando está activo, tocar la traducción en la barra inteligente sustituye la frase escrita en español por su equivalente en inglés en 1 toque.")
        }
    }

    // MARK: - 4. Diagnóstico Técnico (iPhone 14)

    private var diagnosticsSection: some View {
        Section {
            HStack {
                Text("Memoria física actual")
                Spacer()
                let isSafe = footprintMB == 0.0 || footprintMB < MemoryFootprintMonitor.keyboardExtensionBudgetMB
                Text(String(format: "%.2f MB / < 35.0 MB", footprintMB))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(isSafe ? .teal : .red)
                    .accessibilityIdentifier("settings_memory_footprint_label")
            }

            HStack {
                Text("Almacenamiento")
                Spacer()
                Text(
                    settings.isUsingAppGroup
                        ? "App Group compartido"
                        : "Bundle + UserDefaults (Personal Team)"
                )
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("settings_storage_mode_label")
            }

            HStack {
                Text("Léxico SQLite FTS5")
                Spacer()
                Text("\(LexiconRepository.shared.totalEntryCount()) entradas")
                    .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Button(role: .destructive) {
                speechEngine.stop()
                settings.resetToDefaults()
                footprintMB = MemoryFootprintMonitor.currentFootprintMB()
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Restaurar valores por defecto")
                }
            }
            .accessibilityIdentifier("settings_reset_defaults_button")
        } header: {
            Text("Diagnóstico Técnico (iPhone 14 • iOS 18+)")
        }
    }
}
