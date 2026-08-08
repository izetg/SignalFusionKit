import Foundation

/// Tunable thresholds for ``RiskEngine``.
///
/// - Important: The default values below (``example``) are **illustrative
///   placeholders**, not clinically validated or production-tuned numbers.
///   Real thresholds depend on your sensor hardware, your population, and
///   ideally domain-expert review. Treat this type as the seam where your
///   own calibration plugs in — not as advice on what the numbers should be.
public struct RiskEngineConfig: Sendable, Equatable {
    /// SpO2 below this is treated as `.critical` regardless of other signals.
    public var criticalOxygenSaturation: Double

    /// SpO2 below this (but at/above ``criticalOxygenSaturation``) is `.high`.
    public var lowOxygenSaturation: Double

    /// SpO2 below this (but at/above ``lowOxygenSaturation``) is `.elevated`.
    public var watchOxygenSaturation: Double

    /// HRV (SDNN, ms) below this is treated as `.high`.
    public var lowHeartRateVariability: Double

    /// Maps each ``RiskLevel`` to a continuous 0...1 score, for callers that
    /// want a scalar (e.g. to drive a progress indicator) instead of the enum.
    public var scoreByLevel: [RiskLevel: Double]

    public init(
        criticalOxygenSaturation: Double,
        lowOxygenSaturation: Double,
        watchOxygenSaturation: Double,
        lowHeartRateVariability: Double,
        scoreByLevel: [RiskLevel: Double]
    ) {
        self.criticalOxygenSaturation = criticalOxygenSaturation
        self.lowOxygenSaturation = lowOxygenSaturation
        self.watchOxygenSaturation = watchOxygenSaturation
        self.lowHeartRateVariability = lowHeartRateVariability
        self.scoreByLevel = scoreByLevel
    }

    /// Illustrative starting point, loosely based on published clinical
    /// reference ranges for resting SpO2/HRV — **not** tuned for any
    /// specific product. Replace before shipping.
    public static let example = RiskEngineConfig(
        criticalOxygenSaturation: 92,
        lowOxygenSaturation: 95,
        watchOxygenSaturation: 97,
        lowHeartRateVariability: 25,
        scoreByLevel: [
            .normal: 0.1,
            .elevated: 0.3,
            .high: 0.6,
            .critical: 0.9,
        ]
    )
}
