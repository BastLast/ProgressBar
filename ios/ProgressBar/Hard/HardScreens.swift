import UIKit

/// Where who knows all the levels goes next: against the clock, or against oneself.
final class Challenges: Screen {
    override func opened() {
        title(text("challenges"), 48, W / 2, H / 2 - 146)
        let run = game.run, best = game.hard.best, wide: CGFloat = 316, apart: CGFloat = 24
        let speedrun = ChallengeCard("Speedrun", run.record.map { String(format: text("run_record"), Run.write($0)) } ?? text("speedrun_short"), paint, wide: wide).named("card_speedrun")
        speedrun.onPress = { [game] in game.show(Speedrun(game)) }
        speedrun.isEnabled = run.isUnlocked
        speedrun.alpha = run.isUnlocked ? 1 : 0.45
        let streak = speedrun.picture
        for (index, line) in [(24, -9), (0, 0), (36, 9)].enumerated() { streak.line(CGFloat(line.0), CGFloat(line.1), CGFloat(line.0) + [34, 46, 22][index], CGFloat(line.1), paint.line, 4) }
        streak.box(70, -9, 250, 9, round: 9, paint.fill)

        let hot = Hardcore.paint(1, game.progress.look)
        let hardcore = ChallengeCard(Hardcore.name, best.map { String(format: text("hard_record"), $0.falls, HardPage.write($0.time)) } ?? text("hard_short"), hot, wide: wide).named("card_hardcore")
        hardcore.onPress = { [game] in game.show(HardPage(game)) }
        for piece in 0..<4 {
            let fill = Hardcore.paint(piece * Hardcore.heatLevels + 1, game.progress.look).fill, part = hardcore.picture.group(CGFloat(piece) * 62 + 31, [-2, 4, -4, 3][piece])
            part.box(-27, -9, 27, 9, round: piece == 0 || piece == 3 ? 9 : 3, fill)
            part.transform = .init(rotationAngle: [-0.05, 0.12, -0.1, 0.07][piece])
        }
        let isRanked = !Hardcore.ranking.isEmpty, y = H / 2 + 8
        for (card, side, ofClimbs) in [(speedrun, -1, false), (hardcore, 1, true)] as [(ChallengeCard, CGFloat, Bool)] {
            let x = W / 2 + side * (wide + apart) / 2
            add(card, x, y)
            guard !ofClimbs || isRanked else { continue }
            let ranking = Link(text("run_ranking"), paint).named(ofClimbs ? "ranking_hardcore" : "ranking_speedrun")
            ranking.onPress = { [unowned self] in self.game.achievements.ranking(from: self.game, ofClimbs: ofClimbs) { [weak self] in self?.listed($0) } }
            add(ranking, x, y + card.bounds.height / 2 + 30)
        }
        add(BackSign(self), 34, 34)
    }
}

/// A challenge: its drawing, its name, and the best one has done.
private final class ChallengeCard: UIControl {
    var onPress: (() -> Void)?
    /// Drawn from the left, 250 wide, around its middle line.
    let picture = UIView()

    init(_ name: String, _ words: String, _ paint: Paint, wide: CGFloat) {
        super.init(frame: .zero)
        let title = Text(name, Fonts.heavy(34), paint.ink, kern: -1).fit(), line = Text(words, Fonts.medium(16), paint.ink).fit(wide - 40)
        sized(wide, 186)
        backgroundColor = paint.ground
        layer.cornerRadius = 26
        layer.borderWidth = 2
        layer.borderColor = paint.line.cgColor
        picture.isUserInteractionEnabled = false
        for view in [picture, title, line] { addSubview(view) }
        picture.at((wide - 250) / 2, 46)
        title.at(wide / 2, 96)
        line.at(wide / 2, 143)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "\(name). \(words)"
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    @objc private func pressed() { onPress?() }
    override func accessibilityActivate() -> Bool { if isEnabled { onPress?() }; return isEnabled }
    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: isHighlighted ? 0.06 : 0.14, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.transform = self.isHighlighted ? .init(scaleX: 0.96, y: 0.96) : .identity
            }
        }
    }
}

/// Where a climb starts and goes on, with what there is to know of it in a few words.
final class HardPage: Screen {
    init(_ game: Game) {
        let hard = game.hard, place = hard.next.flatMap { Levels.order.firstIndex(of: $0) }.map { $0 + 1 } ?? 1
        super.init(game, paint: Hardcore.paint(place, game.progress.look))
    }

    required init?(coder: NSCoder) { nil }

    /// Without the seconds: they are not what counts here.
    static func write(_ time: TimeInterval) -> String { String(format: "%d:%02d", Int(time) / 3600, Int(time) / 60 % 60) }

    override func opened() {
        let hard = game.hard, record = hard.best.map { String(format: text("hard_record"), $0.falls, HardPage.write($0.time)) }
        title(Hardcore.name, 64, W / 2, H / 2 - 98).named("hard_title")
        words(text("hard_rules"), 20, W / 2, H / 2 - 22, width: 560).named("hard_text")
        var keys = [key(text(hard.next == nil ? "run_go" : "run_restart"), "start") { [unowned self] in self.start() }, key(text("back"), "back") { [game] in game.show(Challenges(game)) }]
        if let next = hard.next, let place = Levels.order.firstIndex(of: next) {
            keys.insert(key(String(format: text("run_resume"), "\(place + 1)"), "go_on") { [game] in game.climb() }, at: 0)
        }
        row(keys, gap: 28, y: H / 2 + 76)
        var below: [UIView] = []
        // The climb under way, or the best one
        if let line = hard.next != nil ? String(format: text("hard_falls_count"), hard.total) : record { below.append(Text(line, Fonts.medium(16), paint.ink).fit().named("hard_record")) }
        if hard.hasPractice {
            let practice = Link(text("hard_practice") + " ›", paint).named("practice")
            practice.onPress = { [game] in game.show(LevelChoice(game, isPractice: true)) }
            below.append(practice)
        }
        if !Hardcore.ranking.isEmpty {
            let ranking = Link(text("run_ranking"), paint).named("ranking")
            ranking.onPress = { [unowned self] in self.game.achievements.ranking(from: self.game, ofClimbs: true) { [weak self] in self?.listed($0) } }
            below.append(ranking)
        }
        if !below.isEmpty { row(below, gap: 24, y: H / 2 + 144) }
    }

    /// Giving up a climb that took hours is worth a question.
    private func start() {
        guard game.hard.next != nil, game.hard.next != Levels.order.first else { begin(); return }
        ask(text("hard_restart_sure"), [
            key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
            key(text("run_restart"), "sure") { [unowned self] in self.begin() }
        ])
    }

    private func begin() {
        _ = game.hard.start()
        game.climb()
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
        let lines = [hard.total == 0 ? nil : text("hard_falls"), HardPage.write(hard.elapsed), hard.isRecord ? text("hard_new_record") : nil].compactMap { $0 }
        words(lines.joined(separator: " · "), 20, W / 2, top + 126, width: W - 110).named("hard_text")
        wall = Wall(falls: hard.falls, passed: hard.passed, look: game.progress.look)
        add(wall, W / 2, top + 216).cascade()
        var keys = [
            key(text("hard_share"), "share") { [unowned self] in self.share() },
            key(text("run_restart"), "start") { [game] in _ = game.hard.start(); game.climb() },
            key(text("back"), "back") { [game] in game.show(HardPage(game)) }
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
        write([hard.total == 0 ? nil : text("hard_falls"), HardPage.write(hard.elapsed)].compactMap { $0 }.joined(separator: " · "), Fonts.medium(34), 334)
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
