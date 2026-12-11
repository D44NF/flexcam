import SwiftUI

/// A dark competition stage with warm stage-light gold as the only accent.
enum Theme {
    static let stage = Color(red: 0.047, green: 0.043, blue: 0.051)
    static let bar = Color(red: 0.086, green: 0.082, blue: 0.094)
    static let tile = Color(white: 0.07)
    static let gold = Color(red: 1.0, green: 0.74, blue: 0.30)
    /// Flexed muscles on the mannequin, like the red of an anatomy chart.
    static let flex = Color(red: 0.93, green: 0.26, blue: 0.21)
    static let hairline = Color.white.opacity(0.08)

    /// Condensed heavy type for pose names and the countdown.
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy).width(.condensed)
    }
}
