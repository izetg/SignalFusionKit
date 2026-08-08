import Foundation

/// A coarse-grained risk classification produced by ``RiskEngine``.
///
/// Kept intentionally small (4 cases) so downstream code — UI, logging,
/// notification routing — can switch over it exhaustively without a
/// `default:` branch swallowing new cases silently.
public enum RiskLevel: String, Codable, CaseIterable, Sendable, Comparable {
    case normal
    case elevated
    case high
    case critical

    /// Ordinal used for `Comparable` — higher means more severe.
    private var ordinal: Int {
        switch self {
        case .normal: return 0
        case .elevated: return 1
        case .high: return 2
        case .critical: return 3
        }
    }

    public static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool {
        lhs.ordinal < rhs.ordinal
    }
}
