import SwiftUI

/// Spacing, sizing, and corner radius metrics following Aevora's 4 pt base unit.
enum AevoraSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 48
}

enum AevoraRadius {
    static let field: CGFloat = 8
    static let compact: CGFloat = 12
    static let card: CGFloat = 16
    static let prominentCard: CGFloat = 20
}

enum AevoraPlatformMetrics {
    /// Minimum interactive touch target on iOS/iPadOS (`44 pt`), comfortable compact target on macOS (`34 pt`).
    static var minControlHeight: CGFloat {
        #if os(macOS)
        34
        #else
        44
        #endif
    }

    static var prominentControlHeight: CGFloat {
        #if os(macOS)
        38
        #else
        48
        #endif
    }

    static var minimumHitTarget: CGFloat {
        #if os(macOS)
        32
        #else
        44
        #endif
    }

    static var contentHorizontalMargin: CGFloat {
        #if os(macOS)
        AevoraSpacing.lg
        #else
        AevoraSpacing.md
        #endif
    }

    static var cardPadding: CGFloat {
        #if os(macOS)
        AevoraSpacing.md
        #else
        18
        #endif
    }
}

enum AevoraMotion {
    static func stateTransition(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .snappy(duration: 0.2)
    }

    static func selectionTransition(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .snappy(duration: 0.18)
    }

    static func progressTransition(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.25)
    }
}

extension FocusSemanticTone {
    var role: AevoraSemanticRole {
        switch self {
        case .focus:
            return .focus
        case .recovery:
            return .recovery
        case .attention:
            return .attention
        }
    }
}

extension FocusPresentation {
    var semanticRole: AevoraSemanticRole {
        semanticTone.role
    }
}
