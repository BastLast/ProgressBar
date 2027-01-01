import UIKit

/// The bar is that of a video, and a long one: a plant that grows. Two quick touches on the right skip ten seconds,
/// which are a day of the plant.
///
/// HARDCORE: the video loads, by fits and starts. Skipping beyond what has come is a fall.
final class VideoBar: Level {
    /// How far the bar is from the bottom of the screen.
    private static let barUp: CGFloat = 50
    private let clock = Text("0:00 / 1:40", Fonts.medium(14), .white), buffer = UIView()
    private var film: Picture!
    private var isPlaying = true, last = -1.0, side = 0.0, isStreak = false, pauseAt: Double?, from: CGPoint?, shown = -1
    /// What the plant shows, which catches up with the video; how seen the last skip is, and the sign in the middle.
    private var grown: CGFloat = 0, skipped: CGFloat = 0, told: CGFloat = 3, age: CGFloat = 0, isOdd = false
    /// How far the video has come, in the HARDCORE mode, and when more of it does.
    private(set) var loaded = 10.0
    private var nextLoad = 1.2
    override var fuse: Double { 45 }
    private var low: CGFloat { H - barY }

    override func build() {
        // Waiting is a way too: the screen must not go dark meanwhile
        UIApplication.shared.isIdleTimerDisabled = true
        let low = low, reach = barWidth / 2
        bar.center.y = H - VideoBar.barUp
        let set = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { [unowned self] in Crayon(on: $0, time: self.age).televisionSet(reach, low) }
        sendSubviewToBack(set)
        film = Picture(self, CGRect(x: -reach - 6, y: -147, width: barWidth + 12, height: low - 70 + 147), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        film.layer.cornerRadius = 12
        film.clipsToBounds = true
        number.font = Fonts.heavy(60)
        number.fit().at(cornerLeft + 12 + number.bounds.width / 2, barY - 106)
        clock.textColor = paint.ink
        clock.textAlignment = .left
        clock.fit()
        clock.bounds.size.width += 20
        add(clock, barLeft + clock.bounds.width / 2, H - 25)
        if isHard {
            buffer.backgroundColor = film.shade(0.5)
            buffer.layer.cornerRadius = 3
            bar.insertSubview(buffer, at: 0)
        }
        live(0)
    }

    override func down(_ p: CGPoint) {
        from = p
        if p.distance(to: CGPoint(x: W / 2, y: barY)) < 46 {
            toggle()
            (last, isStreak, pauseAt) = (-1, false, nil)
            return
        }
        let half = p.x > W / 2 ? 1.0 : -1.0
        // Once it skips, every touch counts, and there is more time for the next
        if half == side && time - last < (isStreak ? 0.6 : 0.38) {
            pauseAt = nil
            isStreak = true
            skipped = 1
            tap()
            if isHard && min(100, filled + 10 * half) > loaded { fall(); return }
            filled += 10 * half
        } else {
            isStreak = false
            pauseAt = time + 0.39
        }
        last = time
        side = half
    }

    /// Pulling the bar, as one would: it has no handle.
    override func move(_ p: CGPoint) {
        guard let from, p.distance(to: from) > 24 else { return }
        self.from = nil
        pauseAt = nil
        last = -1
        if abs(from.y - bar.center.y) < 32 { shake() }
    }

    override func up(_ p: CGPoint) { from = nil }

    private func toggle() {
        isPlaying.toggle()
        told = 1
        tap()
    }

    override func tick(_ dt: Double) {
        if let pauseAt, time >= pauseAt {
            self.pauseAt = nil
            toggle()
        }
        if isHard { load(dt) }
        if isPlaying && (!isHard || filled < loaded) { filled += dt }
        let seconds = Int(filled)
        if seconds != shown {
            shown = seconds
            clock.set("\(seconds / 60):" + String(format: "%02d", seconds % 60) + " / 1:40")
        }
        live(CGFloat(dt))
    }

    /// By fits and starts, never much at once.
    private func load(_ dt: Double) {
        nextLoad -= dt
        if nextLoad <= 0 {
            nextLoad = .random(in: 0.9...1.9)
            loaded = min(100, loaded + Double.random(in: 14...26))
        }
        buffer.frame = CGRect(x: 0, y: bar.bounds.midY - 3, width: bar.bounds.width * CGFloat(loaded) / 100, height: 6)
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        skipped = max(0, skipped - dt * 1.4)
        if isPlaying { told = max(0, told - dt * 1.6) }
        grown = grown.towards(CGFloat(filled) / 100, 5, dt)
        // A film has no need of more pictures than that
        isOdd.toggle()
        if isOdd || dt == 0 { film.redraw() }
    }

    private func paint(_ crayon: Crayon) {
        let reach = barWidth / 2
        crayon.window(reach, low, grown * 10 + 0.12)
        crayon.plant(low - 86, grown, isWon ? 1 : 0)
        if isHard && filled >= loaded { crayon.loadingSign(0, 0) } else if told > 0 && skipped == 0 || !isPlaying { crayon.playerSign(0, 0, isPlaying, isPlaying ? min(1, told) : 1) }
        if skipped > 0 { crayon.skipSign(reach, low, CGFloat(side), skipped) }
    }
}
