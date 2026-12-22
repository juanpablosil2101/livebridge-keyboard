import XCTest

/// XCUITests for LiveBridgeApp on the iPhone 14 simulator (390x844 pt).
/// Covers onboarding, smart bar position, live typing/translation, isSecureTextEntry lock,
/// Normal / Slow (0.6x) audio controls and the < 35 MB memory telemetry.
final class LiveBridgeUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    private func openTab(_ label: String) {
        let tab = app.tabBars.buttons[label]
        XCTAssertTrue(tab.waitForExistence(timeout: 8), "Tab \(label) missing")
        tab.tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    func testLaunchFitsIPhone14Viewport() {
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        let frame = app.windows.firstMatch.frame
        XCTAssertEqual(frame.width, 390, accuracy: 1, "Expected iPhone 14 width 390 pt")
        XCTAssertEqual(frame.height, 844, accuracy: 1, "Expected iPhone 14 height 844 pt")
    }

    func testOnboardingFlowAndCompletionToggle() {
        openTab("Guía")
        XCTAssertTrue(element("onboarding_keyboard_status_badge").waitForExistence(timeout: 5))
        XCTAssertTrue(element("onboarding_open_settings_button").exists)

        let complete = element("onboarding_complete_button")
        if !complete.isHittable { app.swipeUp() }
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        complete.tap()
        complete.tap() // restore state for idempotent reruns
    }

    /// The XCUITest runner adds ~3.5 MB to the app, so the < 35 MB check runs without it
    /// in step 7 of `mac_qa_pipeline.sh`.
    func testMemoryBadgeShowsReading() {
        openTab("Guía")
        let badge = element("onboarding_ram_badge")
        XCTAssertTrue(badge.waitForExistence(timeout: 5))
        let value = Double(badge.label.filter { "0123456789.".contains($0) }) ?? 0
        XCTAssertGreaterThan(value, 0, "Unexpected reading: \(badge.label)")
    }

    func testSmartBarPositionToggleFromSettingsAndSandbox() {
        openTab("Ajustes")
        let picker = element("settings_bar_position_picker")
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        app.buttons["Abajo del teclado"].tap()

        openTab("Pruebas")
        let badge = element("sandbox_bar_position_badge")
        XCTAssertTrue(badge.waitForExistence(timeout: 5))
        XCTAssertEqual(badge.label, "Barra: Abajo")

        element("sandbox_flip_position_button").tap()
        XCTAssertEqual(badge.label, "Barra: Arriba")
    }

    func testLiveTypingProducesEnglishTranslation() {
        openTab("Pruebas")
        let field = element("sandbox_spanish_textfield")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("por si acaso")

        let output = element("sandbox_translated_text")
        let predicate = NSPredicate(format: "label CONTAINS[c] 'just in case'")
        expectation(for: predicate, evaluatedWith: output)
        waitForExpectations(timeout: 4)

        XCTAssertTrue(element("sandbox_suggestion_chip_0").exists, "Expected 3-5 contextual chips")
        XCTAssertTrue(element("sandbox_suggestion_chip_2").exists)

        element("sandbox_inspector_button").tap()
        XCTAssertTrue(element("sandbox_inspector_card").waitForExistence(timeout: 3))
    }

    func testNormalAndSlowAudioControlsAreTappable() {
        openTab("Pruebas")
        let normal = element("sandbox_speak_normal_button")
        let slow = element("sandbox_speak_slow_button")
        XCTAssertTrue(normal.waitForExistence(timeout: 5))
        normal.tap()
        slow.tap()

        openTab("Ajustes")
        XCTAssertTrue(element("settings_test_normal_audio").waitForExistence(timeout: 5))
        element("settings_test_normal_audio").tap()
        element("settings_test_slow_audio").tap()
        XCTAssertTrue(element("settings_normal_rate_slider").exists)
        XCTAssertTrue(element("settings_slow_rate_slider").exists)
    }

    func testSecureFieldLocksTranslation() {
        openTab("Pruebas")
        let field = element("sandbox_spanish_textfield")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("necesito ayuda")

        let toggle = element("sandbox_simulate_secure_toggle")
        if !toggle.isHittable { app.swipeUp() }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()

        app.swipeDown()
        let output = element("sandbox_translated_text")
        XCTAssertTrue(output.waitForExistence(timeout: 3))
        XCTAssertTrue(output.label.contains("Campo seguro protegido"))
        XCTAssertFalse(element("sandbox_suggestion_chip_0").exists, "Suggestions must be purged")
        XCTAssertTrue(element("sandbox_secure_purge_note").exists)
    }
}
