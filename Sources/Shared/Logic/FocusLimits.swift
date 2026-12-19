import Foundation

/// DeviceActivity neumí monitorovat interval kratší než 15 minut.
enum FocusLimits {
    static let minimumMinutes = 15
    static let maximumMinutes = 180

    static func clamped(_ minutes: Int) -> Int {
        min(max(minutes, minimumMinutes), maximumMinutes)
    }
}
