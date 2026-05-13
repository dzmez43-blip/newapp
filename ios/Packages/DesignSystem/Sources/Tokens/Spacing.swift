import Foundation

/// 4-pt grid. Every layout in the app should use these constants — never
/// raw numbers. Naming follows the SF Symbols / Apple HIG convention
/// (xs/sm/md/lg/xl).
public enum Spacing {
    public static let xs:  CGFloat = 4
    public static let sm:  CGFloat = 8
    public static let md:  CGFloat = 12
    public static let lg:  CGFloat = 16
    public static let xl:  CGFloat = 20
    public static let xxl: CGFloat = 24
    public static let xxxl: CGFloat = 32
    public static let huge: CGFloat = 48
}

/// Corner-radius scale. Items use `.sm` for chips, `.md` for cards, `.lg`
/// for sheets, `.full` for pills.
public enum Radius {
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 12
    public static let lg: CGFloat = 20
    public static let xl: CGFloat = 28
    public static let full: CGFloat = 999
}

public enum BorderWidth {
    public static let hairline: CGFloat = 0.5
    public static let regular: CGFloat = 1
    public static let bold: CGFloat = 2
}
