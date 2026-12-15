import Foundation

/// Thread-safe, strictly bounded O(1) Least-Recently-Used cache backed by a doubly-linked list and hash map.
/// Designed to stay well within the < 35 MB iOS keyboard extension Jetsam ceiling.
public final class LRUCache<Key: Hashable, Value>: @unchecked Sendable {
    private final class Node {
        let key: Key
        var value: Value
        weak var prev: Node?
        var next: Node?

        init(key: Key, value: Value) {
            self.key = key
            self.value = value
        }
    }

    public let capacity: Int
    private let lock = NSLock()
    private var storage: [Key: Node]
    private var head: Node?
    private var tail: Node?

    public init(capacity: Int = 64) {
        let clamped = max(1, capacity)
        self.capacity = clamped
        self.storage = Dictionary(minimumCapacity: min(clamped, 64))
    }

    public var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return storage.count
    }

    public func value(forKey key: Key) -> Value? {
        lock.lock()
        defer { lock.unlock() }

        guard let node = storage[key] else {
            return nil
        }
        moveToHead(node)
        return node.value
    }

    public func setValue(_ value: Value, forKey key: Key) {
        lock.lock()
        defer { lock.unlock() }

        if let existing = storage[key] {
            existing.value = value
            moveToHead(existing)
            return
        }

        let newNode = Node(key: key, value: value)
        storage[key] = newNode
        insertAtHead(newNode)

        if storage.count > capacity {
            evictLeastRecentlyUsed()
        }
    }

    @discardableResult
    public func removeValue(forKey key: Key) -> Value? {
        lock.lock()
        defer { lock.unlock() }

        guard let node = storage.removeValue(forKey: key) else {
            return nil
        }
        detach(node)
        return node.value
    }

    public func removeAll() {
        lock.lock()
        defer { lock.unlock() }

        var current = head
        while let node = current {
            let next = node.next
            node.prev = nil
            node.next = nil
            current = next
        }
        head = nil
        tail = nil
        storage.removeAll(keepingCapacity: false)
    }

    // MARK: - Doubly-Linked List Primitives (Caller Holds Lock)

    private func insertAtHead(_ node: Node) {
        node.prev = nil
        node.next = head
        head?.prev = node
        head = node
        if tail == nil {
            tail = node
        }
    }

    private func detach(_ node: Node) {
        let prev = node.prev
        let next = node.next

        if let prev {
            prev.next = next
        } else {
            head = next
        }

        if let next {
            next.prev = prev
        } else {
            tail = prev
        }

        node.prev = nil
        node.next = nil
    }

    private func moveToHead(_ node: Node) {
        guard head !== node else { return }
        detach(node)
        insertAtHead(node)
    }

    private func evictLeastRecentlyUsed() {
        guard let oldest = tail else { return }
        storage.removeValue(forKey: oldest.key)
        detach(oldest)
    }
}
