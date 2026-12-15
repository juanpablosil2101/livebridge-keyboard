import Foundation

/// Cooperative keystroke debouncer on MainActor that cancels stale translation tasks before scheduling a new one.
@MainActor
public final class DebounceController {
    public let defaultDelayNanoseconds: UInt64
    private var pendingTask: Task<Void, Never>?

    public init(defaultDelayNanoseconds: UInt64 = 350_000_000) {
        self.defaultDelayNanoseconds = defaultDelayNanoseconds
    }

    public var isPending: Bool {
        pendingTask != nil
    }

    /// Schedules an async MainActor action after `delayMs` milliseconds (or `defaultDelayNanoseconds` when omitted),
    /// cancelling any previously scheduled work immediately.
    public func schedule(
        delayMs: Int? = nil,
        action: @escaping @MainActor () async -> Void
    ) {
        pendingTask?.cancel()

        let delayNs: UInt64
        if let delayMs {
            delayNs = UInt64(max(0, delayMs)) * 1_000_000
        } else {
            delayNs = defaultDelayNanoseconds
        }

        pendingTask = Task { @MainActor [weak self] in
            if delayNs > 0 {
                do {
                    try await Task.sleep(nanoseconds: delayNs)
                } catch {
                    return
                }
            }
            guard !Task.isCancelled else { return }
            await action()
            if !Task.isCancelled {
                self?.pendingTask = nil
            }
        }
    }

    public func cancel() {
        pendingTask?.cancel()
        pendingTask = nil
    }
}
