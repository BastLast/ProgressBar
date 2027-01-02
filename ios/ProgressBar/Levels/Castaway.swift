import UIKit

/// The castaway of `AskForHelp`, whose origin is between their feet. What they do with their arms tells how proud they are.
final class Castaway: UIView {
    /// The middle of their head.
    static let head: CGFloat = -61
    /// Seconds since they fired a flare, and since they were touched; since a coconut hit them, less than 0 before it does.
    var fired = 99.0, refused = 99.0, bonked = 99.0
    /// From 0 to 1, their leap aboard; whether nobody has asked for help yet.
    var leap: CGFloat = 0, isProud = true
    private let paint: Paint
    private let chest = UIView(), face = UIView(), stars = UIView(), tune = UIView(), fishing = UIView()
    private let behind = [Shape(), Shape()], front = [Shape(), Shape()], gun = Shape(), rod = Shape(), string = Shape(), boot = Shape(), float = Shape()
    private let open = Shape(), shut = Shape(), mouth = Shape()
    private var clock = 0.0, phrase = 0
    /// Whistling, then fishing.
    private static let acts = 12.0

    init(_ paint: Paint) {
        self.paint = paint
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }
        for side in [-6, 6] as [CGFloat] {
            line(side, -22, side, -8, shade(0.55), 10)
            line(side, -8, side - 3, 0, paint.ink, 5)
        }
        func stroke(_ shape: Shape, _ colour: UIColor, _ width: CGFloat, on view: UIView) {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            view.addSubview(shape)
        }
        for (shape, outer) in zip(behind, [true, false]) { stroke(shape, outer ? paint.ground : paint.ink, outer ? 9 : 5.5, on: self) }
        addSubview(chest)
        chest.box(-16, -51, 16, -16, round: 10, paint.ground)
        chest.box(-13, -48, 13, -19, round: 7, paint.fill)
        addSubview(face)
        buildFace(shade(0.45))
        addSubview(fishing)
        stroke(rod, shade(0.55), 3, on: fishing)
        stroke(string, shade(0.55), 1.6, on: fishing)
        stroke(boot, shade(0.8), 9, on: fishing)
        boot.draw { $0.chain([(-3, 0), (-3, 14), (-13, 16)]) }
        float.shape.fillColor = paint.fill.cgColor
        float.draw { $0.disc(0, 0, 4.5) }
        fishing.addSubview(float)
        for (shape, outer) in zip(front, [true, false]) { stroke(shape, outer ? paint.ground : paint.ink, outer ? 9 : 5.5, on: self) }
        stroke(gun, paint.fill, 6, on: self)
        gun.draw { $0.line(20, -66, 17, -76) }
        addSubview(tune)
        for _ in 0..<2 {
            let note = tune.group()
            note.oval(-4, -3, 4, 3, paint.fill)
            note.line(3, -1, 3, -13, paint.fill, 2)
            note.line(3, -13, 8, -9, paint.fill, 2.5)
        }
        addSubview(stars)
        for _ in 0..<3 { stars.group().disc(0, 0, 2.6, paint.fill) }
    }

    required init?(coder: NSCoder) { nil }

    private func buildFace(_ hair: UIColor) {
        face.disc(0, 0, 16, paint.ground)
        face.disc(0, 0, 14, paint.ink)
        face.piece(fill: hair) { $0.arc(0, 0, 14, 24, 132, closed: true) }
        for lock in -2...2 {
            let x = CGFloat(lock), low = CGFloat(abs(lock))
            face.line(x * 4.6, -13 + low * 2, x * 6.4, -18 + low * 3, hair, 4.6)
        }
        for (shape, colour) in [(open, paint.ground), (mouth, paint.ground)] { shape.shape.fillColor = colour.cgColor }
        shut.shape.strokeColor = paint.ground.cgColor
        shut.shape.lineWidth = 2.4
        open.draw { $0.disc(-5, -2, 2.1); $0.disc(5, -2, 2.1) }
        shut.draw { $0.line(-7.5, -2, -2.5, -2); $0.line(2.5, -2, 7.5, -2) }
        mouth.draw { $0.disc(0, 0, 2.8) }
        for shape in [open, shut, mouth] { face.addSubview(shape) }
    }

    func live(_ dt: Double, _ isCalm: Bool) {
        clock += dt
        fired += dt
        refused += dt
        let isBonked = (0...1.1).contains(bonked), isRefusing = !isBonked && refused < 1.3, isFiring = !isBonked && !isRefusing && fired < 0.45
        let act = max(0, clock - 0.6).truncatingRemainder(dividingBy: Castaway.acts), half = Castaway.acts / 2
        let isFree = !isBonked && !isRefusing && !isFiring && leap == 0, isFishing = isFree && isProud && act > half, isIdle = isFree && !isFishing
        let squash = isBonked ? 5 * CGFloat(1 - bonked / 1.1) : 0, turned = isRefusing ? CGFloat(sin(refused * 17)) * 5 : 0
        chest.transform = .init(translationX: 0, y: squash * 0.5)
        face.center = CGPoint(x: turned * 0.5, y: Castaway.head + squash)
        let look: CGFloat = !isProud && !isRefusing ? 2.5 : -2
        for shape in [open, shut] { shape.transform = .init(translationX: turned + look, y: 0) }
        open.isHidden = isRefusing || isBonked
        shut.isHidden = !open.isHidden
        mouth.center = CGPoint(x: turned + look, y: 7.5)
        mouth.transform = isRefusing ? .init(scaleX: 0.57, y: 0.57) : .identity
        // Behind their back, as if nothing had happened
        for shape in behind {
            shape.isHidden = !isIdle
            shape.draw { $0.chain([(-11, -40), (-19, -31), (-8, -24)]); $0.chain([(11, -40), (19, -31), (8, -24)]) }
        }
        let wave = CGFloat(sin(clock * 20)) * 4, top = Castaway.head - 12
        var arms: [[(CGFloat, CGFloat)]] = []
        if leap > 0 { arms = [[(-11, -40), (-18, -52), (-16 - wave, -70)], [(11, -40), (18, -52), (16 + wave, -70)]] }
        else if isBonked { arms = [[(-11, -40), (-21, -50), (-11, top)], [(11, -40), (21, -50), (11, top)]] }
        else if isRefusing { arms = [[(-11, -40), (-15, -28), (9, -33)], [(11, -40), (15, -28), (-9, -33)]] }
        else if isFiring { arms = [[(-11, -40), (-18, -31), (-12, -24)], [(11, -40), (18, -50), (20, -66)]] }
        else if isFishing { arms = [[(-11, -40), (-16, -29), (-28, -30)], [(11, -40), (2, -27), (-19, -28)]] }
        for shape in front { shape.draw { path in for arm in arms { path.chain(arm) } } }
        gun.isHidden = !isFiring
        layFishing(isFishing, act - half, isCalm)
        tune.isHidden = !isIdle
        let whistled = Int(clock / 1.6)
        if isIdle && whistled != phrase { Sounds.shared.play(.tune, degree: [0, 2, 1, 0][whistled % 4]) }
        phrase = whistled
        for (index, note) in tune.subviews.enumerated() {
            let way = CGFloat((clock / 1.6 + Double(index) * 0.5).truncatingRemainder(dividingBy: 1))
            note.center = CGPoint(x: -22 - way * 26, y: Castaway.head + 6 - way * 8 + sin(way * 9) * 3)
            note.alpha = min(1, 1.5 * (1 - way))
        }
        stars.isHidden = !isBonked
        for (index, star) in stars.subviews.enumerated() {
            let turn = CGFloat(clock * 6 + Double(index) * 2.1)
            star.center = CGPoint(x: cos(turn) * 19, y: Castaway.head - 17 + sin(turn) * 4)
        }
    }

    /// A bite, at last: a boot.
    private func layFishing(_ isOn: Bool, _ since: Double, _ isCalm: Bool) {
        fishing.isHidden = !isOn
        guard isOn else { return }
        let pulled = CGFloat((since - Castaway.acts / 2 + 1.8) / 0.5).clamped(0, 1), tip = CGPoint(x: -98, y: -52 - pulled * 8)
        let low = 30 + (isCalm ? 0 : CGFloat(sin(clock * 3)) * 2) - pulled * 46
        rod.draw { $0.line(-20, -28, tip.x, tip.y) }
        string.draw { $0.line(tip.x, tip.y, tip.x, low) }
        boot.isHidden = pulled == 0
        float.isHidden = !boot.isHidden
        boot.center = CGPoint(x: tip.x, y: low)
        float.center = boot.center
    }
}
