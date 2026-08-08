import Foundation

/// The result of evaluating a ``SignalSnapshot`` against a ``RiskEngineConfig``.
public struct RiskAssessment: Sendable, Equatable {
    public let level: RiskLevel
    public let score: Double
    public let timestamp: Date
}

/// Combines multiple independent signals (vitals, fall detection, motion
/// anomalies) into a single ``RiskLevel``.
///
/// This is a pure function over its inputs — no I/O, no stored state, no
/// singletons — specifically so it can be unit tested without HealthKit,
/// CoreMotion, or a physical Watch. The adapters that *do* talk to those
/// frameworks (see the package README) should stay thin and push their
/// output through here rather than embedding this decision logic themselves.
public enum RiskEngine {
    /// Rule order matters: the most specific/severe signal wins. This
    /// mirrors how most wearable safety features are actually built —
    /// a cascade of overrides, not a weighted formula — because a single
    /// unambiguous signal (a detected fall) shouldn't be diluted by
    /// averaging it against calm vitals.
    public static func evaluate(
        _ snapshot: SignalSnapshot,
        config: RiskEngineConfig
    ) -> RiskAssessment {
        let level = deriveLevel(snapshot, config: config)
        let score = config.scoreByLevel[level] ?? 0
        return RiskAssessment(level: level, score: score, timestamp: snapshot.timestamp)
    }

    private static func deriveLevel(
        _ snapshot: SignalSnapshot,
        config: RiskEngineConfig
    ) -> RiskLevel {
        if snapshot.motionAnomalyDetected { return .critical }
        if snapshot.fallDetected { return .critical }

        if let spo2 = snapshot.oxygenSaturation {
            if spo2 < config.criticalOxygenSaturation { return .critical }
            if spo2 < config.lowOxygenSaturation { return .high }
        }

        if let hrv = snapshot.heartRateVariability, hrv < config.lowHeartRateVariability {
            return .high
        }

        if let spo2 = snapshot.oxygenSaturation, spo2 < config.watchOxygenSaturation {
            return .elevated
        }

        return .normal
    }
}
