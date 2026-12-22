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

    private func openTab(_ label: String) {
        let tab = app.tabBars.buttons[label]
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "Tab \(label) missing")
        tab.tap()
    }

    private func dumpTree(_ target: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(string: target.debugDescription)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Focuses the test field and cycles keyboards with the globe key until LiveBridge is on screen.
    private func openLiveBridgeKeyboard(in field: XCUIElement) -> Bool {
        openTab("Pruebas")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        if !field.isHittable { app.swipeUp() }
        field.tap()

        let firstKey = element("key_h")
        for _ in 0..<3 {
            if firstKey.waitForExistence(timeout: 6) { return true }
            // The label follows the simulator and app language.
            let globe = app.buttons
                .matching(NSPredicate(format: "label IN {'Next keyboard', 'Teclado siguiente'}")).firstMatch
            guard globe.exists else { return false }
            globe.tap()
        }
        return firstKey.waitForExistence(timeout: 6)
    }

    func testTypeTranslateAndReplaceWithKeyboardExtension() {
        let field = element("sandbox_system_keyboard_textfield")
        let appeared = openLiveBridgeKeyboard(in: field)
        capture("1-keyboard-open")
        dumpTree(app, "1-keyboard-open-tree")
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
