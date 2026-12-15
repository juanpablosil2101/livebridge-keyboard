import XCTest

final class LiveBridgeUISmokeTests: XCTestCase {
    func testLaunchHostApp() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }
}
