import XCTest
import LiveBridgeCore

/// Drives `KeyboardViewModel` against an in-memory document, the way `KeyboardViewController` does
/// with `textDocumentProxy`. The view model source is compiled into this bundle (see project.yml).
@MainActor
final class KeyboardViewModelTests: XCTestCase {
    private var viewModel: KeyboardViewModel!
    private var document = ""
    private let suiteName = "KeyboardViewModelTests"

    override func setUp() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        document = ""
        viewModel = KeyboardViewModel(settings: SettingsStore(defaults: defaults))
        viewModel.onInsertText = { [unowned self] text in
            document += text
            sync()
        }
        viewModel.onDeleteBackward = { [unowned self] count in
            document.removeLast(min(count, document.count))
            sync()
        }
    }

    private func sync(isSecure: Bool = false) {
        viewModel.syncDocumentContext(
            beforeInput: document,
            afterInput: nil,
            isSecure: isSecure,
            hasFullAccess: false
        )
    }

    private func type(_ text: String) {
        document += text
        sync()
    }

    private func waitForTranslation(of source: String) async throws {
        for _ in 0..<100 {
            if viewModel.translationResult?.sourceText == source { return }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        XCTFail("No translation for \(source)")
    }

    func testApplyReplacesSpanishAndDoesNotRetranslateEnglish() async throws {
        type("por si acaso")
        try await waitForTranslation(of: "por si acaso")
        viewModel.applyTranslationToDocument()

        XCTAssertEqual(document, "just in case")
        XCTAssertEqual(viewModel.activeSpanishSegment, "")
        XCTAssertFalse(viewModel.isTranslating)
        XCTAssertEqual(viewModel.translationResult?.translatedText, "just in case", "Must stay available for audio")
    }

    func testSecondTapDoesNotInsertTwice() {
        type("por si acaso")
        viewModel.applyTranslationToDocument()
        viewModel.applyTranslationToDocument()
        XCTAssertEqual(document, "just in case")
    }

    func testOnlyNewSpanishIsTranslatedAfterCommit() {
        type("por si acaso")
        viewModel.applyTranslationToDocument()
        type(" necesito ayuda")
        XCTAssertEqual(viewModel.activeSpanishSegment, "necesito ayuda")

        viewModel.applyTranslationToDocument()
        XCTAssertEqual(document, "just in case I need help")
    }

    func testTapBeforeDebounceUsesCurrentText() async throws {
        type("necesito")
        try await waitForTranslation(of: "necesito")
        type(" ayuda")
        viewModel.applyTranslationToDocument()
        XCTAssertEqual(document, "I need help")
    }

    func testTrailingSpaceIsPreserved() {
        type("por si acaso ")
        viewModel.applyTranslationToDocument()
        XCTAssertEqual(document, "just in case ")
    }

    func testLaggingProxyContextDoesNotForgetCommit() {
        type("por si acaso")
        viewModel.applyTranslationToDocument()
        // iOS can briefly report the text as it was before the insertion.
        viewModel.syncDocumentContext(beforeInput: "por si acaso", afterInput: nil, isSecure: false, hasFullAccess: false)
        sync()
        XCTAssertEqual(viewModel.activeSpanishSegment, "")
    }

    func testAppendModeKeepsSpanishAndIgnoresInsertedEnglish() {
        viewModel.settings.autoReplaceSpanishText = false
        type("por si acaso")
        viewModel.applyTranslationToDocument()
        XCTAssertEqual(document, "por si acaso just in case")
        XCTAssertEqual(viewModel.activeSpanishSegment, "")
    }

    func testShiftTurnsOffAfterInsertingTranslation() {
        type("por si acaso")
        viewModel.applyTranslationToDocument()
        XCTAssertEqual(viewModel.shiftState, .lower)
    }

    func testSecureFieldPurgesAndBlocksInsertion() {
        type("por si acaso")
        sync(isSecure: true)
        viewModel.applyTranslationToDocument()
        XCTAssertEqual(document, "por si acaso")
        XCTAssertTrue(viewModel.suggestions.isEmpty)
        XCTAssertNil(viewModel.translationResult)
        XCTAssertEqual(viewModel.activeSpanishSegment, "")
    }
}
