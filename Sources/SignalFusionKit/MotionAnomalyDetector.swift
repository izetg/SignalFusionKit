import Foundation

/// Tunable thresholds for ``MotionAnomalyDetector``.
///
/// - Important: these defaults (``example``) are round, illustrative
///   numbers — not a tuned crash/impact model. A real detector needs
///   real-world recording + tuning against your target hardware and
///   false-positive tolerance; don't ship these as-is.
public struct MotionAnomalyConfig: Sendable, Equatable {
    /// Sustained acceleration magnitude (in g) above which a countdown starts.
    public var sustainedThresholdG: Double

    /// How long ``sustainedThresholdG`` must be exceeded continuously before
    /// it counts as an anomaly (filters out brief bumps).
    public var sustainedMinDuration: TimeInterval

    /// A magnitude jump of at least this much (in g) within
    /// ``deltaTimeWindow`` is treated as an instant anomaly, independent of
    /// the sustained check — catches sharp single-frame impacts a duration
    /// gate would otherwise smooth over.
    public var deltaThresholdG: Double

    public var deltaTimeWindow: TimeInterval

    /// Optional gate: ignore readings while speed is below this value.
    /// Useful for filtering out anomalies detected while stationary/walking
    /// when the use case is specifically about e.g. vehicle motion. `nil`
    /// disables the gate.
    public var minimumSpeedMetersPerSecond: Double?

    public init(
        sustainedThresholdG: Double,
        sustainedMinDuration: TimeInterval,
        deltaThresholdG: Double,
        deltaTimeWindow: TimeInterval,
        minimumSpeedMetersPerSecond: Double? = nil
    ) {
        self.sustainedThresholdG = sustainedThresholdG
        self.sustainedMinDuration = sustainedMinDuration
        self.deltaThresholdG = deltaThresholdG
        self.deltaTimeWindow = deltaTimeWindow
        self.minimumSpeedMetersPerSecond = minimumSpeedMetersPerSecond
    }

    /// Illustrative starting point — see the type-level warning above.
    public static let example = MotionAnomalyConfig(
        sustainedThresholdG: 3.0,
        sustainedMinDuration: 0.5,
        deltaThresholdG: 2.5,
        deltaTimeWindow: 0.1,
        minimumSpeedMetersPerSecond: nil
    )
}

/// Detects sudden-impact motion patterns from a stream of accelerometer
/// magnitude samples, using two independent checks:
///
/// 1. **Sustained**: magnitude stays above threshold for a minimum duration
///    (catches gradual/rolling events, filters single-frame noise).
/// 2. **Delta**: magnitude jumps sharply within a short time window
///    (catches instantaneous impacts a duration gate would smooth over).
///
/// Deliberately has zero dependency on `CoreMotion` or `CoreLocation` —
/// it operates on plain `Double`/`Date` values you feed it — so it's
/// unit-testable on any platform and reusable outside watchOS if you
/// have another accelerometer source. Wire it to a real sensor with a
/// thin adapter (see the package README).
///
/// Not thread-safe: feed samples from a single, serial queue.
public final class MotionAnomalyDetector {
    private let config: MotionAnomalyConfig
    private var sustainedStart: Date?
    private var previous: (magnitudeG: Double, at: Date)?

    public init(config: MotionAnomalyConfig) {
        self.config = config
    }

    /// Feed one accelerometer magnitude sample (in g, i.e. already divided
    /// by standard gravity) at a point in time.
    ///
    /// - Returns: `true` exactly on the sample where an anomaly is newly
    ///   detected. Call ``reset()`` afterward if you want the detector to
    ///   be able to fire again (e.g. after a cooldown window — see
    ///   ``CooldownGate``).
    @discardableResult
    public func ingest(
        magnitudeG: Double,
        at timestamp: Date,
        currentSpeedMetersPerSecond: Double? = nil
    ) -> Bool {
        if let gate = config.minimumSpeedMetersPerSecond,
           let speed = currentSpeedMetersPerSecond,
           speed < gate {
            previous = (magnitudeG, timestamp)
            sustainedStart = nil
            return false
        }

        if let prev = previous,
           timestamp.timeIntervalSince(prev.at) <= config.deltaTimeWindow,
           abs(magnitudeG - prev.magnitudeG) >= config.deltaThresholdG {
            previous = (magnitudeG, timestamp)
            sustainedStart = nil
            return true
        }
        previous = (magnitudeG, timestamp)

        guard magnitudeG >= config.sustainedThresholdG else {
            sustainedStart = nil
            return false
        }

        guard let start = sustainedStart else {
            sustainedStart = timestamp
            return false
        }

        guard timestamp.timeIntervalSince(start) >= config.sustainedMinDuration else {
            return false
        }

        sustainedStart = nil
        return true
    }

    /// Clears internal state (sustained-window start, last sample). Call
    /// this after handling a detected anomaly so the detector can evaluate
    /// fresh samples cleanly.
    public func reset() {
        sustainedStart = nil
        previous = nil
    }
}
