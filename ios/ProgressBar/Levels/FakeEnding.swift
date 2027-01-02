import CoreText
import UIKit

/// The end of the game, as `TheEnd` draws it. But one bar is not full: that of this very level.
///
/// HARDCORE: it is nearly full, another one takes its place every now and then, and a full one touched is a fall. It
/// trembles before it goes, and a finger on its way there is forgiven.
final class FakeEnding: Level {
    override var patience: Double { 10 }

    private let field = UIView()
    private var bars: [Bar] = []
    private var began = 0.0, isFound = false
    private lazy var stuck = place - 1
    /// Seconds before another one takes its place, in the hard version.
    private static let stays = 4.0, trembles = 0.5, late = 0.3
    private var moves = 1
    /// The one before, and when it filled up.
    private var before = 0, leftAt = -1.0
    override var fuse: Double { 25 }
    private static let columns = 10, wide: CGFloat = 56, high: CGFloat = 11, pace = 0.02

    private var stop: Double { hard(55, 80) }

    override var overflow: CGRect { field.convert(bars[stuck].frame, to: self) }

    override func build() {
        Sounds.shared.play(.achievement)
        bar.isHidden = true
        number.font = Fonts.heavy(22)
        number.set(String(place))
        number.fit().at(66, H - 34)
        let columns = FakeEnding.columns, rows = (Levels.order.count + columns - 1) / columns
        let words = Text(text("the_end"), Fonts.heavy(24), paint.ink).fit(W - 110)
        field.isUserInteractionEnabled = false
        field.sized(CGFloat(columns) * FakeEnding.wide, CGFloat(rows) * FakeEnding.high)
        let all = field.bounds.height + 14 + words.bounds.height + 20 + 64 + 22 + 54, top = (H - all) / 2
        add(field, W / 2, top + field.bounds.height / 2)
        // The HARDCORE ground is black whatever the look: the bars of the full one would not be seen on it
        let tints = isHard && game.progress.look == .full ? Look.colour : game.progress.look
        for index in Levels.order.indices {
            let small = Bar(tints.paint(index + 1)).sized(FakeEnding.wide - 8, 6)
            if tints == .full { small.backgroundColor = paint.track }
            field.addSubview(small)
            small.at((CGFloat(index % columns) + 0.5) * FakeEnding.wide, (CGFloat(index / columns) + 0.5) * FakeEnding.high)
            small.layoutIfNeeded()
            bars.append(small)
        }
        bars[stuck].named("stuck")
        var y = top + field.bounds.height + 14
        add(words, W / 2, y + words.bounds.height / 2)
        y += words.bounds.height + 20
        // Playing again leads here again
        row([key(text("play_again"), "again") { [unowned self] in self.pour() }], gap: 28, y: y + 32)
        _ = cards(y: y + 64 + 22 + 27)
        pour()
    }

    /// The clue takes the right of the screen: the bars leave it to it.
    override func help() {
        super.help()
        guard field.transform == .identity else { return }
        let left = field.frame.minX
        UIView.animate(withDuration: 0.3) {
            self.field.transform = .init(scaleX: 0.66, y: 1)
            self.field.center.x = left + self.field.frame.width / 2
        }
    }

    private func pour() {
        guard !isFound else { return }
        began = time
        moves = 1
        for (index, small) in bars.enumerated() {
            small.set(0, animated: false)
            small.fill(for: 0.35, delay: Double(index) * FakeEnding.pace, to: index == stuck ? stop : 100)
        }
    }

    /// The bars are far smaller than a finger: near the right one is enough.
    override func down(_ p: CGPoint) {
        guard !isFound else { return }
        let at = convert(p, to: field), aim = bars[stuck]
        func isOn(_ small: Bar) -> Bool { abs(at.x - small.center.x) < 42 && abs(at.y - small.center.y) < 27 }
        if isOn(aim) && time - began > Double(stuck) * FakeEnding.pace + 0.35 {
            isFound = true
            aim.transform = .identity
            aim.layer.removeAllAnimations()
            aim.set(100)
            aim.beat(1.5, 0.35)
            tap(.medium)
            after(0.4) { [unowned self] in self.filled = 100 }
        } else if field.bounds.insetBy(dx: -16, dy: -16).contains(at),
                  let near = bars.filter({ $0 !== aim }).min(by: { $0.center.distance(to: at) < $1.center.distance(to: at) }) {
            near.hop(7, 0.3)
            tap(.light)
            if hasPoured && !(time - leftAt < FakeEnding.late && isOn(bars[before])) { fall() }
        }
    }

    private var sincePoured: Double { time - began - Double(bars.count) * FakeEnding.pace - 0.4 }
    private var hasPoured: Bool { sincePoured > 0 }

    /// It fills up, and one of the others comes down.
    private func move() {
        moves += 1
        before = stuck
        leftAt = time
        bars[stuck].transform = .identity
        bars[stuck].set(100)
        bars[stuck].accessibilityIdentifier = nil
        stuck = Array(bars.indices).filter { $0 != stuck }.randomElement() ?? stuck
        bars[stuck].set(stop)
        bars[stuck].named("stuck")
    }

    /// Now and then it tries again, and falls back.
    override func tick(_ dt: Double) {
        let since = sincePoured
        if isHard && !isFound {
            let left = Double(moves) * FakeEnding.stays - since
            if left < 0 { move() } else { bars[stuck].transform = .init(translationX: left < FakeEnding.trembles ? CGFloat(sin(since * 60)) * 3 : 0, y: 0) }
        }
        if since > 0 && !isFound { bars[stuck].set(stop + 12 * pow(max(0, sin(since * 3)), 3)) }
    }
}
