import Foundation

/// A point-in-time bundle of the signals ``RiskEngine`` reasons about.
///
/// All physiological fields are optional because a real watch session
/// rarely has every sensor reporting at once (HealthKit samples arrive
/// on independent, asynchronous cadences). ``RiskEngine`` is written to
/// degrade gracefully when a field is `nil` rather than requiring a
/// synthetic default.
public struct SignalSnapshot: Codable, Sendable, Equatable {
    /// Blood oxygen saturation, percent (0–100). `nil` if no recent sample.
    public var oxygenSaturation: Double?

    /// Heart rate variability (SDNN), milliseconds. `nil` if no recent sample.
    public var heartRateVariability: Double?

    /// True if a fall was reported by the platform's fall-detection API
    /// (e.g. `CMFallDetectionManager`) since the last snapshot.
    public var fallDetected: Bool

    /// True if ``MotionAnomalyDetector`` flagged a sudden-impact pattern
    /// since the last snapshot.
    public var motionAnomalyDetected: Bool

    public var timestamp: Date

    public init(
        oxygenSaturation: Double? = nil,
        heartRateVariability: Double? = nil,
        fallDetected: Bool = false,
        motionAnomalyDetected: Bool = false,
        timestamp: Date = Date()
    ) {
        self.oxygenSaturation = oxygenSaturation
        self.heartRateVariability = heartRateVariability
        self.fallDetected = fallDetected
        self.motionAnomalyDetected = motionAnomalyDetected
        self.timestamp = timestamp
    }
}
