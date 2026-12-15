import SwiftUI
import LiveBridgeCore

@main
struct LiveBridgeApp: App {
    @StateObject private var settings = SettingsStore.shared
    @StateObject private var speechEngine = SpeechEngine.shared
    @StateObject private var translationBridge = TranslationSessionBridge()

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootTabView(
                settings: settings,
                speechEngine: speechEngine,
                translationBridge: translationBridge
            )
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .active:
                    settings.reloadFromBackingStore()
                case .background:
                    speechEngine.stop()
                case .inactive:
                    break
                @unknown default:
                    break
                }
            }
        }
    }
}

