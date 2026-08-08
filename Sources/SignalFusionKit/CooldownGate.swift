import Foundation

/// A simple time-window debouncer: after firing, refuses to fire again
/// until `window` has elapsed.
///
/// Extracted as its own type because both a raw ``MotionAnomalyDetector``
/// (re-triggering on the same sustained event) and any higher-level
/// "don't re-alert the user every few seconds" logic need the same
/// pattern. No default window is provided on purpose — how long an
/// alert should stay suppressed is a product decision, not a library one.
public final class CooldownGate: @unchecked Sendable {
    private let window: TimeInterval
    private var lastFired: Date?
    private let lock = NSLock()

    public init(window: TimeInterval) {
        self.window = window
    }

    /// Returns `true` (and records `timestamp`) if `window` has elapsed
    /// since the last successful call; otherwise returns `false` and
    /// leaves internal state untouched.
    @discardableResult
    public func attempt(at timestamp: Date = Date()) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        if let last = lastFired, timestamp.timeIntervalSince(last) < window {
            return false
        }
        lastFired = timestamp
        return true
    }

    public func reset() {
        lock.lock()
        defer { lock.unlock() }
        lastFired = nil
    }
}
