import CoreText
import UIKit

/// The bar everybody knows, that judges what is typed. Nothing here may lead to a real password: the text is seen,
/// the phone is told neither to fill it in nor to correct it, and it is forgotten with the level.
final class PasswordStrength: Level, UITextFieldDelegate {
    private let field = UITextField(), lock = UIView(), shackle = Shape(), box = UIView()
    private var isStrong = false
    private static let wide: CGFloat = 340

    override func build() {
        // A keyboard covers all but the top of an iPhone
        bar.center.y = 146
        number.font = Fonts.heavy(56)
        number.fit().at(W / 2, 34)
        box.sized(PasswordStrength.wide + 56, 52)
        add(box, W / 2, 96)
        lock.isUserInteractionEnabled = false
        box.addSubview(lock)
        lock.sized(40, 52).at(20, 26)
        shackle.shape.fillColor = nil
        shackle.shape.strokeColor = paint.ink.cgColor
        shackle.shape.lineWidth = 6
        shackle.draw { path in
            path.move(to: CGPoint(x: 0, y: 8))
            path.addLine(to: CGPoint(x: 0, y: -4))
            path.addArc(withCenter: CGPoint(x: 11, y: -4), radius: 11, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addLine(to: CGPoint(x: 22, y: 8))
        }
        lock.addSubview(shackle)
        shackle.at(9, 18)
        let body = Shape(fill: paint.ink), hole = Shape(stroke: paint.ground, width: 5)
        body.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: 0, y: 20, width: 40, height: 30), cornerRadius: 7)) }
        hole.draw { path in
            path.move(to: CGPoint(x: 20, y: 32))
            path.addLine(to: CGPoint(x: 20, y: 38))
        }
        lock.addSubview(body)
        lock.addSubview(hole)
        dress()
        box.addSubview(field)
        field.sized(PasswordStrength.wide, 52).at(56 + PasswordStrength.wide / 2, 26)
        after(0.35) { [unowned self] in self.field.becomeFirstResponder() }
    }

    private func dress() {
        field.layer.borderColor = paint.ink.cgColor
        field.layer.borderWidth = 2
        field.layer.cornerRadius = 14
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 10))
        field.leftViewMode = .always
        field.font = Fonts.heavy(24)
        field.textColor = paint.ink
        field.tintColor = paint.fill
        // Anything will do: this is not asking for a secret
        field.attributedPlaceholder = NSAttributedString(string: "abc", attributes: [.foregroundColor: paint.line])
        field.textContentType = UITextContentType(rawValue: "")
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.spellCheckingType = .no
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.smartInsertDeleteType = .no
        if #available(iOS 17, *) { field.inlinePredictionType = .no }
        field.inputAssistantItem.leadingBarButtonGroups = []
        field.inputAssistantItem.trailingBarButtonGroups = []
        field.accessibilityLabel = text("frame")
        field.named("field")
        field.delegate = self
        field.addTarget(self, action: #selector(changed), for: .editingChanged)
    }

    /// Length only counts up to three times what differs: a long sentence is strong, the same key again is not.
    private func strength(_ typed: String) -> Double {
        let different = Set(typed).count
        let kinds = Set(typed.map { $0.isLetter ? 0 : $0.isNumber ? 1 : $0.isPunctuation || $0.isSymbol || $0.isWhitespace ? 2 : 3 }).count
        return Double(different * 3 + min(typed.count, different * 3) * 2 + kinds * 15)
    }

    @objc private func changed() {
        guard !isStrong else { return }
        let typed = field.text ?? "", new = strength(typed)
        if new < 100 {
            if typed.count > 5 && new < 60 && new < filled + 3 { shake(lock) }
            filled = new
            return
        }
        isStrong = true
        bar.set(100)
        endEditing(true)
        tap(.medium)
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0) {
            self.shackle.transform = CGAffineTransform(translationX: 0, y: -6).rotated(by: -0.5)
        }
        lock.hop(8)
        after(0.4) { [unowned self] in self.filled = 100 }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool { if !isStrong { shake(lock) }; return false }

    override func down(_ p: CGPoint) { if !isStrong { field.becomeFirstResponder() } }

    /// The clue takes the right of the screen: what is typed stays beside it.
    override func help() {
        super.help()
        let right = barLeft + barWidth - 232 - 14
        UIView.animate(withDuration: 0.25) { self.box.center.x = min(self.W / 2, right - self.box.bounds.width / 2) }
    }

    override func ask(_ words: String, field: UITextField? = nil, atTop: Bool = false, _ keys: [Key]) {
        endEditing(true)
        super.ask(words, field: field, atTop: atTop, keys)
    }

    override func closed() {
        field.text = nil
        super.closed()
    }
}
