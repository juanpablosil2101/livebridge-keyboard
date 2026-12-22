import XCTest

/// Exercises the real keyboard extension: adds it in iOS Settings, then types with it.
/// Tests run in alphabetical order, so `testAdd…` goes first.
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

    /// Taps a Settings row by visible text, scrolling to it when needed.
    private func tapRow(_ prefix: String, in settings: XCUIApplication, step: String) {
        let predicate = NSPredicate(format: "label BEGINSWITH %@", prefix)
        let candidates = [
            settings.buttons.matching(predicate).firstMatch,
            settings.cells.matching(predicate).firstMatch,
            settings.cells.containing(predicate).firstMatch
        ]
        for _ in 0..<5 {
            _ = candidates[0].waitForExistence(timeout: 2)
            if let row = candidates.first(where: { $0.exists && $0.isHittable }) {
                row.tap()
                return
            }
            settings.swipeUp()
        }
        capture("settings-\(step)-missing")
        dumpTree(settings, "settings-\(step)-missing-tree")
        XCTFail("Settings row '\(prefix)' not found")
    }

    /// Same route a person follows on the iPhone.
    func testAddKeyboardFromSettings() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        tapRow("General", in: settings, step: "1-general")
        tapRow("Keyboard", in: settings, step: "2-keyboard")
        tapRow("Keyboards", in: settings, step: "3-keyboards")
        let listed = settings.staticTexts
            .matching(NSPredicate(format: "label BEGINSWITH 'LiveBridge ES'")).firstMatch
        if listed.waitForExistence(timeout: 2) { return }
        tapRow("Add New Keyboard", in: settings, step: "4-add")
        tapRow("LiveBridge", in: settings, step: "5-livebridge")
        _ = settings.wait(for: .runningForeground, timeout: 2)
        capture("settings-6-added")
        dumpTree(settings, "settings-6-added-tree")
        settings.terminate()
    }

    // TEMP diagnostic: where does iOS agree to show the extension?
    private func probe(_ name: String, _ target: XCUIApplication, _ field: XCUIElement) {
        guard field.waitForExistence(timeout: 8) else { print("PROBE \(name): field missing"); return }
        if !field.isHittable { target.swipeUp() }
        field.tap()
        let key = target.descendants(matching: .any)["key_h"].firstMatch
        for round in 0..<4 {
            let shown = key.waitForExistence(timeout: 4)
            let globe = target.buttons
                .matching(NSPredicate(format: "label IN {'Next keyboard', 'Teclado siguiente'}")).firstMatch
            let next = globe.exists ? "\(globe.value ?? "-")" : "no globe"
            print("PROBE \(name) #\(round): livebridge=\(shown) next=\(next)")
            capture("probe-\(name)-\(round)")
            if shown || !globe.exists { return }
            globe.tap()
        }
    }

    func testProbe() {
        openTab("Pruebas")
        probe("next-to-password", app, element("sandbox_system_keyboard_textfield"))
        app.terminate()
        app.launchArguments = ["-hidePasswordField"]
        app.launch()
        openTab("Pruebas")
        probe("no-password", app, element("sandbox_system_keyboard_textfield"))
        app.terminate()
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        if !settings.searchFields.firstMatch.waitForExistence(timeout: 3) { settings.swipeDown() }
        probe("settings-search", settings, settings.searchFields.firstMatch)
        settings.terminate()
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
