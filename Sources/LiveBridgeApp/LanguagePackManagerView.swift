import SwiftUI
import LiveBridgeCore

/// Offline language pack status & download trigger (`LanguageAvailability` + `.translationTask`)
/// alongside `LiveBridgeLexicon.sqlite` FTS5 hybrid backup verification.
public struct LanguagePackManagerView: View {
    @ObservedObject var bridge: TranslationSessionBridge
    let isPreparingDownload: Bool
    let lastDownloadFeedback: String?
    let onTriggerDownloadOrVerify: () -> Void

    @State private var lexiconEntryCount: Int = 0
    @State private var isSQLiteLoaded: Bool = false

    public init(
        bridge: TranslationSessionBridge,
        isPreparingDownload: Bool,
        lastDownloadFeedback: String?,
        onTriggerDownloadOrVerify: @escaping () -> Void
    ) {
        self.bridge = bridge
        self.isPreparingDownload = isPreparingDownload
        self.lastDownloadFeedback = lastDownloadFeedback
        self.onTriggerDownloadOrVerify = onTriggerDownloadOrVerify
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    primaryAppleTranslationCard
                    hybridSQLiteFallbackCard
                    architectureGuaranteeCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Idiomas Offline")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                lexiconEntryCount = LexiconRepository.shared.totalEntryCount()
                isSQLiteLoaded = LexiconRepository.shared.isDatabaseLoaded
                _ = await bridge.checkLanguagePackStatus()
            }
        }
    }

    // MARK: - Motor Primario: Apple `Translation` (Español ↔ Inglés)

    private var primaryAppleTranslationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "translate")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.indigo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Motor Primario — Apple Translation")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Par neuronal Español (ES) ↔ Inglés (EN)")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 8) {
                Image(systemName: statusIconName)
                    .foregroundStyle(statusTintColor)
                    .font(.system(size: 15, weight: .semibold))

                Text(bridge.packStatus.statusDescription)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()
            }
            .padding(10)
            .background(statusTintColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .accessibilityIdentifier("apple_translation_pack_status")

            Button(action: onTriggerDownloadOrVerify) {
                HStack(spacing: 8) {
                    if isPreparingDownload {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                    }
                    Text("Descargar / Verificar Paquete Offline ES ↔ EN")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .padding(.horizontal, 10)
                .background(Color.indigo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("download_language_pack_button")

            if let feedback = lastDownloadFeedback {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.teal)
                    Text(feedback)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .accessibilityIdentifier("download_language_pack_feedback")
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Motor Híbrido de Respaldo: `LiveBridgeLexicon.sqlite` (FTS5 + NaturalLanguage)

    private var hybridSQLiteFallbackCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "cylinder.split.1x2.fill")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.teal, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Motor Híbrido de Respaldo — FTS5 + NLP")
                        .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    Text("LiveBridgeLexicon.sqlite + NaturalLanguage")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(formattedCount(lexiconEntryCount)) términos")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("lexicon_total_entries_label")

                    Text(isSQLiteLoaded ? "SQLite FTS5 Read-Only (< 1 MB dirty RAM)" : "Diccionario de emergencia en memoria")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("Activo 100% Offline en Chip A15")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.teal)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Color.teal.opacity(0.15), in: Capsule())
                    .accessibilityIdentifier("lexicon_active_a15_badge")
            }
            .padding(12)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text("Garantiza traducción instantánea (< 6 ms), definiciones gramaticales en `?`, ejemplos bilingües y sugerencias contextuales incluso en modo avión, Simulador o sin Acceso Completo.")
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var architectureGuaranteeCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "bolt.shield.fill")
                .font(.system(size: 18))
                .foregroundStyle(.blue)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("Orquestación Híbrida con Timeout de 650 ms")
                    .font(.system(size: 13.5, weight: .bold))
                Text("1) LRUCache en RAM (< 0.05 ms) → 2) Apple Translation on-device → 3) Compositor morfosintáctico FTS5 + NLTagger sin bloquear jamás el teclado.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Helpers

    private var statusIconName: String {
        switch bridge.packStatus {
        case .installed:
            return "checkmark.seal.fill"
        case .supportedNeedsDownload:
            return "icloud.and.arrow.down.fill"
        case .unsupportedOrSimulator:
            return "cpu.fill"
        case .checking:
            return "hourglass"
        }
    }

    private var statusTintColor: Color {
        switch bridge.packStatus {
        case .installed:
            return .green
        case .supportedNeedsDownload:
            return .orange
        case .unsupportedOrSimulator:
            return .teal
        case .checking:
            return .secondary
        }
    }

    private func formattedCount(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
