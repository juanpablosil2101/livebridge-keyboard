import XCTest
import LiveBridgeCore

final class CommittedTextTrackerTests: XCTestCase {
    func testNothingPendingRightAfterInsertion() {
        XCTAssertEqual(CommittedTextTracker.pendingText(in: "I need help", after: "I need help"), "")
    }

    func testReturnsOnlySpanishTypedAfterCommittedEnglish() {
        XCTAssertEqual(
            CommittedTextTracker.pendingText(in: "I need help por si acaso", after: "I need help"),
            " por si acaso"
        )
    }

    func testCommittedTextWithSeveralSentences() {
        XCTAssertEqual(
            CommittedTextTracker.pendingText(in: "Hello. How are you? necesito ayuda", after: "Hello. How are you?"),
            " necesito ayuda"
        )
    }

    func testIgnoresMatchesInsideLongerWords() {
        XCTAssertEqual(CommittedTextTracker.pendingText(in: "I Inglés", after: "I"), " Inglés")
        XCTAssertNil(CommittedTextTracker.pendingText(in: "Inglés", after: "I"))
    }

    func testReturnsNilWhenCommittedTextIsMissing() {
        XCTAssertNil(CommittedTextTracker.pendingText(in: "necesito ayuda", after: "I need help"))
        XCTAssertNil(CommittedTextTracker.pendingText(in: "necesito ayuda", after: ""))
    }
}
