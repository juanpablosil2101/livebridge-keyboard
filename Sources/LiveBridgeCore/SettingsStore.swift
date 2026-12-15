import Foundation
import Combine

/// Shared preference store between LiveBridgeApp and LiveBridgeKeyboard.
/// Automatically detects App Group availability and falls back cleanly to `UserDefaults.standard`
/// so free Personal Team Apple IDs compile, sign, and run without entitlement errors.
public final class SettingsStore: ObservableObject {
    public static let appGroupIdentifier = "group.com.livebridge.shared"
    public static let shared = SettingsStore()

    private enum Keys {
        static let smartBarPosition = "livebridge.smartBarPosition"
        static let normalSpeechRate = "livebridge.normalSpeechRate"
        static let slowSpeechRate = "livebridge.slowSpeechRate"
        static let preferredVoiceIdentifier = "livebridge.preferredVoiceIdentifier"
        static let autoReplaceSpanishText = "livebridge.autoReplaceSpanishText"
        static let hasCompletedOnboarding = "livebridge.hasCompletedOnboarding"
    }

    public enum Defaults {
        public static let smartBarPosition: SmartBarPosition = .top
        public static let normalSpeechRate: Float = 0.50
        public static let slowSpeechRate: Float = 0.30
        public static let preferredVoiceIdentifier: String = ""
        public static let autoReplaceSpanishText: Bool = true
        public static let hasCompletedOnboarding: Bool = false
    }

    private let backingDefaults: UserDefaults
    public let isUsingAppGroup: Bool
    private var isReloading = false

    @Published public var smartBarPosition: SmartBarPosition {
        didSet {
            guard !isReloading else { return }
            backingDefaults.set(smartBarPosition.rawValue, forKey: Keys.smartBarPosition)
        }
    }

    @Published public var normalSpeechRate: Float {
        didSet {
            guard !isReloading else { return }
            backingDefaults.set(normalSpeechRate, forKey: Keys.normalSpeechRate)
        }
    }

    @Published public var slowSpeechRate: Float {
        didSet {
            guard !isReloading else { return }
            backingDefaults.set(slowSpeechRate, forKey: Keys.slowSpeechRate)
        }
    }

    @Published public var preferredVoiceIdentifier: String {
        didSet {
            guard !isReloading else { return }
            backingDefaults.set(preferredVoiceIdentifier, forKey: Keys.preferredVoiceIdentifier)
        }
    }

    @Published public var autoReplaceSpanishText: Bool {
        didSet {
            guard !isReloading else { return }
            backingDefaults.set(autoReplaceSpanishText, forKey: Keys.autoReplaceSpanishText)
        }
    }

    @Published public var hasCompletedOnboarding: Bool {
        didSet {
            guard !isReloading else { return }
            backingDefaults.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding)
        }
    }

    public init(defaults: UserDefaults? = nil) {
        if let defaults {
            self.backingDefaults = defaults
            self.isUsingAppGroup = false
        } else if FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroupIdentifier
        ) != nil,
            let groupDefaults = UserDefaults(suiteName: Self.appGroupIdentifier)
        {
            self.backingDefaults = groupDefaults
            self.isUsingAppGroup = true
        } else {
            self.backingDefaults = .standard
            self.isUsingAppGroup = false
        }

        self.smartBarPosition = Self.readSmartBarPosition(from: backingDefaults)
        self.normalSpeechRate = Self.readFloat(
            from: backingDefaults,
            key: Keys.normalSpeechRate,
            fallback: Defaults.normalSpeechRate
        )
        self.slowSpeechRate = Self.readFloat(
            from: backingDefaults,
            key: Keys.slowSpeechRate,
            fallback: Defaults.slowSpeechRate
        )
        self.preferredVoiceIdentifier = backingDefaults.string(forKey: Keys.preferredVoiceIdentifier)
            ?? Defaults.preferredVoiceIdentifier
        self.autoReplaceSpanishText = Self.readBool(
            from: backingDefaults,
            key: Keys.autoReplaceSpanishText,
            fallback: Defaults.autoReplaceSpanishText
        )
        self.hasCompletedOnboarding = Self.readBool(
            from: backingDefaults,
            key: Keys.hasCompletedOnboarding,
            fallback: Defaults.hasCompletedOnboarding
        )
    }

    /// Refreshes all published properties from the backing `UserDefaults` (call in `viewWillAppear` of the keyboard).
    public func reloadFromBackingStore() {
        isReloading = true
        defer { isReloading = false }

        let latestPosition = Self.readSmartBarPosition(from: backingDefaults)
        if smartBarPosition != latestPosition { smartBarPosition = latestPosition }

        let latestNormalRate = Self.readFloat(
            from: backingDefaults,
            key: Keys.normalSpeechRate,
            fallback: Defaults.normalSpeechRate
        )
        if normalSpeechRate != latestNormalRate { normalSpeechRate = latestNormalRate }

        let latestSlowRate = Self.readFloat(
            from: backingDefaults,
            key: Keys.slowSpeechRate,
            fallback: Defaults.slowSpeechRate
        )
        if slowSpeechRate != latestSlowRate { slowSpeechRate = latestSlowRate }

        let latestVoice = backingDefaults.string(forKey: Keys.preferredVoiceIdentifier)
            ?? Defaults.preferredVoiceIdentifier
        if preferredVoiceIdentifier != latestVoice { preferredVoiceIdentifier = latestVoice }

        let latestAutoReplace = Self.readBool(
            from: backingDefaults,
            key: Keys.autoReplaceSpanishText,
            fallback: Defaults.autoReplaceSpanishText
        )
        if autoReplaceSpanishText != latestAutoReplace { autoReplaceSpanishText = latestAutoReplace }

        let latestOnboarding = Self.readBool(
            from: backingDefaults,
            key: Keys.hasCompletedOnboarding,
            fallback: Defaults.hasCompletedOnboarding
        )
        if hasCompletedOnboarding != latestOnboarding { hasCompletedOnboarding = latestOnboarding }
    }

    public func resetToDefaults() {
        smartBarPosition = Defaults.smartBarPosition
        normalSpeechRate = Defaults.normalSpeechRate
        slowSpeechRate = Defaults.slowSpeechRate
        preferredVoiceIdentifier = Defaults.preferredVoiceIdentifier
        autoReplaceSpanishText = Defaults.autoReplaceSpanishText
        hasCompletedOnboarding = Defaults.hasCompletedOnboarding
    }

    // MARK: - Helpers

    private static func readSmartBarPosition(from defaults: UserDefaults) -> SmartBarPosition {
        guard let raw = defaults.string(forKey: Keys.smartBarPosition),
              let parsed = SmartBarPosition(rawValue: raw) else {
            return Defaults.smartBarPosition
        }
        return parsed
    }

    private static func readFloat(from defaults: UserDefaults, key: String, fallback: Float) -> Float {
        guard defaults.object(forKey: key) != nil else { return fallback }
        return defaults.float(forKey: key)
    }

    private static func readBool(from defaults: UserDefaults, key: String, fallback: Bool) -> Bool {
        guard defaults.object(forKey: key) != nil else { return fallback }
        return defaults.bool(forKey: key)
    }
}
