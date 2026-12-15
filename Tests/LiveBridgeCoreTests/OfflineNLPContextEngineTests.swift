import XCTest
import LiveBridgeCore

final class OfflineNLPContextEngineTests: XCTestCase {
    private var contextEngine: OfflineNLPContextEngine!

    override func setUp() {
        super.setUp()
        contextEngine = OfflineNLPContextEngine(lexicon: .shared, cacheCapacity: 64)
        contextEngine.purgeMemory()
    }

    func testAlwaysReturnsThreeToFiveNonDuplicateSuggestionsEvenWhenEmpty() {
        let emptySuggestions = contextEngine.suggestContextualWords(
            spanishContext: "",
            englishTranslation: "",
            limit: 5
        )
        XCTAssertGreaterThanOrEqual(emptySuggestions.count, 3)
        XCTAssertLessThanOrEqual(emptySuggestions.count, 5)

        let uniqueIDs = Set(emptySuggestions.map { $0.englishTerm.lowercased() })
        XCTAssertEqual(uniqueIDs.count, emptySuggestions.count, "Suggestions must not contain duplicates.")
        for item in emptySuggestions {
            XCTAssertFalse(item.spanishMeaning.isEmpty)
        }
    }

    func testSuggestionsExcludeAlreadyTypedWordsAndRemainUnique() {
        let suggestions = contextEngine.suggestContextualWords(
            spanishContext: "Tenemos una reunión mañana",
            englishTranslation: "We have a meeting tomorrow",
            limit: 5
        )
        XCTAssertGreaterThanOrEqual(suggestions.count, 3)
        XCTAssertLessThanOrEqual(suggestions.count, 5)

        let loweredTerms = suggestions.map { $0.englishTerm.lowercased() }
        XCTAssertEqual(Set(loweredTerms).count, loweredTerms.count)
        XCTAssertFalse(loweredTerms.contains("meeting"))
        XCTAssertFalse(loweredTerms.contains("tomorrow"))
    }

    func testDomainAdaptationForWorkTravelAndFood() {
        let workDomain = contextEngine.inferDomain(
            spanishContext: "Revisamos el presupuesto y la factura en la reunión",
            englishTranslation: "We reviewed the budget and the invoice in the meeting"
        )
        XCTAssertEqual(workDomain, "work")
        let workSuggestions = contextEngine.suggestContextualWords(
            spanishContext: "Revisamos el presupuesto en la reunión",
            englishTranslation: "We reviewed the budget in the meeting",
            limit: 5
        )
        XCTAssertTrue((3...5).contains(workSuggestions.count))

        let travelDomain = contextEngine.inferDomain(
            spanishContext: "Mi vuelo sale del aeropuerto y llevo mi pasaporte",
            englishTranslation: "My flight leaves from the airport and I carry my passport"
        )
        XCTAssertEqual(travelDomain, "travel")
        let travelSuggestions = contextEngine.suggestContextualWords(
            spanishContext: "Mi vuelo sale del aeropuerto",
            englishTranslation: "My flight leaves from the airport",
            limit: 5
        )
        XCTAssertTrue((3...5).contains(travelSuggestions.count))

        let foodDomain = contextEngine.inferDomain(
            spanishContext: "Quisiera pedir café y ver el menú del restaurante",
            englishTranslation: "I would like to order coffee and see the restaurant menu"
        )
        XCTAssertEqual(foodDomain, "food")
        let foodSuggestions = contextEngine.suggestContextualWords(
            spanishContext: "Quisiera pedir café en el restaurante",
            englishTranslation: "I would like to order coffee at the restaurant",
            limit: 5
        )
        XCTAssertTrue((3...5).contains(foodSuggestions.count))
    }

    func testPurgeMemoryResetsCleanly() {
        _ = contextEngine.suggestContextualWords(
            spanishContext: "Necesito ayuda",
            englishTranslation: "I need help",
            limit: 4
        )
        contextEngine.purgeMemory()

        let afterPurge = contextEngine.suggestContextualWords(
            spanishContext: "Necesito ayuda",
            englishTranslation: "I need help",
            limit: 4
        )
        XCTAssertGreaterThanOrEqual(afterPurge.count, 3)
        XCTAssertLessThanOrEqual(afterPurge.count, 4)
    }
}
