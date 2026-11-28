import SwiftUI

/// Adaptive Light & Dark automotive color palette that preserves the exact sleek cockpit layout in both modes.
struct AppTheme {
    let scheme: ColorScheme

    var isDark: Bool { scheme == .dark }

    /// Main screen canvas
    var background: Color {
        isDark
            ? Color(red: 0.04, green: 0.05, blue: 0.07)
            : Color(red: 0.94, green: 0.96, blue: 0.98)
    }

    /// Primary card fill
    var cardFill: Color {
        isDark
            ? Color(red: 0.09, green: 0.11, blue: 0.15)
            : Color.white
    }

    /// Subtle card border
    var cardStroke: Color {
        isDark
            ? Color.white.opacity(0.07)
            : Color.black.opacity(0.07)
    }

    /// Soft card shadow in Light Mode for clean depth
    var cardShadow: Color {
        isDark ? Color.clear : Color.black.opacity(0.05)
    }

    /// Inner pill / sub-card / track fill
    var subtleSurface: Color {
        isDark
            ? Color.white.opacity(0.07)
            : Color(red: 0.91, green: 0.94, blue: 0.97)
    }

    /// Progress bar / gauge empty track
    var track: Color {
        isDark
            ? Color.white.opacity(0.10)
            : Color.black.opacity(0.09)
    }

    /// Primary numeric & headline ink
    var primaryText: Color {
        isDark ? .white : Color(red: 0.08, green: 0.11, blue: 0.16)
    }

    /// Signature cockpit cyan (deeper teal-cyan in Light Mode for daylight contrast)
    var cyan: Color {
        isDark ? .cyan : Color(red: 0.00, green: 0.54, blue: 0.72)
    }

    /// Signature economy emerald/mint (richer emerald in Light Mode)
    var mint: Color {
        isDark ? .mint : Color(red: 0.04, green: 0.60, blue: 0.44)
    }

    /// Gear 3 / caution amber-yellow (readable on white cards)
    var amber: Color {
        isDark ? .yellow : Color(red: 0.78, green: 0.52, blue: 0.00)
    }

    /// Text on solid cyan CTA buttons
    var onCyanButton: Color {
        isDark ? .black : .white
    }

    /// Divider hairline
    var divider: Color {
        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }

    @ViewBuilder
    var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(cardFill)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(cardStroke, lineWidth: 1)
            )
            .shadow(color: cardShadow, radius: 6, x: 0, y: 2)
    }
}

extension AppearanceMode {
    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
