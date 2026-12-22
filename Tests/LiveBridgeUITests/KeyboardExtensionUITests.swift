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
            let globe = app.buttons["Next keyboard"].firstMatch
            guard globe.exists else { return false }
            globe.tap()
        }
        return firstKey.waitForExistence(timeout: 6)
    }

    /// Follows the onboarding button: iOS Settings > LiveBridge > Keyboards > switch on.
    private func enableKeyboardFromSettings() {
        openTab("Guía")
        element("onboarding_open_settings_button").tap()

        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 15))
        let row = settings.descendants(matching: .any)
            .matching(NSPredicate(format: "label == 'Keyboards' OR label == 'Teclados'")).firstMatch
        let found = row.waitForExistence(timeout: 10)
        capture("settings-app-page")
        dumpTree(settings, "settings-app-page-tree")
        XCTAssertTrue(found, "Settings does not list the LiveBridge keyboard")
        row.tap()

        let toggle = settings.switches.firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        if toggle.value as? String != "1" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        capture("settings-keyboard-enabled")
        dumpTree(settings, "settings-keyboard-tree")
        app.terminate()
        app.launch()
    }

    func testTypeTranslateAndReplaceWithKeyboardExtension() {
        let field = element("sandbox_system_keyboard_textfield")
        var appeared = openLiveBridgeKeyboard(in: field)
        if !appeared {
            capture("0-before-settings")
            dumpTree(app, "0-before-settings-tree")
            app.terminate()
            app.launch()
            enableKeyboardFromSettings()
            appeared = openLiveBridgeKeyboard(in: field)
        }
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
