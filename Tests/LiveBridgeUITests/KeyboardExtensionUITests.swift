import XCTest

/// Exercises the real keyboard extension. `mac_qa_pipeline.sh` enables it on the simulator first.
final class KeyboardExtensionUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testTypeTranslateAndReplaceWithKeyboardExtension() {
        let tab = app.tabBars.buttons["Pruebas"]
        XCTAssertTrue(tab.waitForExistence(timeout: 15))
        tab.tap()

        let field = element("sandbox_system_keyboard_textfield")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        if !field.isHittable { app.swipeUp() }
        field.tap()

        let firstKey = element("key_h")
        let appeared = firstKey.waitForExistence(timeout: 25)
        capture("1-keyboard-open")
        XCTAssertTrue(appeared, "LiveBridge keyboard did not appear")

        for key in ["h", "o", "l", "a"] {
            element("key_\(key)").tap()
        }
        XCTAssertEqual(field.value as? String, "Hola")

        let translation = element("smartbar_apply_translation")
        expectation(for: NSPredicate(format: "label CONTAINS 'Hello'"), evaluatedWith: translation)
        waitForExpectations(timeout: 10)
        capture("2-live-translation")

        translation.tap()
        expectation(for: NSPredicate(format: "value == 'Hello'"), evaluatedWith: field)
        waitForExpectations(timeout: 5)

        element("smartbar_inspector_button").tap()
        XCTAssertTrue(element("keyboard_word_inspector_panel").waitForExistence(timeout: 5))
        capture("3-replaced-and-inspector")
    }
}
