import UIKit

/// The button is not in the game but on its icon, on the home screen, under a long press.
///
/// HARDCORE: there are three buttons on the icon, a sum on each, and only one of them makes a hundred. Any other is a fall.
final class AppShortcut: Level {
    override var whenLeft: WhenLeft { .burns }
    override var fuse: Double { 90 }
    static let button = "com.bastlast.progressbar.fill"
    static func leaveIcon() { UIApplication.shared.shortcutItems = [] }

    /// What a button of the icon is worth, or nothing if it is not one of ours.
    static func worth(_ type: String) -> Int? {
        type == button ? 100 : type.hasPrefix(button + ".") ? Int(type.dropFirst(button.count + 1)) : nil
    }

    /// The button of the icon was pressed, and what it is worth: seen once the game is back on the screen.
    var pressed: Int? { didSet { backAt = time } }
    private var backAt = 0.0
    /// The sums that are on the icon.
    private(set) var sums: [(Int, Int)] = []
    private static let right = [(4, 25), (5, 20), (25, 4), (20, 5)], less = [(7, 14), (8, 12), (9, 11), (4, 24), (6, 16)], more = [(6, 17), (7, 15), (4, 26), (8, 13), (9, 12)]
    private lazy var stage = Scenery(self)
    private lazy var home = HomeScreen(stage, paint, isHard: isHard)
    private var pressedAt: Double?, awayUntil = 0.0

    override func build() {
        // Stays there once the level is left: it is while away that it is looked for
        if isHard {
            sums = [AppShortcut.right, AppShortcut.less, AppShortcut.more].map { $0.randomElement()! }.shuffled()
            UIApplication.shared.shortcutItems = sums.map { item("\(AppShortcut.button).\($0 * $1)", "\($0) × \($1)") }
        } else {
            UIApplication.shared.shortcutItems = [item(AppShortcut.button, "100 %")]
        }
        home.live(0, isAlone: true, isPressed: false, full: 0)
    }

    private func item(_ type: String, _ title: String) -> UIApplicationShortcutItem {
        UIApplicationShortcutItem(type: type, localizedTitle: title, localizedSubtitle: nil, icon: .init(type: .confirmation))
    }

    override func tick(_ dt: Double) {
        if let pressed, time > backAt + 0.45 {
            if pressed == 100 || !isHard {
                AppShortcut.leaveIcon()
                filled = 100
                return
            }
            // It can be seen why: too little, or so much that the bar cannot hold it
            filled = Double(min(99, pressed))
            if time > max(backAt, Hardcore.grace) + 1 { fall(); return }
        }
        home.live(time, isAlone: pressedAt == nil && time > awayUntil, isPressed: pressedAt != nil, full: filled)
        if let since = pressedAt, time - since > 0.45 { pressedAt = nil; goAway() }
    }

    override func down(_ p: CGPoint) {
        let p = stage.toStage(p)
        guard time > awayUntil, abs(p.x) < 80, abs(p.y - HomeScreen.middle) < 80 else { return }
        pressedAt = time
    }

    override func up(_ p: CGPoint) { pressedAt = nil }

    /// As a game that is being left: that is where to go.
    private func goAway() {
        tap(.medium)
        let away = CAKeyframeAnimation(keyPath: "transform")
        let small = CATransform3DScale(CATransform3DMakeTranslation(0, stage.low - HomeScreen.middle, 0), 0.2, 0.2, 1)
        away.values = [CATransform3DIdentity, small, small, CATransform3DIdentity].map { NSValue(caTransform3D: $0) }
        away.keyTimes = [0, 0.35, 0.6, 1]
        away.duration = 1.3
        awayUntil = time + 1.3
        home.icon.layer.add(away, forKey: "away")
    }
}
