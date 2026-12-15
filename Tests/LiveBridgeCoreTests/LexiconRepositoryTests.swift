import XCTest
import LiveBridgeCore

final class LexiconRepositoryTests: XCTestCase {
    private var repository: LexiconRepository!

    override func setUp() {
        super.setUp()
        repository = LexiconRepository.shared
    }

    func testLexiconHasOverFiveThousandHighUtilityEntries() {
        let count = repository.totalEntryCount()
        XCTAssertGreaterThanOrEqual(
            count,
            5000,
            "Expected LiveBridgeLexicon.sqlite to be loaded with >= 5,000 entries, got \(count)."
        )
        XCTAssertLessThanOrEqual(count, 10000)
    }

    func testDiacriticInsensitiveExactAndFTSSearch() {
        // Without accents or ñ
        let reunion = repository.lookupExactSpanish("reunion")
        XCTAssertNotNil(reunion)
        XCTAssertEqual(reunion?.english.lowercased(), "meeting")
        XCTAssertEqual(reunion?.spanish, "reunión")

        let manana = repository.lookupExactSpanish("manana")
        XCTAssertNotNil(manana)
        XCTAssertEqual(manana?.english.lowercased(), "tomorrow")

        let contrasenaResults = repository.searchFTS("contrasena", limit: 5)
        XCTAssertFalse(contrasenaResults.isEmpty)
        XCTAssertTrue(
            contrasenaResults.contains { $0.english.lowercased().contains("password") },
            "Expected diacritic-insensitive FTS5 search for 'contrasena' to find 'password'."
        )
    }

    func testIdiomaticPhraseLookup() {
        let justInCase = repository.lookupExactSpanish("por si acaso")
        XCTAssertNotNil(justInCase)
        XCTAssertEqual(justInCase?.english.lowercased(), "just in case")

        let needHelp = repository.lookupExactSpanish("¿Necesito ayuda?")
        XCTAssertNotNil(needHelp)
        XCTAssertEqual(needHelp?.english, "I need help")

        let asap = repository.lookupExactSpanish("lo antes posible")
        XCTAssertNotNil(asap)
        XCTAssertEqual(asap?.english.lowercased(), "as soon as possible")
    }

    func testWordInspectorResolvesInflectedAndExactTerms() {
        // Exact English
        let meetingCard = repository.inspectWordOrPhrase("meeting")
        XCTAssertNotNil(meetingCard)
        XCTAssertFalse(meetingCard?.spanishDefinition.isEmpty ?? true)
        XCTAssertGreaterThanOrEqual(meetingCard?.examples.count ?? 0, 1)
        XCTAssertFalse(meetingCard?.relatedCollocations.isEmpty ?? true)

        // Inflected / plural English stem
        let pluralCard = repository.inspectWordOrPhrase("meetings")
        XCTAssertNotNil(pluralCard)
        XCTAssertTrue(pluralCard?.spanish.lowercased().contains("reuni") ?? false)

        // Multi-word idiom
        let idiomCard = repository.inspectWordOrPhrase("just in case")
        XCTAssertNotNil(idiomCard)
        XCTAssertEqual(idiomCard?.spanish, "por si acaso")

        // Spanish fallback inspection
        let esCard = repository.inspectWordOrPhrase("presupuesto")
        XCTAssertNotNil(esCard)
        XCTAssertEqual(esCard?.english.lowercased(), "budget")
    }

    func testDomainEntriesRespectExclusions() {
        let excluded: Set<String> = ["meeting", "project"]
        let workTop = repository.topEntriesForDomain("work", excluding: excluded, limit: 5)
        XCTAssertEqual(workTop.count, 5)
        for entry in workTop {
            XCTAssertEqual(entry.domain, "work")
            XCTAssertFalse(excluded.contains(entry.english.lowercased()))
        }
    }

    func testFTS5QueryLatencyUnderTwentyMilliseconds() {
        let queries = [
            "reunion", "por si acaso", "necesito ayuda", "presupuesto",
            "aeropuerto", "restaurante", "contrasena", "farmacia",
            "feliz cumpleanos", "tarjeta de credito"
        ]

        let start = CFAbsoluteTimeGetCurrent()
        for q in queries {
            let hits = repository.searchFTS(q, limit: 6)
            XCTAssertFalse(hits.isEmpty, "Expected non-empty FTS5 results for '\(q)'")
        }
        let averageMs = ((CFAbsoluteTimeGetCurrent() - start) * 1000.0) / Double(queries.count)
        XCTAssertLessThan(
            averageMs,
            20.0,
            "Average FTS5 query latency (\(averageMs) ms) exceeded 20 ms budget."
        )
    }
}
