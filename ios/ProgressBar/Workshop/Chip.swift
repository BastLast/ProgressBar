import UIKit

/// A small key of the workshop, which opens a menu of the system or does something at once.
final class Chip: UIButton {
    static let high: CGFloat = 40

    init(_ title: String, _ paint: Paint, sign: String? = nil, picture: UIImage? = nil, isStrong: Bool = false, widest: CGFloat = 240, menu: UIMenu? = nil, _ action: (() -> Void)? = nil) {
        super.init(frame: .zero)
        let colour = isStrong ? paint.onFill : paint.ink
        backgroundColor = isStrong ? paint.fill : paint.track
        layer.cornerRadius = 12
        setTitle(sign == nil && picture == nil || title.isEmpty ? title : "  " + title, for: .normal)
        setTitleColor(colour, for: .normal)
        titleLabel?.font = Fonts.heavy(14)
        titleLabel?.lineBreakMode = .byTruncatingTail
        var width = ceil((title as NSString).size(withAttributes: [.font: Fonts.heavy(14)]).width) + 24
        if let picture {
            setImage(picture, for: .normal)
            width += title.isEmpty ? 14 : picture.size.width + 8
        } else if let sign {
            setImage(UIImage(systemName: sign, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)), for: .normal)
            tintColor = colour
            width += title.isEmpty ? 20 : 26
        }
        sized(min(widest, max(44, width)), Chip.high)
        accessibilityLabel = title
        if let menu {
            self.menu = menu
            showsMenuAsPrimaryAction = true
            // As written, even when it opens upwards
            if #available(iOS 16, *) { preferredMenuElementOrder = .fixed }
        }
        if let action { addAction(UIAction { _ in action() }, for: .touchUpInside) }
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : isEnabled ? 1 : 0.3 } }
    override var isEnabled: Bool { didSet { alpha = isEnabled ? 1 : 0.3 } }
}

/// The menus of the workshop.
enum Choose {
    static func item(_ title: String, sign: String? = nil, picture: UIImage? = nil, subtitle: String? = nil, isOn: Bool = false, isOff: Bool = false, isBad: Bool = false, _ action: @escaping () -> Void) -> UIAction {
        var attributes: UIMenuElement.Attributes = []
        if isOff { attributes.insert(.disabled) }
        if isBad { attributes.insert(.destructive) }
        return UIAction(title: title, subtitle: subtitle, image: picture ?? sign.flatMap { UIImage(systemName: $0) }, attributes: attributes, state: isOn ? .on : .off) { _ in action() }
    }

    /// Kept apart from the others by a line.
    static func apart(_ items: [UIMenuElement]) -> UIMenu { UIMenu(options: .displayInline, children: items) }

    /// A few amounts, or another one typed in.
    static func amount(_ now: Int, _ some: [Int], unit: String = "", tenths: Bool = false, on game: Game, _ done: @escaping (Int) -> Void) -> UIMenu {
        let items = some.map { one in item(write(one, unit, tenths), isOn: one == now) { done(one) } }
        return UIMenu(children: [apart([item(text("w_other"), sign: "keyboard") { type(now, tenths, on: game, done) }])] + items)
    }

    static func write(_ amount: Int, _ unit: String = "", _ tenths: Bool = false) -> String {
        guard tenths else { return "\(amount)\(unit)" }
        return (amount % 10 == 0 ? "\(amount / 10)" : String(format: "%.1f", locale: .current, Double(amount) / 10)) + unit
    }

    private static func type(_ now: Int, _ tenths: Bool, on game: Game, _ done: @escaping (Int) -> Void) {
        let alert = UIAlertController(title: text("w_other"), message: nil, preferredStyle: .alert)
        alert.addTextField { $0.keyboardType = tenths ? .decimalPad : .numbersAndPunctuation; $0.text = write(now, "", tenths) }
        alert.addAction(UIAlertAction(title: text("back"), style: .cancel))
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak alert] _ in
            guard let typed = alert?.textFields?.first?.text?.replacingOccurrences(of: ",", with: "."), let value = Double(typed), abs(value) < 10_000 else { return }
            done(Int((value * (tenths ? 10 : 1)).rounded()))
        })
        // Typing replaces what was there
        game.present(alert, animated: true) { [weak alert] in alert?.textFields?.first?.selectAll(nil) }
    }

}

/// Where a code is typed.
final class CodeField: UITextField, UITextFieldDelegate {
    var onDone: (() -> Void)?

    init(_ paint: Paint) {
        super.init(frame: .zero)
        delegate = self
        font = Fonts.heavy(24)
        textColor = paint.ink
        tintColor = paint.ink
        textAlignment = .center
        layer.borderColor = paint.line.cgColor
        layer.borderWidth = 2
        layer.cornerRadius = 12
        autocorrectionType = .no
        spellCheckingType = .no
        autocapitalizationType = .allCharacters
        returnKeyType = .done
        keyboardAppearance = .dark
        attributedPlaceholder = NSAttributedString(string: "K7Q-M2X", attributes: [.foregroundColor: paint.line])
        accessibilityLabel = ProgressBar.text("code")
        named("field")
    }

    required init?(coder: NSCoder) { nil }

    func textFieldShouldReturn(_ field: UITextField) -> Bool { onDone?(); return false }
}
