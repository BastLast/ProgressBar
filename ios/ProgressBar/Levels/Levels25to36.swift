import CoreHaptics
import UIKit

/// Spin the phone on the table, one full turn clockwise.
final class Level25: Level {
    private var turned = 0.0
    override var usesMotion: Bool { true }

    override func build() {
        idle(add(symbol("arrow.clockwise", 54, paint.fill), W / 2, below)) { .init(rotationAngle: CGFloat($0) * .pi / 2) }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        turned = max(0, turned - motion.spin * dt)
        filled = turned / (2 * .pi) * 100
    }
}

/// Repeat what the squares play: three of them, then four, then five. A mistake only costs the current one.
final class Level26: Level {
    /// The squares are the notes here.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press ? 0 : 1 }
    override func step(_ degree: Int, _ share: Float) {}

    private var squares: [Key] = []
    private(set) var melody: [Int] = []
    private(set) var isListening = false
    private var played = 0

    override func build() {
        squares = (0..<4).map { index in key("", "square\(index)") { [unowned self] in self.press(index) }.sized(72, 72) }
        for (index, square) in squares.enumerated() { square.accessibilityLabel = String(index + 1) }
        row(squares, gap: 28, y: below)
        play()
    }

    private func play() {
        forget()
        isListening = false
        played = 0
        melody = (0..<3 + Int(filled) / 34).map { _ in Int.random(in: 0..<4) }
        squares.forEach { $0.alpha = 0.3 }
        for (position, square) in melody.enumerated() { after(0.9 + Double(position) * 0.6) { [unowned self] in self.flash(square) } }
        after(0.9 + Double(melody.count) * 0.6) { [unowned self] in self.isListening = true }
    }

    private func flash(_ square: Int) {
        squares[square].alpha = 1
        Sounds.shared.play(.step, degree: square * 2)
        after(0.35) { [unowned self] in self.squares[square].alpha = 0.3 }
    }

    private func press(_ square: Int) {
        guard isListening, played < melody.count else { return }
        guard square == melody[played] else { shake(squares[square]); play(); return }
        flash(square)
        played += 1
        if played == melody.count {
            filled += 34
            if !isWon { play() }
        }
    }

    override func woke(after nap: TimeInterval) { play() }
}

/// The screen is a rubber stamp, which is why its number is back to front: press it face down. A small stamp leans as
/// the phone does, next to what it is to print, and a finger only gets ink on it.
final class Level27: Level {
    private var isFaceDown = false
    /// How far the screen is from facing the floor, and how far the drawing has followed.
    private var lean = Double.pi, shown = Double.pi
    private let stamp = UIView().sized(120, 120), smudge = UIView().sized(54, 72)
    override var usesMotion: Bool { true }

    override func build() {
        number.transform = .init(scaleX: -1, y: 1)
        number.textColor = paint.fill
        let wood = paint.ink.over(paint.ground, 0.45)
        // Ready to press: its handle up, its rubber down
        let neck = CAShapeLayer(), shape = UIBezierPath()
        for (index, corner) in [(52, 26), (68, 26), (80, 74), (40, 74)].enumerated() {
            let corner = CGPoint(x: corner.0, y: corner.1)
            if index == 0 { shape.move(to: corner) } else { shape.addLine(to: corner) }
        }
        shape.close()
        neck.path = shape.cgPath
        neck.fillColor = wood.cgColor
        stamp.layer.addSublayer(neck)
        stamp.addSubview(plate(38, 38, 19, wood).at(60, 18))
        stamp.addSubview(plate(108, 24, 7, wood).at(60, 84))
        stamp.addSubview(plate(96, 12, 3, paint.fill).at(60, 106))
        stamp.isUserInteractionEnabled = false
        add(stamp, W / 2 - 125, below)
        // What it leaves on the paper: this very screen, the right way round and full
        let print = plate(170, 116, 6, paint.ink.over(paint.ground, 0.12))
        title(number.text ?? "", 58, 85, 50, on: print).textColor = paint.fill
        print.addSubview(plate(124, 9, 4.5, paint.fill).at(85, 90))
        add(print, W / 2 + 125, below)
        for ring in 1...3 {
            let line = CAShapeLayer(), wide = CGFloat(ring) * 9, high = CGFloat(ring) * 12
            line.path = UIBezierPath(ovalIn: CGRect(x: 27 - wide, y: 36 - high, width: 2 * wide, height: 2 * high)).cgPath
            line.fillColor = nil
            line.strokeColor = paint.fill.cgColor
            line.lineWidth = 4
            smudge.layer.addSublayer(line)
        }
        smudge.isUserInteractionEnabled = false
        smudge.alpha = 0
        add(smudge, 0, 0)
        turn()
    }

    private func plate(_ width: CGFloat, _ height: CGFloat, _ round: CGFloat, _ colour: UIColor) -> UIView {
        let plate = UIView().sized(width, height)
        plate.backgroundColor = colour
        plate.layer.cornerRadius = round
        plate.isUserInteractionEnabled = false
        return plate
    }

    private func turn() { stamp.transform = .init(rotationAngle: CGFloat(shown)) }

    private func ink(_ p: CGPoint) {
        smudge.center = p
        smudge.alpha = 1
    }

    override func down(_ p: CGPoint) { ink(p) }
    override func move(_ p: CGPoint) { ink(p) }

    override func tick(_ dt: Double) {
        filled += dt * (isFaceDown ? 60 : -60)
        shown += (lean - shown) * min(1, 10 * dt)
        turn()
        smudge.alpha = max(0, smudge.alpha - CGFloat(dt / 1.2))
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        isFaceDown = motion.up.z < -0.87
        lean = acos(max(-1, min(1, -motion.up.z)))
    }
}

/// Keep the phone perfectly flat: the bubble of a spirit level has to stay in its middle.
final class Level28: Level {
    private var isFlat = false
    private let bubble = UIView().sized(40, 40)
    override var usesMotion: Bool { true }

    override func build() {
        bubble.backgroundColor = paint.fill
        bubble.layer.cornerRadius = 20
        bubble.isUserInteractionEnabled = false
        add(bubble, W / 2, below)
        let ring = Shape(stroke: paint.ink, width: 2)
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -28, y: -28, width: 56, height: 56))) }
        add(ring, W / 2, below)
    }

    override func tick(_ dt: Double) { filled += dt * (isFlat ? 40 : -100) }

    override func moved(_ motion: Motion, _ dt: Double) {
        // Some three degrees, which bring the bubble to the edge of its ring. Beyond, it goes away faster
        let flat = 0.05, edge = 8.0, lean = hypot(motion.up.x, motion.up.y), room = Double(H - below - 34)
        let far = lean > 0 ? (lean < flat ? lean / flat * edge : edge + (lean - flat) * 600) / lean : 0
        isFlat = motion.up.z > 0 && lean < flat
        // A bubble goes up
        bubble.center = CGPoint(x: W / 2 + CGFloat((motion.up.x * far).clamped(-Double(barWidth) / 2, Double(barWidth) / 2)),
                                y: below - CGFloat((motion.up.y * far).clamped(-room, room)))
    }
}

/// Let the game sleep: the bar only fills while nobody is looking at it.
final class Level29: Level {
    private static let nap = 5.0

    override func build() {
        let sign = Text("z z z", Fonts.heavy(44), paint.fill).fit()
        idle(add(sign, W / 2, below)) { .init(translationX: 0, y: CGFloat(sin($0 * 2 * .pi / 3.6)) * 10) }
        // The phone may have closed the game while it was asleep
        if let since = game.progress.asleepSince { after(0.4) { [unowned self] in self.woke(after: Date().timeIntervalSince(since)) } }
    }

    override func slept() { game.progress.asleepSince = Date() }

    override func woke(after nap: TimeInterval) {
        game.progress.asleepSince = nil
        filled = nap / Level29.nap * 100
    }
}

/// Copy the piece of bar and paste it in the frame, with the menu of the phone, until it is long enough.
final class Level31: Level {
    private static let piece = "█████"
    private let frameToFill = UITextField()

    override func build() {
        let piece = UITextView()
        piece.isEditable = false
        piece.isScrollEnabled = false
        piece.backgroundColor = .clear
        piece.text = Level31.piece
        piece.font = Fonts.heavy(26)
        piece.textColor = paint.fill
        piece.tintColor = paint.ink
        piece.textContainer.maximumNumberOfLines = 1
        piece.named("piece")
        let size = piece.sizeThatFits(CGSize(width: 400, height: 64))
        piece.sized(size.width + 4, size.height)
        frameToFill.sized(340, 64)
        frameToFill.layer.borderColor = paint.line.cgColor
        frameToFill.layer.borderWidth = 2
        frameToFill.layer.cornerRadius = 12
        frameToFill.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 10))
        frameToFill.leftViewMode = .always
        frameToFill.font = Fonts.heavy(26)
        frameToFill.textColor = paint.fill
        frameToFill.tintColor = paint.ink
        // The keyboard would cover the level, and has nothing to do here
        frameToFill.inputView = UIView()
        frameToFill.inputAssistantItem.leadingBarButtonGroups = []
        frameToFill.inputAssistantItem.trailingBarButtonGroups = []
        frameToFill.accessibilityLabel = text("frame")
        frameToFill.named("frame")
        frameToFill.addTarget(self, action: #selector(changed), for: .editingChanged)
        row([piece, frameToFill], gap: 28, y: below)
    }

    @objc private func changed() {
        filled = Double((frameToFill.text ?? "").filter { $0 == Level31.piece.first }.count) * 100 / 20
        if isWon { endEditing(true) }
    }
}

/// The bar follows the seconds of the clock: press when the minute strikes.
final class Level32: Level {
    private let clock = Text("", .monospacedDigitSystemFont(ofSize: 40, weight: .heavy), .white)
    private let format = DateFormatter()
    /// Read here so that a test may choose the time.
    var now: () -> Date = Date.init

    override func build() {
        format.setLocalizedDateFormatFromTemplate("jmmss")
        clock.textColor = paint.ink
        clock.set(format.string(from: now()))
        clock.fit()
        clock.sized(clock.bounds.width + 30, clock.bounds.height)
        row([clock, key("+", "key") { [unowned self] in if self.strikes { self.filled = 100 } else { self.shake() } }], gap: 28, y: below)
    }

    private var second: Int { Int(now().timeIntervalSince1970) % 60 }
    /// One second more than what the clock shows, for the time it takes to press.
    private var strikes: Bool { second <= 1 }

    override func tick(_ dt: Double) {
        clock.set(format.string(from: now()))
        bar.set(strikes ? 100 : Double(second) / 60 * 100)
    }
}

/// Go back, which nobody dares to do for fear of leaving: on an iPhone, by swiping from the left edge. The way
/// out is written on the screen instead.
final class Level33: Level {
    private var from: CGPoint?
    private let page = UIView()
    override var edges: UIRectEdge { .left }

    override func build() {
        idle(add(symbol("arrow.uturn.backward", 50, paint.fill), W / 2, below)) { .init(translationX: CGFloat(cos($0 * 2 * .pi / 1.4) - 1) * 9, y: 0) }
        // What comes from the side while the finger goes back
        page.backgroundColor = paint.fill
        page.isUserInteractionEnabled = false
        page.frame = CGRect(x: 0, y: 0, width: 0, height: H)
        page.alpha = 0.35
        addSubview(page)
    }

    /// The way out is that of the phone: whoever leaves the game finds the menu again.
    override func woke(after nap: TimeInterval) { game.menu() }

    override func down(_ p: CGPoint) { from = p.x < 45 ? p : nil }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        page.frame.size.width = max(0, p.x - from.x)
    }

    override func up(_ p: CGPoint) {
        guard let from else { return }
        self.from = nil
        if p.x - from.x > 70 { filled += 20 }
        UIView.animate(withDuration: 0.18, delay: 0, options: .allowUserInteraction) { self.page.frame.size.width = 0 }
    }
}

/// The bar lies: it is already full. Push its end back to the start, without letting go.
final class Level34: Level {
    private var left = 100.0
    private var isPushing = false

    override func build() { bar.set(100, animated: false) }

    /// Followed for the whole screen: the bar is much thinner than a finger.
    override func down(_ p: CGPoint) {
        isPushing = abs(p.x - barLeft - barWidth) < 56 && abs(p.y - barY) < 56
    }

    override func move(_ p: CGPoint) {
        guard isPushing else { return }
        left = min(left, max(0, Double((p.x - barLeft) / barWidth) * 100))
        bar.set(left)
        if left <= 2 {
            isPushing = false
            filled = 100
        }
    }

    override func up(_ p: CGPoint) {
        if isPushing && left < 100 {
            left = 100
            bar.set(100)
            shake()
        }
        isPushing = false
    }
}

/// Send back the short and long signals of the phone: three of them, then four, then five. Only the hand can
/// tell them apart; the button blinks along on a device that cannot vibrate, or once a clue was asked for.
final class Level35: Level {
    /// Only the hand listens.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press ? 0 : 1 }

    private static let short = 0.09, long = 0.5, gap = 0.3, silence = 7.0
    private lazy var button = key("+", "key") {}
    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?
    /// The signals to send back, true for the long ones.
    private(set) var message: [Bool] = []
    private(set) var isListening = false
    private var answered = 0
    private var pressedAt: Double?
    private var lastMove = 0.0

    /// Asking for it makes the button blink, so it is about the blinking: unexplained, that looks like a fault.
    override func hint(_ rank: Int) -> String { "hint_35_seen" }

    override func build() {
        add(button, W / 2, below)
        button.addTarget(self, action: #selector(pressed), for: .touchDown)
        button.addTarget(self, action: #selector(released), for: [.touchUpInside, .touchUpOutside])
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics { engine = try? CHHapticEngine(); engine?.playsHapticsOnly = true }
        message = newMessage()
        send()
    }

    override func closed() { super.closed(); engine?.stop() }

    /// Never all alike, so that there is something to tell apart.
    private func newMessage() -> [Bool] {
        var message = [true]
        while Set(message).count < 2 { message = (0..<3 + Int(filled) / 34).map { _ in .random() } }
        return message
    }

    private func send() {
        forget()
        isListening = false
        answered = 0
        pressedAt = nil
        button.alpha = 0.25
        // The engine may refuse to start, whatever the device can do: the eyes then take over
        let vibrates = engine.map { (try? $0.start()) != nil } ?? false
        var at = 0.9, events: [CHHapticEvent] = []
        for long in message {
            let lasts = long ? Level35.long : Level35.short
            events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [
                .init(parameterID: .hapticIntensity, value: 1), .init(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: at, duration: lasts))
            if !vibrates || rank > 0 {
                after(at) { [unowned self] in self.button.alpha = 1 }
                after(at + lasts) { [unowned self] in self.button.alpha = 0.25 }
            }
            at += lasts + Level35.gap
        }
        if vibrates, let engine, let pattern = try? CHHapticPattern(events: events, parameters: []) {
            player = try? engine.makePlayer(with: pattern)
            try? player?.start(atTime: CHHapticTimeImmediate)
        }
        after(at) { [unowned self] in
            self.isListening = true
            self.lastMove = self.time
            self.button.alpha = 1
        }
    }

    override func tick(_ dt: Double) {
        if isListening && pressedAt == nil && time - lastMove > Level35.silence { send() }
    }

    @objc private func pressed() { pressedAt = time }

    @objc private func released() {
        guard let start = pressedAt else { return }
        pressedAt = nil
        if isListening { answer(time - start > 0.28) }
    }

    private func answer(_ long: Bool) {
        lastMove = time
        guard long == message[answered] else { shake(); send(); return }
        answered += 1
        guard answered == message.count else { return }
        filled += 34
        if !isWon {
            message = newMessage()
            send()
        }
    }

    override func woke(after nap: TimeInterval) { send() }
}

/// Let the phone weigh nothing, as its floating number suggests: lowered all at once, without ever leaving the
/// hand. The falls add up, so a few short ones are enough. Never ask for a throw: the App Store would refuse it,
/// and rightly so.
final class Level36: Level {
    private var falling = 0.0, fallen = 0.0
    override var usesMotion: Bool { true }

    override func build() { idle(number) { .init(rotationAngle: CGFloat(sin($0 * 2 * .pi / 2.8)) * 0.14) } }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard (motion.force * motion.force).sum() < 0.5 * 0.5 else { falling = 0; return }
        falling += dt
        // Shaking crosses this too, but never for long
        guard falling > 0.03 else { return }
        fallen += dt
        filled = fallen / 0.3 * 100
    }
}
