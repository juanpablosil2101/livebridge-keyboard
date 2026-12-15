import XCTest
import LiveBridgeCore

final class TranslationEngineTests: XCTestCase {
    private var engine: TranslationEngine!

    override func setUp() {
        super.setUp()
        engine = TranslationEngine(lexicon: .shared, cacheCapacity: 64)
        engine.purgeMemory()
    }

    func testSingleWordTranslationAndPrimaryInspectorEntry() async {
        let result = await engine.translate("Reunión", allowAppleNeural: false)
        XCTAssertEqual(result.translatedText, "Meeting")
        XCTAssertEqual(result.source, .localLexiconFTS5)
        XCTAssertEqual(result.primaryEntry?.spanish, "reunión")
    }

    func testIdiomsAndSpanishPunctuationCleanup() async {
        let idiom = await engine.translate("¡Por si acaso!", allowAppleNeural: false)
        XCTAssertEqual(idiom.translatedText, "Just in case!")
        XCTAssertEqual(idiom.primaryEntry?.spanish, "por si acaso")

        let question = await engine.translate("¿Cuánto cuesta?", allowAppleNeural: false)
        XCTAssertEqual(question.translatedText, "How much does it cost?")
        XCTAssertFalse(question.translatedText.contains("¿"))
    }

    func testSpanishNounAdjectiveInversionAndArticleAgreement() async {
        let bigHouse = await engine.translate("casa grande", allowAppleNeural: false)
        XCTAssertEqual(bigHouse.translatedText, "big house")

        let blueShirt = await engine.translate("una camisa azul", allowAppleNeural: false)
        XCTAssertEqual(blueShirt.translatedText, "a blue shirt")

        let urgentInvoice = await engine.translate("una factura urgente", allowAppleNeural: false)
        XCTAssertEqual(urgentInvoice.translatedText, "an urgent invoice")
    }

    func testFullSpanishSentenceFallbackAndNegation() async {
        let sentence = await engine.translate(
            "Hola, necesito una reunión urgente mañana por si acaso.",
            allowAppleNeural: false
        )
        XCTAssertEqual(
            sentence.translatedText,
            "Hello, I need an urgent meeting tomorrow just in case."
        )
        XCTAssertNotNil(sentence.primaryEntry)

        let negative = await engine.translate("No tengo efectivo.", allowAppleNeural: false)
        XCTAssertEqual(negative.translatedText, "I do not have cash.")
    }

    func testLRUCacheHitAndPurgeMemory() async {
        let first = await engine.translate("lo antes posible", allowAppleNeural: false)
        XCTAssertEqual(first.source, .localLexiconFTS5)
        XCTAssertEqual(first.translatedText, "as soon as possible")
        XCTAssertEqual(engine.cachedCount, 1)

        let second = await engine.translate("lo antes posible", allowAppleNeural: false)
        XCTAssertEqual(second.source, .cache)
        XCTAssertEqual(second.translatedText, "as soon as possible")

        engine.purgeMemory()
        XCTAssertEqual(engine.cachedCount, 0)

        let third = await engine.translate("lo antes posible", allowAppleNeural: false)
        XCTAssertEqual(third.source, .localLexiconFTS5)
    }
}
