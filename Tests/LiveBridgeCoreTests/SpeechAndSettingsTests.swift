import XCTest
import AVFoundation
import LiveBridgeCore

final class SpeechAndSettingsTests: XCTestCase {
    private var isolatedSuiteName: String!
    private var isolatedDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        isolatedSuiteName = "com.livebridge.tests.\(UUID().uuidString)"
        isolatedDefaults = UserDefaults(suiteName: isolatedSuiteName)
    }

    override func tearDown() {
        if let isolatedSuiteName {
            isolatedDefaults?.removePersistentDomain(forName: isolatedSuiteName)
        }
        isolatedDefaults = nil
        isolatedSuiteName = nil
        super.tearDown()
    }

    func testSettingsStoreDefaultsAndPersistenceAcrossReload() {
        let writerStore = SettingsStore(defaults: isolatedDefaults)
        XCTAssertFalse(writerStore.isUsingAppGroup)
        XCTAssertEqual(writerStore.smartBarPosition, .top)
        XCTAssertEqual(writerStore.normalSpeechRate, 0.50, accuracy: 0.001)
        XCTAssertEqual(writerStore.slowSpeechRate, 0.30, accuracy: 0.001)
        XCTAssertEqual(writerStore.preferredVoiceIdentifier, "")
        XCTAssertTrue(writerStore.autoReplaceSpanishText)
        XCTAssertFalse(writerStore.hasCompletedOnboarding)

        let readerStore = SettingsStore(defaults: isolatedDefaults)

        writerStore.smartBarPosition = .bottom
        writerStore.normalSpeechRate = 0.52
        writerStore.slowSpeechRate = 0.28
        writerStore.preferredVoiceIdentifier = "com.apple.voice.premium.en-US.Ava"
        writerStore.autoReplaceSpanishText = false
        writerStore.hasCompletedOnboarding = true

        readerStore.reloadFromBackingStore()
        XCTAssertEqual(readerStore.smartBarPosition, .bottom)
        XCTAssertEqual(readerStore.normalSpeechRate, 0.52, accuracy: 0.001)
        XCTAssertEqual(readerStore.slowSpeechRate, 0.28, accuracy: 0.001)
        XCTAssertEqual(readerStore.preferredVoiceIdentifier, "com.apple.voice.premium.en-US.Ava")
        XCTAssertFalse(readerStore.autoReplaceSpanishText)
        XCTAssertTrue(readerStore.hasCompletedOnboarding)
    }

    @MainActor
    func testSpeechEngineVoiceSortingPrioritizesPremiumEnhancedStandardAndEnUS() {
        let unsorted: [VoiceOption] = [
            VoiceOption(id: "std-gb", name: "Daniel", language: "en-GB", qualityTier: .standard),
            VoiceOption(id: "enh-gb", name: "Oliver", language: "en-GB", qualityTier: .enhanced),
            VoiceOption(id: "std-us", name: "Samantha", language: "en-US", qualityTier: .standard),
            VoiceOption(id: "prm-gb", name: "Serena", language: "en-GB", qualityTier: .premium),
            VoiceOption(id: "prm-us", name: "Ava", language: "en-US", qualityTier: .premium),
            VoiceOption(id: "enh-us", name: "Allison", language: "en-US", qualityTier: .enhanced)
        ]

        let sorted = SpeechEngine.sortVoiceOptions(unsorted)
        XCTAssertEqual(
            sorted.map(\.id),
            ["prm-us", "prm-gb", "enh-us", "enh-gb", "std-us", "std-gb"]
        )

        // System voices discovered on device/simulator must also obey monotonic tier ordering
        let systemVoices = SpeechEngine.shared.availableEnglishVoices()
        for idx in 0..<max(0, systemVoices.count - 1) {
            XCTAssertGreaterThanOrEqual(
                systemVoices[idx].qualityTier,
                systemVoices[idx + 1].qualityTier
            )
        }
    }

    @MainActor
    func testSpeechEngineRatesNormalVsSlowAndEmptyGuard() {
        let settings = SettingsStore(defaults: isolatedDefaults)
        let speech = SpeechEngine.shared
        speech.stop()

        let normalRate = speech.resolvedRate(for: .normal, settings: settings)
        let slowRate = speech.resolvedRate(for: .slow, settings: settings)
        XCTAssertEqual(normalRate, 0.50, accuracy: 0.01)
        XCTAssertEqual(slowRate, 0.30, accuracy: 0.01)
        XCTAssertLessThan(slowRate, normalRate)

        // Clamping safeguard check
        settings.slowSpeechRate = -1.0
        settings.normalSpeechRate = 99.0
        XCTAssertGreaterThanOrEqual(
            speech.resolvedRate(for: .slow, settings: settings),
            AVSpeechUtteranceMinimumSpeechRate
        )
        XCTAssertLessThanOrEqual(
            speech.resolvedRate(for: .normal, settings: settings),
            AVSpeechUtteranceMaximumSpeechRate
        )

        // Empty text must be ignored safely
        speech.speak("   ", mode: .normal, settings: settings)
        XCTAssertFalse(speech.isSpeaking)
        XCTAssertNil(speech.activeMode)
    }

    func testMemoryFootprintStaysStrictlyUnderThirtyFiveMegabytes() async {
        _ = LexiconRepository.shared.searchFTS("por si acaso", limit: 8)
        _ = await TranslationEngine.shared.translate("Necesito una reunión urgente mañana", allowAppleNeural: false)
        _ = OfflineNLPContextEngine.shared.suggestContextualWords(
            spanishContext: "Necesito una reunión urgente mañana",
            englishTranslation: "I need an urgent meeting tomorrow",
            limit: 5
        )

        let footprintMB = MemoryFootprintMonitor.currentFootprintMB()
        XCTAssertLessThan(
            footprintMB,
            35.0,
            "Memory footprint (\(footprintMB) MB) exceeded the 35.0 MB keyboard extension Jetsam budget."
        )
        XCTAssertTrue(MemoryFootprintMonitor.isWithinKeyboardBudget())
    }
}
