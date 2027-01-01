import UIKit

/// Every word a level can be written with, to be pressed one after the other.
final class WordPad: UIView {
    private let screen: Screen, onEnd: (String) -> Void
    private var keys: [String]
    private let line: Text
    private var chips: [Chip] = []

    /// Opens over a screen; `onEnd` is given the words once done.
    @discardableResult
    static func open(on screen: Screen, _ now: String, _ onEnd: @escaping (String) -> Void) -> WordPad {
        let pad = WordPad(screen, now, onEnd)
        screen.addSubview(pad)
        UIAccessibility.post(notification: .screenChanged, argument: pad)
        return pad
    }

    private init(_ screen: Screen, _ now: String, _ onEnd: @escaping (String) -> Void) {
        self.screen = screen
        self.onEnd = onEnd
        keys = Words.split(now)
        line = Text("", Fonts.heavy(22), screen.paint.ink)
        super.init(frame: screen.bounds)
        let paint = screen.paint, side = screen.margin, W = screen.W
        backgroundColor = paint.ground
        layer.zPosition = 85
        accessibilityViewIsModal = true
        let done = Chip("OK", paint, isStrong: true) { [unowned self] in self.close() }.named("words_done")
        let erase = Chip("", paint, sign: "delete.left") { [unowned self] in self.keys = self.keys.dropLast(); self.write() }.named("words_erase")
        erase.accessibilityLabel = text("w_erase")
        addSubview(done)
        addSubview(erase)
        done.at(W - side - done.bounds.width / 2, 28)
        erase.at(W - side - done.bounds.width - 8 - erase.bounds.width / 2, 28)
        line.numberOfLines = 1
        line.adjustsFontSizeToFitWidth = true
        line.minimumScaleFactor = 0.4
        line.textAlignment = .left
        line.frame = CGRect(x: side + 6, y: 8, width: erase.frame.minX - side - 20, height: 40)
        line.named("words_line")
        addSubview(line)
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 56, width: W, height: screen.H - 56))
        scroll.contentInsetAdjustmentBehavior = .never
        addSubview(scroll)
        var y: CGFloat = 4
        for group in Words.groups {
            let name = Text(text("w_words_\(group.name)"), Fonts.medium(13), paint.ink).fit()
            scroll.addSubview(name)
            name.at(side + 6 + name.bounds.width / 2, y + 9)
            y += 22
            var x = side
            for key in group.keys {
                let chip = Chip(Words.one(key), paint) { [unowned self] in self.keys.append(key); self.write() }.named("word_\(key)")
                if x + chip.bounds.width > W - side { x = side; y += Chip.high + 6 }
                scroll.addSubview(chip)
                chip.at(x + chip.bounds.width / 2, y + Chip.high / 2)
                x += chip.bounds.width + 6
                chips.append(chip)
            }
            y += Chip.high + 12
        }
        scroll.contentSize = CGSize(width: W, height: y + 8)
        write()
    }

    required init?(coder: NSCoder) { nil }

    private func write() {
        line.textColor = screen.paint.ink.withAlphaComponent(keys.isEmpty ? 0.5 : 1)
        line.text = keys.isEmpty ? text("w_choose_words") : Words.read(keys.joined(separator: " "))
        for chip in chips { chip.isEnabled = keys.count < Words.most }
    }

    private func close() {
        removeFromSuperview()
        onEnd(keys.joined(separator: " "))
    }
}
