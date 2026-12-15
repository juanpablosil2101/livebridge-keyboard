import XCTest
import LiveBridgeCore

final class LiveBridgeCoreSmokeTests: XCTestCase {
    func testMemoryBudgetConstant() {
        XCTAssertEqual(MemoryFootprintMonitor.keyboardExtensionBudgetMB, 35.0)
        XCTAssertTrue(MemoryFootprintMonitor.isWithinKeyboardBudget())
    }
}
