import SwiftUI
import AppKit

// MARK: - Dynamic Type Typography
extension Font {
    /// A system font that scales with the user's OS text-size setting.
    ///
    /// SwiftUI has no fixed-size-and-scaling font overload, so this maps the
    /// design point size onto the closest `Font.TextStyle`. Text-style fonts
    /// grow and shrink with Accessibility > Display & Accessibility > Text Size,
    /// so the whole interface respects the user's Dynamic Type preference while
    /// keeping the intended visual hierarchy.
    ///
    /// - Parameters:
    ///   - size: Design point size; used only to pick the nearest text style.
    ///   - weight: Font weight.
    ///   - design: Font design (default, rounded, monospaced…).
    ///   - base: Reserved for future per-style scaling hints (currently unused).
    static func scaled(
        _ size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default,
        relativeTo base: Font.TextStyle = .body
    ) -> Font {
        let style: Font.TextStyle
        switch size {
        case 28...: style = .largeTitle
        case 24..<28: style = .title
        case 20..<24: style = .title2
        case 17..<20: style = .title3
        case 15..<17: style = .headline
        case 13..<15: style = .body
        case 12..<13: style = .callout
        case 11..<12: style = .footnote
        case 10..<11: style = .caption
        default: style = .caption2
        }
        return .system(style, design: design, weight: weight)
    }
}

// MARK: - Haptic Feedback
/// Subtle haptic acknowledgments for key interactions. On Macs with a haptic
/// trackpad/keyboard this fires real feedback; elsewhere it is a no-op.
public enum Haptics {
    /// Generic acknowledgement — button taps, completion events.
    public static func tap() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    /// Selection changes — sport pills, date tabs, theme switches, toggles.
    public static func selection() {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
    }

    /// Confirmation of a deliberate action — pinning, favouriting, closing.
    public static func confirm() {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }
}