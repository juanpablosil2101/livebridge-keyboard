import SwiftUI
import LiveBridgeCore
#if canImport(Translation)
import Translation
#endif

public enum LiveBridgeTab: Hashable, Sendable {
    case onboarding
    case languages
    case sandbox
    case settings
}

/// Main 4-tab container for `LiveBridgeApp`, calibrated for iPhone 14 (`390×844 pt`).
public struct RootTabView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var speechEngine: SpeechEngine
    @ObservedObject var translationBridge: TranslationSessionBridge

    @State private var selectedTab: LiveBridgeTab = .onboarding
    @State private var lastDownloadFeedback: String? = nil
    @State private var isPreparingDownload: Bool = false

    #if canImport(Translation)
    @State private var triggerDownloadConfig: TranslationSession.Configuration? = nil
    #endif

    public init(
        settings: SettingsStore,
        speechEngine: SpeechEngine,
        translationBridge: TranslationSessionBridge
    ) {
        self.settings = settings
        self.speechEngine = speechEngine
        self.translationBridge = translationBridge
    }

    public var body: some View {
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            tabViewContent
                .attachLiveBridgeTranslationSession(
                    bridge: translationBridge,
                    triggerDownloadConfig: triggerDownloadConfig,
                    onDownloadFinished: { updatedStatus in
                        isPreparingDownload = false
                        lastDownloadFeedback = updatedStatus.statusDescription
                    }
                )
        } else {
            tabViewContent
        }
        #else
        tabViewContent
        #endif
    }

    private var tabViewContent: some View {
        TabView(selection: $selectedTab) {
            OnboardingView(
                settings: settings,
                onSelectTab: { tab in
                    selectedTab = tab
                }
            )
            .tabItem {
                Label("Guía", systemImage: "sparkles")
            }
            .accessibilityLabel("Guía")
            .tag(LiveBridgeTab.onboarding)

            LanguagePackManagerView(
                bridge: translationBridge,
                isPreparingDownload: isPreparingDownload,
                lastDownloadFeedback: lastDownloadFeedback,
                onTriggerDownloadOrVerify: requestLanguagePackDownloadOrVerify
            )
            .tabItem {
                Label("Idiomas", systemImage: "arrow.down.circle.fill")
            }
            .accessibilityLabel("Idiomas")
            .tag(LiveBridgeTab.languages)

            LiveSandboxView(
                settings: settings,
                speechEngine: speechEngine,
                bridge: translationBridge
            )
            .tabItem {
                Label("Pruebas", systemImage: "keyboard.fill")
            }
            .accessibilityLabel("Pruebas")
            .tag(LiveBridgeTab.sandbox)

            SettingsView(
                settings: settings,
                speechEngine: speechEngine
            )
            .tabItem {
                Label("Ajustes", systemImage: "slider.horizontal.3")
            }
            .accessibilityLabel("Ajustes")
            .tag(LiveBridgeTab.settings)
        }
        .accessibilityIdentifier("root_tab_view")
    }

    private func requestLanguagePackDownloadOrVerify() {
        isPreparingDownload = true
        Task { @MainActor in
            let currentStatus = await translationBridge.checkLanguagePackStatus()

            #if targetEnvironment(simulator)
            isPreparingDownload = false
            lastDownloadFeedback = "\(currentStatus.statusDescription) • Motor SQLite FTS5 verificado."
            #elseif canImport(Translation)
            if #available(iOS 18.0, *) {
                if triggerDownloadConfig == nil {
                    triggerDownloadConfig = TranslationSessionBridge.makeDefaultConfiguration()
                } else {
                    triggerDownloadConfig?.invalidate()
                }
                lastDownloadFeedback = currentStatus == .installed
                    ? "Paquete offline ES ↔ EN activo y verificado en el dispositivo."
                    : "Solicitando paquete offline ES ↔ EN al sistema iOS..."
            } else {
                isPreparingDownload = false
                lastDownloadFeedback = currentStatus.statusDescription
            }
            #else
            isPreparingDownload = false
            lastDownloadFeedback = currentStatus.statusDescription
            #endif
        }
    }
}
