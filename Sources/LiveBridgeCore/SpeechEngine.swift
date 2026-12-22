import Foundation
import AVFoundation
import Combine

/// Native offline English TTS engine supporting hierarchical neural voice selection (`.premium > .enhanced > .default`)
/// and dual-speed pronunciation playback (`normal = 0.50`, `slow 0.6x = 0.30`).
@MainActor
public final class SpeechEngine: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    public static let shared = SpeechEngine()

    @Published public private(set) var isSpeaking: Bool = false
    @Published public private(set) var activeMode: SpeechSpeedMode? = nil

    /// Created on first playback so an idle keyboard does not pay for the speech stack.
    private var synthesizer: AVSpeechSynthesizer?

    public override init() {
        super.init()
    }

    private func loadSynthesizer() -> AVSpeechSynthesizer {
        if let synthesizer { return synthesizer }
        let created = AVSpeechSynthesizer()
        created.delegate = self
        synthesizer = created
        return created
    }

    // MARK: - Voice Discovery & Hierarchical Selection

    public func availableEnglishVoices() -> [VoiceOption] {
        let options = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.lowercased().hasPrefix("en") }
            .map { voice in
                VoiceOption(
                    id: voice.identifier,
                    name: voice.name,
                    language: voice.language,
                    qualityTier: Self.mapQualityTier(voice.quality)
                )
            }
        return Self.sortVoiceOptions(options)
    }

    /// Sorts voices by `qualityTier` descending (`.premium > .enhanced > .standard`),
    /// prioritizing `"en-US"` first within each tier, then alphabetically by name.
    public static func sortVoiceOptions(_ options: [VoiceOption]) -> [VoiceOption] {
        options.sorted { lhs, rhs in
            if lhs.qualityTier != rhs.qualityTier {
                return lhs.qualityTier > rhs.qualityTier
            }
            let lhsIsUS = lhs.language.caseInsensitiveCompare("en-US") == .orderedSame
            let rhsIsUS = rhs.language.caseInsensitiveCompare("en-US") == .orderedSame
            if lhsIsUS != rhsIsUS {
                return lhsIsUS && !rhsIsUS
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    public func resolvedVoice(preferredIdentifier: String?) -> AVSpeechSynthesisVoice? {
        if let rawID = preferredIdentifier?.trimmingCharacters(in: .whitespacesAndNewlines),
           !rawID.isEmpty,
           let customVoice = AVSpeechSynthesisVoice(identifier: rawID) {
            return customVoice
        }

        let installedVoices = AVSpeechSynthesisVoice.speechVoices()
        let usVoices = installedVoices.filter {
            $0.language.caseInsensitiveCompare("en-US") == .orderedSame
        }

        if let bestUS = usVoices.max(by: { lhs, rhs in
            Self.mapQualityTier(lhs.quality) < Self.mapQualityTier(rhs.quality)
        }) {
            return bestUS
        }

        let anyEnglish = installedVoices.filter {
            $0.language.lowercased().hasPrefix("en")
        }
        if let bestEN = anyEnglish.max(by: { lhs, rhs in
            Self.mapQualityTier(lhs.quality) < Self.mapQualityTier(rhs.quality)
        }) {
            return bestEN
        }

        return AVSpeechSynthesisVoice(language: "en-US")
    }

    /// Computes the clamped `AVSpeechUtterance` rate for `.normal` (~0.50) or `.slow` (~0.30 / 0.6x).
    public func resolvedRate(
        for mode: SpeechSpeedMode,
        settings: SettingsStore = .shared
    ) -> Float {
        let rawRate = (mode == .slow) ? settings.slowSpeechRate : settings.normalSpeechRate
        return min(
            max(rawRate, AVSpeechUtteranceMinimumSpeechRate),
            AVSpeechUtteranceMaximumSpeechRate
        )
    }

    // MARK: - Playback Controls

    public func speak(
        _ text: String,
        mode: SpeechSpeedMode,
        settings: SettingsStore = .shared
    ) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let synthesizer = loadSynthesizer()
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setCategory(
            .playback,
            mode: .spokenAudio,
            options: [.mixWithOthers, .duckOthers]
        )
        try? audioSession.setActive(true, options: [])

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.rate = resolvedRate(for: mode, settings: settings)
        utterance.pitchMultiplier = 1.0
        utterance.voice = resolvedVoice(preferredIdentifier: settings.preferredVoiceIdentifier)

        isSpeaking = true
        activeMode = mode
        synthesizer.speak(utterance)
    }

    public func stop() {
        guard let synthesizer else { return }
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
        activeMode = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - AVSpeechSynthesizerDelegate

    nonisolated public func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if self.synthesizer?.isSpeaking != true {
                self.isSpeaking = false
                self.activeMode = nil
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    nonisolated public func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if self.synthesizer?.isSpeaking != true {
                self.isSpeaking = false
                self.activeMode = nil
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    // MARK: - Helpers

    private static func mapQualityTier(_ quality: AVSpeechSynthesisVoiceQuality) -> VoiceQualityTier {
        switch quality {
        case .premium:
            return .premium
        case .enhanced:
            return .enhanced
        case .default:
            return .standard
        @unknown default:
            return .standard
        }
    }
}
