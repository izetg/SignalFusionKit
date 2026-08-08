import XCTest
@testable import SignalFusionKit

final class CooldownGateTests: XCTestCase {
    func test_firstAttempt_alwaysSucceeds() {
        // Arrange
        let gate = CooldownGate(window: 60)

        // Act
        let result = gate.attempt(at: Date())

        // Assert
        XCTAssertTrue(result)
    }

    func test_secondAttempt_withinWindow_fails() {
        // Arrange
        let gate = CooldownGate(window: 60)
        let start = Date()

        // Act
        let first = gate.attempt(at: start)
        let second = gate.attempt(at: start.addingTimeInterval(30))

        // Assert
        XCTAssertTrue(first)
        XCTAssertFalse(second)
    }

    func test_secondAttempt_afterWindowElapses_succeeds() {
        // Arrange
        let gate = CooldownGate(window: 60)
        let start = Date()

        // Act
        let first = gate.attempt(at: start)
        let second = gate.attempt(at: start.addingTimeInterval(60.01))

        // Assert
        XCTAssertTrue(first)
        XCTAssertTrue(second)
    }

    func test_reset_allowsImmediateAttemptRegardlessOfWindow() {
        // Arrange
        let gate = CooldownGate(window: 60)
        let start = Date()
        _ = gate.attempt(at: start)

        // Act
        gate.reset()
        let result = gate.attempt(at: start.addingTimeInterval(1))

        // Assert
        XCTAssertTrue(result)
    }
}
