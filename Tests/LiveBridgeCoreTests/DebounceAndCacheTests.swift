import XCTest
import LiveBridgeCore

final class DebounceAndCacheTests: XCTestCase {

    func testLRUCacheEvictsLeastRecentlyUsedEntryAtCapacity() {
        let cache = LRUCache<String, Int>(capacity: 3)
        cache.setValue(1, forKey: "a")
        cache.setValue(2, forKey: "b")
        cache.setValue(3, forKey: "c")
        XCTAssertEqual(cache.count, 3)

        // Touch "a" so "b" becomes the least-recently-used entry
        XCTAssertEqual(cache.value(forKey: "a"), 1)

        // Inserting "d" must evict "b"
        cache.setValue(4, forKey: "d")
        XCTAssertEqual(cache.count, 3)
        XCTAssertNil(cache.value(forKey: "b"))
        XCTAssertEqual(cache.value(forKey: "a"), 1)
        XCTAssertEqual(cache.value(forKey: "c"), 3)
        XCTAssertEqual(cache.value(forKey: "d"), 4)

        cache.removeAll()
        XCTAssertEqual(cache.count, 0)
        XCTAssertNil(cache.value(forKey: "a"))
    }

    func testLRUCacheConcurrentAccessSafety() async {
        let cache = LRUCache<Int, String>(capacity: 64)
        await withTaskGroup(of: Void.self) { group in
            for worker in 0..<16 {
                group.addTask {
                    for step in 0..<100 {
                        let key = (worker * 13 + step) % 90
                        cache.setValue("val-\(key)", forKey: key)
                        _ = cache.value(forKey: key)
                    }
                }
            }
        }
        XCTAssertLessThanOrEqual(cache.count, 64)
        cache.removeAll()
        XCTAssertEqual(cache.count, 0)
    }

    @MainActor
    func testDebounceControllerCancelsStaleKeystrokesSoOnlyLastFires() async throws {
        let debouncer = DebounceController(defaultDelayNanoseconds: 60_000_000)
        var executedInputs: [String] = []

        for stroke in ["r", "re", "reu", "reun", "reunion"] {
            debouncer.schedule(delayMs: 50) {
                executedInputs.append(stroke)
            }
            try await Task.sleep(nanoseconds: 10_000_000)
        }

        // Wait enough time for the final 50ms debounce window to fire
        try await Task.sleep(nanoseconds: 120_000_000)

        XCTAssertEqual(executedInputs, ["reunion"])
        XCTAssertFalse(debouncer.isPending)
    }

    @MainActor
    func testDebounceControllerExplicitCancelPreventsExecution() async throws {
        let debouncer = DebounceController()
        var didRun = false

        debouncer.schedule(delayMs: 60) {
            didRun = true
        }
        XCTAssertTrue(debouncer.isPending)

        debouncer.cancel()
        XCTAssertFalse(debouncer.isPending)

        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertFalse(didRun)
    }
}
