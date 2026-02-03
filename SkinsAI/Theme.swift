import UIKit

enum Theme {
    static let accent = UIColor(hex: 0x0A84FF)
    static let accentSoft = UIColor(hex: 0xE7F1FF)
    static let screenBackground = UIColor(hex: 0xF5F7FA)
    static let cardBackground = UIColor(hex: 0xFFFFFF)
    static let secondaryText = UIColor(hex: 0x8E8E93)
    static let line = UIColor(hex: 0xE3E7EB)
    static let success = UIColor(hex: 0x30D158)
    static let warning = UIColor(hex: 0xFFD60A)
    static let danger = UIColor(hex: 0xFF453A)
    static let skeleton = UIColor(hex: 0xE9EDF3)

    static func h1() -> UIFont {
        UIFont.systemFont(ofSize: 30, weight: .semibold)
    }

    static func h2() -> UIFont {
        UIFont.systemFont(ofSize: 21, weight: .semibold)
    }

    static func body() -> UIFont {
        UIFont.systemFont(ofSize: 16, weight: .regular)
    }

    static func caption() -> UIFont {
        UIFont.systemFont(ofSize: 12, weight: .regular)
    }

    static func numberFont(size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .semibold)
        if let descriptor = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }
}

private extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255.0
        let green = CGFloat((hex >> 8) & 0xFF) / 255.0
        let blue = CGFloat(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }
}
