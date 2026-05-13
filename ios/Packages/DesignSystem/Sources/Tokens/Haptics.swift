#if canImport(UIKit)
import UIKit

public enum Haptics {
    public enum Style {
        case selection
        case light
        case medium
        case heavy
        case success
        case warning
        case error
    }

    /// Fire a haptic. Cheap to call; UIKit pools generators internally.
    public static func play(_ style: Style) {
        switch style {
        case .selection:
            UISelectionFeedbackGenerator().selectionChanged()
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .heavy:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}
#else
public enum Haptics {
    public enum Style { case selection, light, medium, heavy, success, warning, error }
    public static func play(_ style: Style) {}
}
#endif
