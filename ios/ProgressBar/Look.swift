import UIKit

/// How the game is painted, chosen in the settings; the first one is that of who never chose.
enum Look: String, CaseIterable {
    case colour, mono, full

    var label: String { text("look_\(rawValue)") }

    /// The colours of a screen, for a level by its place; 0 is the menu.
    func paint(_ place: Int) -> Paint {
        let tint = Look.palette[place % Look.palette.count]
        switch self {
        case .colour: return Paint(ground: .black, ink: .white, fill: tint, onFill: .black, track: UIColor(0x262626), line: UIColor(0x555555))
        case .mono: return Paint(ground: .black, ink: .white, fill: .white, onFill: .black, track: UIColor(0x262626), line: UIColor(0x555555))
        case .full:
            return Paint(ground: tint, ink: Look.night, fill: Look.night, onFill: .white, track: Look.night.over(tint, 0.17), line: Look.night.over(tint, 0.4))
        }
    }

    private static let night = UIColor(0x0B0B0C)
    private static let palette = [0xFFD23F, 0xFF6B5E, 0x4CC9F0, 0x7AE582, 0xC49BFF, 0xFF9F45, 0xFF8FC7].map { UIColor($0) }
}

/// What a screen is painted with. Never a colour written anywhere else: these follow the look and the level.
struct Paint {
    let ground, ink, fill, onFill, track, line: UIColor

    /// Between the ink and the ground, for the objects that are neither the bar nor a text.
    var mid: UIColor { ink.over(ground, 0.55) }
    var pale: UIColor { ink.over(ground, 0.75) }
}

extension UIColor {
    convenience init(_ hex: Int) {
        self.init(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    }

    /// This colour laid over another one, as an opaque one.
    func over(_ below: UIColor, _ share: CGFloat) -> UIColor {
        var a = (r: CGFloat(0), g: CGFloat(0), b: CGFloat(0), o: CGFloat(0)), b = a
        getRed(&a.r, green: &a.g, blue: &a.b, alpha: &a.o)
        below.getRed(&b.r, green: &b.g, blue: &b.b, alpha: &b.o)
        return UIColor(red: a.r * share + b.r * (1 - share), green: a.g * share + b.g * (1 - share), blue: a.b * share + b.b * (1 - share), alpha: 1)
    }
}

/// A text of the game, in the language of the phone.
func text(_ key: String) -> String { NSLocalizedString(key, comment: "") }

enum Fonts {
    /// Inter lacks letters of these languages: the font of the phone has them all.
    private static let withoutInter: Set<String> = ["ja", "ko", "pl", "ru", "tr", "zh"]
    private static let hasInter = !withoutInter.contains(String((Bundle.main.preferredLocalizations.first ?? "en").prefix(2)))

    static func heavy(_ size: CGFloat) -> UIFont { inter("Inter-ExtraBold", size) ?? .systemFont(ofSize: size, weight: .heavy) }
    static func medium(_ size: CGFloat) -> UIFont { inter("Inter-SemiBold", size) ?? .systemFont(ofSize: size, weight: .medium) }

    private static func inter(_ name: String, _ size: CGFloat) -> UIFont? { hasInter ? UIFont(name: name, size: size) : nil }
}
