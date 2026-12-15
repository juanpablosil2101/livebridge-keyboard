import SwiftUI
import LiveBridgeCore
#if canImport(Translation)
import Translation
#endif

/// Root SwiftUI composition for `LiveBridgeKeyboard`, dynamically ordering the smart translation bar
/// at the top or bottom of the Spanish QWERTY layout and attaching the local iOS 18 `.translationTask` bridge.
public struct KeyboardRootView: View {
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
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            coreLayout
                .attachLiveBridgeTranslationSession(bridge: viewModel.translationBridge)
        } else {
            coreLayout
        }
        #else
        coreLayout
        #endif
    }

    private var coreLayout: some View {
        VStack(spacing: 3) {
            if settings.smartBarPosition == .top {
                SmartTranslationBarView(viewModel: viewModel)
                inspectorSectionIfVisible
                SpanishQWERTYView(viewModel: viewModel)
            } else {
                SpanishQWERTYView(viewModel: viewModel)
                inspectorSectionIfVisible
                SmartTranslationBarView(viewModel: viewModel)
            }
        }
        .frame(maxWidth: .infinity)
        .background(keyboardBackdropColor)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("livebridge_keyboard_root")
    }

    @ViewBuilder
    private var inspectorSectionIfVisible: some View {
        if !viewModel.isSecureFieldLocked, let entry = viewModel.inspectedEntry {
            WordInspectorPanelView(
                entry: entry,
                isSpeaking: speechEngine.isSpeaking,
                activeSpeechMode: speechEngine.activeMode,
                onSpeakNormal: {
                    viewModel.speakText(entry.english, mode: .normal)
                },
                onSpeakSlow: {
                    viewModel.speakText(entry.english, mode: .slow)
                },
                onInsert: {
                    viewModel.insertInspectedEntry(entry)
                },
                onClose: {
                    viewModel.closeInspector()
                }
            )
            .padding(.vertical, 2)
        }
    }

    private var keyboardBackdropColor: Color {
        colorScheme == .dark
            ? Color(white: 0.10)
            : Color(red: 0.82, green: 0.84, blue: 0.87)
    }
}
