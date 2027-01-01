import UIKit

/// On the menu, for who knows all the levels: it turns the keys below to the HARDCORE mode, and back.
final class HardSwitch: UIControl {
    var onPress: (() -> Void)?

    init(isOn: Bool, _ paint: Paint, _ hot: Paint) {
        super.init(frame: .zero)
        let name = Text(Hardcore.name, Fonts.heavy(17), paint.ink).fit(), wide = name.bounds.width + 98
        sized(wide, 56)
        let way = group(wide - 46, 28), knob = group(wide - 46 + (isOn ? 15 : -15), 28)
        name.at(12 + name.bounds.width / 2, 28)
        addSubview(name)
        way.box(-32, -17, 32, 17, round: 17, isOn ? hot.fill : paint.track)
        knob.box(-14, -14, 14, 14, round: 14, isOn ? hot.ground : paint.ground)
        knob.addSubview(symbol("flame.fill", 15, isOn ? hot.fill : paint.mid).at(0, 0))
        isAccessibilityElement = true
        accessibilityTraits = isOn ? [.button, .selected] : .button
        accessibilityLabel = Hardcore.name
        accessibilityHint = text("hard_short")
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    @objc private func pressed() { onPress?() }
    override func accessibilityActivate() -> Bool { onPress?(); return true }
}

/// The bar of the menu once in the HARDCORE mode: in pieces, hotter and hotter, lit as far as the climb has got.
final class BrokenBar: UIView {
    init(share: Double, _ paint: Paint, _ look: Look) {
        super.init(frame: .zero)
        sized(420, 30)
        isUserInteractionEnabled = false
        let pieces = 6, wide: CGFloat = 64
        for piece in 0..<pieces {
            let part = group(CGFloat(piece) * 71 + wide / 2, 15 + [-2, 4, -3, 3, -4, 2][piece])
            let lit = CGFloat((share * Double(pieces) - Double(piece)).clamped(0, 1)) * wide, round: CGFloat = piece == 0 || piece == pieces - 1 ? 8 : 3
            part.box(-wide / 2, -8, wide / 2, 8, round: round, paint.track)
            if lit > 2 { part.box(-wide / 2, -8, lit - wide / 2, 8, round: min(round, lit / 2), Hardcore.paint(piece * Levels.order.count / pieces + 1, look).fill) }
            part.transform = .init(rotationAngle: [-0.05, 0.1, -0.08, 0.06, -0.1, 0.05][piece])
        }
    }

    required init?(coder: NSCoder) { nil }
}

extension Menu {
    /// The same menu in the HARDCORE mode: play climbs, and the two other keys start again and practise.
    func openedHard() {
        let hard = game.hard, y = H / 2, place = hard.place
        title("Progressbar", 88, W / 2, y - 118)
        add(BrokenBar(share: Double(place - 1) / Double(Levels.order.count), paint, game.progress.look), W / 2, y - 48).named("game")
        let isUnderWay = hard.next != nil && (place > 1 || hard.total > 0)
        let keys = [
            key(isUnderWay ? String(format: text("run_resume"), "\(place)") : text("play"), "play") { [game] in
                if game.hard.next == nil { _ = game.hard.start() }
                game.climb()
            },
            key(text("run_restart"), "restart") { [unowned self] in self.restart() },
            key(text("hard_practice"), "practice") { [game] in game.show(LevelChoice(game, isPractice: true)) },
            key(text("settings"), "settings") { [game] in game.show(Settings(game)) }
        ]
        keys[1].isEnabled = isUnderWay
        keys[2].isEnabled = hard.hasPractice
        row(keys, gap: 16, y: y + 18)
        // The climb under way and the best one; the rules, as long as there is neither
        let record = hard.best.map { String(format: text("hard_record"), $0.falls, Hard.write($0.time)) }
        let words = [isUnderWay ? String(format: text("hard_falls_count"), hard.total) : nil, record].compactMap { $0 }.joined(separator: " · ")
        var line: [UIView] = [Text(words.isEmpty ? text("hard_rules") : words, Fonts.medium(16), paint.ink).fit().named("hard_text")]
        if !Hardcore.ranking.isEmpty {
            let ranking = Link(text("run_ranking"), paint).named("ranking")
            ranking.onPress = { [unowned self] in self.game.achievements.ranking(from: self.game, ofClimbs: true) { [weak self] in self?.listed($0) } }
            line.append(ranking)
        }
        row(line, gap: 8, y: y + 80, width: W - 60)
        _ = cards(y: y + 138, first: [workshop()])
    }

    func showSwitch() {
        guard game.hard.isUnlocked else { return }
        let isOn = game.hard.isShown, toggle = HardSwitch(isOn: isOn, paint, Hardcore.paint(game.hard.place, game.progress.look)).named("hardcore")
        toggle.onPress = { [game] in
            game.hard.isOn = !isOn
            // The one fades into the other
            let before = game.view.snapshotView(afterScreenUpdates: false)
            game.menu()
            guard let before else { return }
            game.view.addSubview(before)
            UIView.animate(withDuration: 0.3, animations: { before.alpha = 0 }, completion: { _ in before.removeFromSuperview() })
        }
        add(toggle, W - 18 - toggle.bounds.width / 2, 36)
    }

    /// Giving up a climb that took hours is worth a question.
    private func restart() {
        ask(text("hard_restart_sure"), [
            key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
            key(text("run_restart"), "sure") { [game] in
                _ = game.hard.start()
                game.climb()
            }
        ])
    }
}

/// The top: how many falls, and the wall of the bars they broke.
final class HardEnd: Screen {
    private var wall: Wall!

    init(_ game: Game) { super.init(game, paint: Hardcore.paint(Levels.order.count, game.progress.look)) }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        Sounds.shared.play(.achievement)
        let hard = game.hard, top = H / 2 - 190
        let count = title(hard.total == 0 ? text("hard_none") : String(hard.total), hard.total == 0 ? 72 : 112, W / 2, top + 54, width: W - 110).named("hard_count")
        let lines = [hard.total == 0 ? nil : text("hard_falls"), Hard.write(hard.elapsed), hard.isRecord ? text("hard_new_record") : nil].compactMap { $0 }
        words(lines.joined(separator: " · "), 20, W / 2, top + 126, width: W - 110).named("hard_text")
        wall = Wall(falls: hard.falls, passed: hard.passed, look: game.progress.look)
        add(wall, W / 2, top + 216).cascade()
        var keys = [
            key(text("hard_share"), "share") { [unowned self] in self.share() },
            key(text("run_restart"), "start") { [game] in _ = game.hard.start(); game.climb() },
            key(text("back"), "back") { [game] in game.menu() }
        ]
        if !Hardcore.ranking.isEmpty {
            keys.insert(key(text("run_ranking").replacingOccurrences(of: " ›", with: ""), "ranking") { [unowned self] in
                self.game.achievements.ranking(from: self.game, ofClimbs: true) { [weak self] in self?.listed($0) }
            }, at: 1)
        }
        row(keys, gap: 20, y: top + 334)
        if !UIAccessibility.isReduceMotionEnabled { count.beat(1.15, 0.4) }
    }

    private func share() {
        let sheet = UIActivityViewController(activityItems: [picture()], applicationActivities: nil)
        if let button = subviews.lazy.flatMap(\.subviews).first(where: { $0.accessibilityIdentifier == "share" }) { sheet.popoverPresentationController?.sourceView = button }
        game.present(sheet, animated: true)
    }

    /// The same, without the keys, for others to see.
    func picture() -> UIImage {
        let size = CGSize(width: 1200, height: 675), format = UIGraphicsImageRendererFormat(), hard = game.hard
        format.scale = 1
        let card = UIView(frame: CGRect(origin: .zero, size: size))
        card.backgroundColor = paint.ground
        func write(_ string: String, _ font: UIFont, _ y: CGFloat) {
            let words = Text(string, font, paint.ink).fit(size.width - 80)
            card.addSubview(words)
            words.at(size.width / 2, y)
        }
        write("Progressbar · \(Hardcore.name)", Fonts.heavy(34), 66)
        write(hard.total == 0 ? text("hard_none") : String(hard.total), Fonts.heavy(hard.total == 0 ? 120 : 190), 210)
        write([hard.total == 0 ? nil : text("hard_falls"), Hard.write(hard.elapsed)].compactMap { $0 }.joined(separator: " · "), Fonts.medium(34), 334)
        let wall = Wall(falls: hard.falls, passed: hard.passed, look: game.progress.look)
        card.addSubview(wall)
        wall.transform = .init(scaleX: 1.75, y: 1.75)
        wall.at(size.width / 2, 510)
        return UIGraphicsImageRenderer(size: size, format: format).image { card.layer.render(in: $0.cgContext) }
    }
}

/// A bar for each level: whole where nobody fell, in as many pieces as needed elsewhere, empty where the level was left.
final class Wall: UIView {
    private static let columns = 10, cell = CGSize(width: 60, height: 12)

    init(falls: [Int: Int], passed: Set<Int>, look: Look) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        let rows = (Levels.order.count + Wall.columns - 1) / Wall.columns
        sized(CGFloat(Wall.columns) * Wall.cell.width, CGFloat(rows) * Wall.cell.height)
        for (index, id) in Levels.order.enumerated() {
            let paint = Hardcore.paint(index + 1, look), bar = group((CGFloat(index % Wall.columns) + 0.5) * Wall.cell.width, (CGFloat(index / Wall.columns) + 0.5) * Wall.cell.height)
            let pieces = min(5, falls[id, default: 0] + 1), gap: CGFloat = 4, wide = (52 - gap * CGFloat(pieces - 1)) / CGFloat(pieces)
            for piece in 0..<pieces {
                let part = bar.group(-26 + wide / 2 + CGFloat(piece) * (wide + gap), pieces == 1 ? 0 : [-0.6, 1.2, -1.4, 0.8, -0.4][piece])
                part.box(-wide / 2, -3, wide / 2, 3, round: pieces == 1 ? 3 : 1.5, passed.contains(id) ? paint.track : paint.fill, stroke: passed.contains(id) ? paint.line : nil, width: 1)
                // Always the same for the same fall: it is a picture one may look at again
                if pieces > 1 { part.transform = .init(rotationAngle: [-0.10, 0.16, -0.14, 0.2, -0.12][(piece + index) % 5]) }
            }
        }
    }

    required init?(coder: NSCoder) { nil }

    /// Laid one after the other, from the first level up.
    func cascade() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        for (index, bar) in subviews.enumerated() { bar.pop(after: 0.3 + Double(index) * 0.012) }
    }
}
