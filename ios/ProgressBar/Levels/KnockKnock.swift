import UIKit

/// Someone knocks from inside the phone: knock back three times, on its back or on the table it lies on. See `DoorGuest`
/// for who it is.
///
/// In the hard version they knock two to five times: as many are to be given back, then silence. Twice. One too many is a
/// fall; one that was not heard is not, as it may be the phone's fault, nor is the rebound of one.
final class KnockKnock: Level {
    override var isStepFelt: Bool { false }

    /// What the speaker plays, the phone would feel as a knock.
    override func loudness(of sound: Sounds.Name) -> Float { isWon ? 1 : 0 }

    private static let period = 6.0, rebound = 0.15
    private var knocks: [Double] = []
    private var quiet = 0.0
    private var ear = KnockEar()
    private var nextKnock = 0.8
    private lazy var guest = DoorGuest(self, behind: true)
    /// How many knocks are to be given back, and how many times they were.
    private(set) var asked = 3
    private var answered = 0
    /// Whether they have knocked and now listen.
    var isListening: Bool { hasAsked && time > quiet }
    private var hasAsked = false
    override var fuse: Double { 50 }
    private var lastTouch = -1.0
    override var usesMotion: Bool { true }

    /// Room for a whole door above the bar, with the number on it.
    override func build() {
        bar.center.y = (H * 0.82).rounded()
        guest.floor = bar.center.y - barY - 9
        guest.step(0)
        number.font = Fonts.heavy(60)
        number.fit().at(W / 2, barY + guest.plateY())
        bringSubviewToFront(number)
    }

    override func tick(_ dt: Double) {
        guest.step(dt)
        number.transform = .init(translationX: guest.shift(), y: 0)
        if isHard, knocks.count == asked, let last = knocks.last, time - last > 1.2 { settle() }
        guard time >= nextKnock else { return }
        nextKnock = time + KnockKnock.period
        if isHard { asked = .random(in: 2...5); startOver() }
        for index in 0..<asked {
            after(Double(index) * 0.26) { [unowned self] in
                // Its own knocks move the phone for longer than they last
                self.quiet = max(self.quiet, self.time + 0.75)
                self.tap(.rigid)
                Sounds.shared.play(.knock)
                self.guest.knock(true)
            }
        }
        hasAsked = true
        quiet = time + 0.78 + Double(asked - 1) * 0.26
    }

    /// A knock on the glass moves the handle, and shows where knocking would count.
    override func touched(_ p: CGPoint) {
        lastTouch = time
        guest.tap()
    }

    /// A knock that is not heard does not cost those before.
    override func moved(_ motion: Motion, _ dt: Double) {
        let isDeaf = time <= quiet || time - lastTouch <= 0.35
        if let knock = ear.hear(motion, dt, at: time, isDeaf: isDeaf) { heard(knock) }
        if !isDeaf, let last = knocks.last, time - last > 1.5 { startOver() }
    }

    private func heard(_ knock: Double) {
        if isHard, let last = knocks.last, knock - last < KnockKnock.rebound { return }
        knocks.append(knock)
        guest.knock(false)
        nextKnock = max(nextKnock, time + hard(1.4, 2.5))
        guard isHard else {
            guest.isOpen = knocks.count > 2
            filled = Double(knocks.count) * 34
            return
        }
        if knocks.count > asked { fall() } else { filled = (Double(answered) * 100 + Double(knocks.count) * 90 / Double(asked)) / 2 }
    }

    /// As many as they gave, then nothing more: that is an answer.
    private func settle() {
        knocks = []
        answered += 1
        hasAsked = false
        nextKnock = time + 0.9
        guest.isOpen = answered == 2
        filled = Double(answered) * 50
    }

    private func startOver() {
        knocks = []
        filled = Double(answered) * 50
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        guard isEnded else { return }
        number.isHidden = guest.isOpen
        guest.step(dt)
    }
}
