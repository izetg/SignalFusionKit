import XCTest
@testable import SignalFusionKit

final class RiskEngineTests: XCTestCase {
    private let config = RiskEngineConfig.example

    func test_returnsNormal_whenAllSignalsAreCalm() {
        // Arrange
        let snapshot = SignalSnapshot(oxygenSaturation: 99, heartRateVariability: 60)

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .normal)
    }

    func test_returnsCritical_whenMotionAnomalyDetected_regardlessOfVitals() {
        // Arrange
        let snapshot = SignalSnapshot(
            oxygenSaturation: 99,
            heartRateVariability: 60,
            motionAnomalyDetected: true
        )

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .critical)
    }

    func test_returnsCritical_whenFallDetected_regardlessOfVitals() {
        // Arrange
        let snapshot = SignalSnapshot(
            oxygenSaturation: 99,
            heartRateVariability: 60,
            fallDetected: true
        )

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .critical)
    }

    func test_returnsCritical_whenOxygenSaturationBelowCriticalThreshold() {
        // Arrange
        let snapshot = SignalSnapshot(
            oxygenSaturation: config.criticalOxygenSaturation - 1
        )

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .critical)
    }

    func test_returnsHigh_whenOxygenSaturationBelowLowThreshold_butAboveCritical() {
        // Arrange
        let snapshot = SignalSnapshot(
            oxygenSaturation: config.lowOxygenSaturation - 1
        )

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .high)
    }

    func test_returnsHigh_whenHeartRateVariabilityBelowThreshold() {
        // Arrange
        let snapshot = SignalSnapshot(
            oxygenSaturation: 99,
            heartRateVariability: config.lowHeartRateVariability - 1
        )

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .high)
    }

    func test_returnsElevated_whenOxygenSaturationBelowWatchThreshold_butAboveLow() {
        // Arrange
        let snapshot = SignalSnapshot(
            oxygenSaturation: config.watchOxygenSaturation - 1,
            heartRateVariability: 60
        )

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .elevated)
    }

    func test_returnsNormal_whenAllVitalsAreNil() {
        // Arrange
        let snapshot = SignalSnapshot()

        // Act
        let result = RiskEngine.evaluate(snapshot, config: config)

        // Assert
        XCTAssertEqual(result.level, .normal)
    }

    func test_scoreMatchesConfiguredValue_forEachLevel() {
        for level in RiskLevel.allCases {
            // Arrange
            var customConfig = config
            customConfig.scoreByLevel[level] = 0.42

            let snapshot: SignalSnapshot
            switch level {
            case .normal:
                snapshot = SignalSnapshot(oxygenSaturation: 99, heartRateVariability: 60)
            case .elevated:
                snapshot = SignalSnapshot(oxygenSaturation: customConfig.watchOxygenSaturation - 1, heartRateVariability: 60)
            case .high:
                snapshot = SignalSnapshot(oxygenSaturation: customConfig.lowOxygenSaturation - 1)
            case .critical:
                snapshot = SignalSnapshot(fallDetected: true)
            }

            // Act
            let result = RiskEngine.evaluate(snapshot, config: customConfig)

            // Assert
            XCTAssertEqual(result.score, 0.42, "score mismatch for level \(level)")
        }
    }

    func test_riskLevelOrdering_isMonotonicallyIncreasingInSeverity() {
        XCTAssertLessThan(RiskLevel.normal, .elevated)
        XCTAssertLessThan(RiskLevel.elevated, .high)
        XCTAssertLessThan(RiskLevel.high, .critical)
    }
}
