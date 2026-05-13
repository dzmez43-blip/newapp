import Foundation

/// Compile-time facts about the app. Strings are intentionally not
/// localized — they identify the product to backends and analytics.
public enum AppInfo {
    public static let name = "ScrollVault"
    public static let bundleIdentifier = "com.scrollvault.app"
    public static let schemaVersion = 1
}
