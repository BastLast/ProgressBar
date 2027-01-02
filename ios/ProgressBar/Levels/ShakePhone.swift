import UIKit

/// Shake the phone, as the trembling number suggests.
///
/// In the hard version it trembles for a while, calms down, and starts again: the phone must do as it does.
final class ShakePhone: Level {
    private var lastShake = 0.0
    override var usesMotion: Bool { true }

    /// In the hard version: whether it trembles, how long still, and for how long it has not.
    private(set) var isTrembling = true
    private var turn = 2.2, stillFor = 0.0
    /// How long a hand may take to stop, and how long the number takes to calm down.
    private static let late = 0.7, calming = 0.5

    override func tick(_ dt: Double) {
        if isHard { change(dt) }
        let wide: CGFloat = isHard ? isTrembling ? 6 * CGFloat((turn / ShakePhone.calming).clamped(0, 1)) : 0 : 6
        number.transform = .init(translationX: Int(time / 0.06) % 2 == 0 ? wide : -wide, y: 0)
        filled -= dt * 5
    }

    private func change(_ dt: Double) {
        turn -= dt
        stillFor = isTrembling ? 0 : stillFor + dt
        if turn < 0 {
            isTrembling.toggle()
            // Felt and heard as well: nobody reads a phone that is being shaken
            if !isTrembling { tap(.heavy); Sounds.shared.play(.press) }
            turn = isTrembling ? .random(in: 1.5...2.6) : .random(in: 1.1...2)
        }
        // It is paler too
        number.alpha = number.alpha.towards(isTrembling ? 1 : 0.4, 14, dt)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard (motion.force * motion.force).sum() > hard(1.8 * 1.8, 1.5 * 1.5), time - lastShake > 0.12 else { return }
        lastShake = time
        guard isHard else { filled += 8; return }
        if isTrembling { filled += 4 } else if stillFor > ShakePhone.late { fall() }
    }
}
