import CoreText
import UIKit

/// The bar everybody knows, that judges what is typed. Nothing here may lead to a real password: the text is seen,
/// the phone is told neither to fill it in nor to correct it, and it is forgotten with the level. The padlock works out as
/// the word gets stronger, and the bar is its barbell.
///
/// HARDCORE: no sign may be used twice. Those already typed are written on the bar; one of them again is a fall.
final class PasswordStrength: Level, UITextFieldDelegate {
    private let field = UITextField(), box = UIView(), used = Text("", Fonts.heavy(12), .white)
    private var athlete: Picture!, weights: Picture!
    private var isStrong = false
    /// How strong the padlock feels, how much it still says no, how far it has lifted its shackle.
    private var muscle: CGFloat = 0, no: CGFloat = 0, open: CGFloat = 0, age: CGFloat = 0
    private static let wide: CGFloat = 340, room: CGFloat = 88
    override var fuse: Double { 75 }

    override func build() {
        // A keyboard covers all but the top of an iPhone
        bar.center.y = 146
        number.font = Fonts.heavy(56)
        number.fit().at(W / 2, 34)
        box.sized(PasswordStrength.wide + PasswordStrength.room, 52)
        add(box, W / 2, 96)
        let low = 146 - barY, reach = barWidth / 2
        weights = Picture(self, CGRect(x: -reach - 32, y: low - 22, width: barWidth + 64, height: 44), behind: true) { [unowned self] in Crayon(on: $0, time: self.age).plates(-reach, reach, low, self.muscle) }
        // It goes along with the field: drawn around the middle of a bar, then put there
        athlete = Picture(self, CGRect(x: -48, y: -74, width: 96, height: 78)) { [unowned self] in Crayon(on: $0, time: self.age).strongLock(0, 0, self.muscle, self.no, self.open) }
        box.addSubview(athlete)
        athlete.at(PasswordStrength.room / 2 - 4, 17)
        used.textColor = paint.onFill
        used.textAlignment = .left
        used.sized(barWidth - 16, 16)
        bar.addSubview(used)
        used.at(barWidth / 2, 8)
        dress()
        box.addSubview(field)
        field.sized(PasswordStrength.wide, 52).at(PasswordStrength.room + PasswordStrength.wide / 2, 26)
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
        if isHard {
            // Written on the bar: never again
            var once = ""
            for sign in typed where !once.contains(sign) { once.append(sign) }
            used.set(once.map(String.init).joined(separator: " "))
            if once.count < typed.count { fall(); return }
        }
        if new < 100 {
            if typed.count > 5 && new < 60 && new < filled + 3 { refuse() }
            filled = new
            return
        }
        isStrong = true
        bar.set(100)
        endEditing(true)
        tap(.medium)
        athlete.hop(8)
        after(0.4) { [unowned self] in self.filled = 100 }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool { if !isStrong { refuse() }; return false }

    /// It shakes its head.
    private func refuse() {
        no = 1
        shake(athlete)
    }

    override func tick(_ dt: Double) { live(CGFloat(dt)) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        let before = muscle
        muscle = muscle.towards(isStrong ? 1 : CGFloat(filled) / 100, 9, dt)
        no = max(0, no - dt * 1.8)
        open = open.towards(isStrong ? 1 : 0, 14, dt)
        athlete.redraw()
        if abs(muscle - before) > 0.0005 || age == dt { weights.redraw() }
    }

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
