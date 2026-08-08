import XCTest
@testable import SignalFusionKit

final class MotionAnomalyDetectorTests: XCTestCase {
    private let config = MotionAnomalyConfig(
        sustainedThresholdG: 3.0,
        sustainedMinDuration: 0.5,
        deltaThresholdG: 2.5,
        deltaTimeWindow: 0.1,
        minimumSpeedMetersPerSecond: nil
    )

    func test_doesNotFire_onSingleSampleBelowThreshold() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)

        // Act
        let fired = detector.ingest(magnitudeG: 1.0, at: Date())

        // Assert
        XCTAssertFalse(fired)
    }

    func test_doesNotFire_whenSustainedThresholdMetButBelowMinDuration() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)
        let start = Date()

        // Act
        let firstFired = detector.ingest(magnitudeG: 4.0, at: start)
        let secondFired = detector.ingest(magnitudeG: 4.0, at: start.addingTimeInterval(0.2))

        // Assert
        XCTAssertFalse(firstFired)
        XCTAssertFalse(secondFired)
    }

    func test_fires_whenSustainedThresholdMetForMinDuration() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)
        let start = Date()

        // Act
        let firstFired = detector.ingest(magnitudeG: 4.0, at: start)
        let secondFired = detector.ingest(
            magnitudeG: 4.0,
            at: start.addingTimeInterval(config.sustainedMinDuration + 0.01)
        )

        // Assert
        XCTAssertFalse(firstFired)
        XCTAssertTrue(secondFired)
    }

    func test_resetsSustainedWindow_whenMagnitudeDropsBelowThreshold() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)
        let start = Date()

        // Act: threshold met, then dips below before min duration, then met again
        _ = detector.ingest(magnitudeG: 4.0, at: start)
        _ = detector.ingest(magnitudeG: 1.0, at: start.addingTimeInterval(0.2))
        let firedAfterDip = detector.ingest(
            magnitudeG: 4.0,
            at: start.addingTimeInterval(0.2 + config.sustainedMinDuration - 0.01)
        )

        // Assert: window restarted after the dip, so min duration hasn't elapsed yet
        XCTAssertFalse(firedAfterDip)
    }

    func test_fires_onSharpDelta_withinTimeWindow_evenBelowSustainedThreshold() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)
        let start = Date()

        // Act: instantaneous jump of 3.0g within the delta window, but never
        // sustained above sustainedThresholdG for sustainedMinDuration
        _ = detector.ingest(magnitudeG: 0.5, at: start)
        let fired = detector.ingest(
            magnitudeG: 3.5,
            at: start.addingTimeInterval(config.deltaTimeWindow - 0.01)
        )

        // Assert
        XCTAssertTrue(fired)
    }

    func test_doesNotFireOnDelta_whenOutsideTimeWindow() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)
        let start = Date()

        // Act
        _ = detector.ingest(magnitudeG: 0.5, at: start)
        let fired = detector.ingest(
            magnitudeG: 3.5,
            at: start.addingTimeInterval(config.deltaTimeWindow + 0.05)
        )

        // Assert
        XCTAssertFalse(fired)
    }

    func test_speedGate_suppressesDetection_belowMinimumSpeed() {
        // Arrange
        let gatedConfig = MotionAnomalyConfig(
            sustainedThresholdG: config.sustainedThresholdG,
            sustainedMinDuration: config.sustainedMinDuration,
            deltaThresholdG: config.deltaThresholdG,
            deltaTimeWindow: config.deltaTimeWindow,
            minimumSpeedMetersPerSecond: 2.0
        )
        let detector = MotionAnomalyDetector(config: gatedConfig)
        let start = Date()

        // Act: sharp delta, but speed is below the gate
        _ = detector.ingest(magnitudeG: 0.5, at: start, currentSpeedMetersPerSecond: 0.5)
        let fired = detector.ingest(
            magnitudeG: 3.5,
            at: start.addingTimeInterval(0.01),
            currentSpeedMetersPerSecond: 0.5
        )

        // Assert
        XCTAssertFalse(fired)
    }

    func test_speedGate_allowsDetection_atOrAboveMinimumSpeed() {
        // Arrange
        let gatedConfig = MotionAnomalyConfig(
            sustainedThresholdG: config.sustainedThresholdG,
            sustainedMinDuration: config.sustainedMinDuration,
            deltaThresholdG: config.deltaThresholdG,
            deltaTimeWindow: config.deltaTimeWindow,
            minimumSpeedMetersPerSecond: 2.0
        )
        let detector = MotionAnomalyDetector(config: gatedConfig)
        let start = Date()

        // Act
        _ = detector.ingest(magnitudeG: 0.5, at: start, currentSpeedMetersPerSecond: 3.0)
        let fired = detector.ingest(
            magnitudeG: 3.5,
            at: start.addingTimeInterval(0.01),
            currentSpeedMetersPerSecond: 3.0
        )

        // Assert
        XCTAssertTrue(fired)
    }

    func test_reset_allowsDetectorToFireAgain() {
        // Arrange
        let detector = MotionAnomalyDetector(config: config)
        let start = Date()
        _ = detector.ingest(magnitudeG: 0.5, at: start)
        _ = detector.ingest(magnitudeG: 3.5, at: start.addingTimeInterval(0.01))
        detector.reset()

        // Act: same sharp delta pattern again, from a clean state
        _ = detector.ingest(magnitudeG: 0.5, at: start.addingTimeInterval(10))
        let firedAgain = detector.ingest(magnitudeG: 3.5, at: start.addingTimeInterval(10.01))

        // Assert
        XCTAssertTrue(firedAgain)
    }
}
