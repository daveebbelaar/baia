import SwiftUI

/// The spacing scale. Every padding, spacing, and size sits on a 4 pt grid.
/// `tools/grid-lint.sh` flags numbers that are not on it.
enum Space {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let section: CGFloat = 32
    /// Screen margins, the same as a system List's inset.
    static let margin: CGFloat = 16
    /// The smallest tap target Apple allows.
    static let hitTarget: CGFloat = 44
}
