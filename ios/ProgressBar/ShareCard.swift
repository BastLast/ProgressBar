import UIKit

/// What a player is proud of, drawn for others to see and to know where the game is to be had.
struct ShareCard {
    enum Feat { case run(time: TimeInterval, isRecord: Bool, passed: Int), climb(time: TimeInterval, falls: [Int: Int], passed: Set<Int>, total: Int), end }

    static let site = "progressbar.bastlast.com", size = CGSize(width: 1200, height: 675)
    let feat: Feat, paint: Paint, look: Look, levels: Int

    /// What goes with the picture, wherever it is sent.
    var words: String {
        let said: String
        switch feat {
        case .run(let time, _, _): said = String(format: text("share_run"), levels, Run.words(time))
        case .climb(let time, _, _, let total): said = String(format: text("share_hard"), levels, Hard.write(time), total)
        case .end: said = String(format: text("share_end"), levels)
        }
        return said + " https://" + ShareCard.site
    }

    func picture() -> UIImage {
        let size = ShareCard.size, card = UIView(frame: CGRect(origin: .zero, size: size)), format = UIGraphicsImageRendererFormat()
        format.scale = 1
        card.backgroundColor = paint.ground
        /// Its left end there, or its middle, or its right end.
        func write(_ string: String, _ font: UIFont, _ colour: UIColor, _ x: CGFloat, _ y: CGFloat, from anchor: CGFloat = 0.5, most: CGFloat = 1080) {
            let words = Text(string, font, colour)
            words.fit(4000)
            let scale = min(1, most / words.bounds.width), wide = words.bounds.width * scale
            words.transform = .init(scaleX: scale, y: scale)
            card.addSubview(words)
            words.at(x + (0.5 - anchor) * wide, y)
        }
        let pale = paint.ink.over(paint.ground, 0.62)
        write("Progressbar", Fonts.heavy(44), paint.ink, 60, 62, from: 0)
        write(String(format: text("share_on"), UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"), Fonts.medium(24), pale, 60, 108, from: 0)
        var wall = Wall(falls: [:], passed: []) { look.paint($0) }
        switch feat {
        case .run(let time, let isRecord, let passed):
            tag("SPEEDRUN", on: card)
            write(Run.words(time), Fonts.heavy(130), paint.ink, 600, 212)
            write([String(format: text("share_levels"), levels), passed > 0 ? String(format: text("run_passed"), passed) : nil, isRecord ? text("run_new_record") : nil].compactMap { $0 }.joined(separator: " · "), Fonts.medium(32), paint.ink, 600, 312)
        case .climb(let time, let falls, let left, let total):
            tag(Hardcore.name, on: card)
            write(total == 0 ? text("hard_none") : String(total), Fonts.heavy(total == 0 ? 120 : 160), paint.ink, 600, 204)
            write([total == 0 ? nil : text("hard_falls"), String(format: text("share_in"), levels, Hard.write(time))].compactMap { $0 }.joined(separator: " · "), Fonts.medium(32), paint.ink, 600, 312)
            wall = Wall(falls: falls, passed: left) { Hardcore.paint($0, look) }
        case .end:
            write("\(levels) / \(levels)", Fonts.heavy(140), paint.ink, 600, 208)
            write(text("the_end").components(separatedBy: "\n")[0], Fonts.medium(32), paint.ink, 600, 312)
        }
        card.addSubview(wall)
        wall.transform = .init(scaleX: 1.8, y: 1.62)
        wall.at(600, 452)
        // Where to get it
        card.box(0, 579, size.width, size.height, paint.fill)
        write(ShareCard.site, Fonts.heavy(36), paint.onFill, 60, 627, from: 0)
        var x: CGFloat = 1140
        for (name, logo) in [("Google Play", "google_play"), ("App Store", "app_store")] {
            let words = Text(name, Fonts.medium(26), paint.onFill).fit()
            card.addSubview(words)
            words.at(x - words.bounds.width / 2, 627)
            let sign = UIImageView(image: UIImage(named: logo)).sized(34, 34)
            sign.tintColor = paint.onFill
            card.addSubview(sign)
            sign.at(x - words.bounds.width - 30, 627)
            x -= words.bounds.width + 84
        }
        return UIGraphicsImageRenderer(size: size, format: format).image { card.layer.render(in: $0.cgContext) }
    }

    private func tag(_ name: String, on card: UIView) {
        let words = Text(name, Fonts.heavy(28), paint.onFill).fit(), wide = words.bounds.width + 44
        card.box(1140 - wide, 46, 1140, 98, round: 26, paint.fill)
        card.addSubview(words)
        words.at(1140 - wide / 2, 72)
    }
}

extension Screen {
    /// The sheet of the phone, which opens from the key that asked for it.
    func share(_ feat: ShareCard.Feat, levels: Int) {
        let card = ShareCard(feat: feat, paint: paint, look: game.progress.look, levels: levels)
        let sheet = UIActivityViewController(activityItems: [card.picture(), card.words], applicationActivities: nil)
        func find(_ view: UIView) -> UIView? { view.accessibilityIdentifier == "share" ? view : view.subviews.lazy.compactMap(find).first }
        sheet.popoverPresentationController?.sourceView = find(self) ?? self
        game.present(sheet, animated: true)
    }
}
