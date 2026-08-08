#if canImport(HealthKit) && canImport(CoreMotion)
import Foundation
import HealthKit
import CoreMotion

/// Reference glue showing how to feed real sensor data into
/// ``RiskEngine`` and ``MotionAnomalyDetector`` from HealthKit and
/// CoreMotion. This is intentionally thin: all the actual decision logic
/// lives in the two pure types above, which is what's unit tested.
///
/// - Note: This adapter is **not** covered by this package's test suite —
///   HealthKit and CoreMotion require a real device/simulator entitlement
///   that isn't available in a headless `swift test` run. Verify it in
///   Xcode on a Watch target before relying on it. Treat it as a worked
///   example to adapt, not a drop-in production component.
@MainActor
public final class WatchKitAdapter: NSObject, ObservableObject {
    private let store = HKHealthStore()
    private let motionManager = CMMotionManager()
    private let detector: MotionAnomalyDetector
    private let riskConfig: RiskEngineConfig

    @Published public private(set) var latest: RiskAssessment?

    private var oxygenSaturation: Double?
    private var heartRateVariability: Double?
    private var fallDetected = false

    public init(
        riskConfig: RiskEngineConfig = .example,
        motionConfig: MotionAnomalyConfig = .example
    ) {
        self.riskConfig = riskConfig
        self.detector = MotionAnomalyDetector(config: motionConfig)
        super.init()
    }

    /// Requests HealthKit read authorization and starts observing the
    /// signals ``RiskEngine`` uses. Call once, e.g. from your Watch app's
    /// launch path.
    public func start() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let types: Set<HKObjectType> = [
            HKQuantityType(.oxygenSaturation),
            HKQuantityType(.heartRateVariabilitySDNN),
        ]
        try? await store.requestAuthorization(toShare: [], read: types)

        startAccelerometer()
    }

    private func startAccelerometer() {
        guard motionManager.isAccelerometerAvailable else { return }
        motionManager.accelerometerUpdateInterval = 1.0 / 20.0 // 20 Hz — adjust for your battery budget
        motionManager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data = data else { return }
            let a = data.acceleration
            let magnitude = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
            let anomaly = self.detector.ingest(magnitudeG: magnitude, at: Date())
            if anomaly {
                self.detector.reset()
                self.publish(motionAnomaly: true)
            }
        }
    }

    private func publish(motionAnomaly: Bool) {
        let snapshot = SignalSnapshot(
            oxygenSaturation: oxygenSaturation,
            heartRateVariability: heartRateVariability,
            fallDetected: fallDetected,
            motionAnomalyDetected: motionAnomaly,
            timestamp: Date()
        )
        latest = RiskEngine.evaluate(snapshot, config: riskConfig)
    }
}
#endif
