import UIKit

/// The felt pen of `DrawBar`, see-through: what it has drunk is seen in it, and how it feels about it. Its origin is its tip.
final class FeltPen: UIView {
    /// From 0, dry, to 1.
    var ink: CGFloat = 0
    /// Whether the bar is there again.
    var isGlad = false
    /// Where the ends of the bar are, from the middle.
    var end: CGFloat = 300
    private let paint: Paint
    private let body = UIView(), shadow = Shape(), nib = Shape(), liquid = Shape(), dregs = Shape(), sweat = Shape(), mouth = Shape(), lip = Shape(), gape = Shape()
    private var pupils: [Shape] = [], crosses: [Shape] = [], lids: [Shape] = []
    /// What is seen of the ink, which goes up and down in no time rather than at once.
    private var level: CGFloat = 0, lean: CGFloat = 0, look: CGFloat = 0, age = 0.0, squeaked = 99.0
    private var tip = CGPoint(x: 0, y: Board.tray)

    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    init(_ paint: Paint) {
        self.paint = paint
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        shadow.shape.fillColor = paint.ground.withAlphaComponent(0.5).cgColor
        shadow.draw { $0.disc(0, 0, 15, 2) }
        addSubview(shadow)
        addSubview(body)
        buildBarrel()
        buildFace()
        sweat.shape.fillColor = paint.ink.cgColor
        sweat.draw { path in
            path.move(to: CGPoint(x: 0, y: -6))
            path.bend(5, 0, 4, 5, 0, 5)
            path.bend(-4, 5, -5, 0, 0, -6)
        }
        body.addSubview(sweat)
    }

    required init?(coder: NSCoder) { nil }

    private func buildBarrel() {
        let edge = shade(0.66), points: [(CGFloat, CGFloat)] = [(-3.5, 0), (3.5, 0), (6, -14), (-6, -14)]
        // Cut out from what is behind
        body.piece(stroke: paint.ground, width: 9) { $0.chain(points, closed: true) }
        body.box(-20, -126, 20, -22, round: 13, paint.ground)
        nib.draw { $0.chain(points, closed: true) }
        body.addSubview(nib)
        body.facet(edge, (-7, -12), (7, -12), (15, -27), (-15, -27))
        let glass = body.window(-16, -114, 16, -24, round: 9)
        glass.box(-16, -114, 16, -24, shade(0.16))
        for (shape, colour) in [(liquid, paint.fill), (dregs, paint.fill.withAlphaComponent(0.6))] {
            shape.shape.fillColor = colour.cgColor
            glass.addSubview(shape)
        }
        dregs.draw { $0.disc(0, -24, 16, 4) }
        body.box(-16, -114, 16, -24, round: 9, nil, stroke: edge, width: 4)
        body.line(-9, -102, -9, -92, paint.ink.withAlphaComponent(0.5), 3)
        body.box(-12, -125, 12, -114, round: 4, paint.fill)
    }

    private func buildFace() {
        for side in [-7, 7] as [CGFloat] {
            let eye = body.group(side, -74)
            eye.disc(0, 0, 7.6, paint.ground)
            eye.disc(0, 0, 6, paint.ink)
            pupils.append(eye.disc(0, 0, 2.7, paint.ground))
            crosses.append(eye.piece(stroke: paint.ground, width: 2.4) { $0.line(-2.6, -2.6, 2.6, 2.6); $0.line(-2.6, 2.6, 2.6, -2.6) })
            lids.append(eye.line(-4, 0, 4, 0, paint.ground, 2.4))
        }
        // Read on the ink as well as without it
        for (shape, colour, width) in [(lip, paint.ground, 7), (mouth, paint.ink, 2.8)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            body.addSubview(shape)
        }
        gape.shape.fillColor = paint.ink.cgColor
        gape.draw { $0.disc(0, -56, 4, 5) }
        body.addSubview(gape)
    }

    func squeak() { squeaked = 0 }

    func live(_ dt: CGFloat, _ finger: CGPoint?, _ half: Int?) {
        age += Double(dt)
        // A drink, and all is forgotten
        squeaked = ink > 0.9 ? 99 : squeaked + Double(dt)
        level = ink < level - 0.1 ? max(ink, level - 5 * dt) : level.towards(ink, 18, dt)
        if let finger {
            tip = CGPoint(x: tip.x.towards(finger.x, 30, dt), y: tip.y.towards(finger.y, 30, dt))
            // It leans towards the middle of the board
            lean = lean.towards(half.map { $0 == 0 ? 28 : -28 } ?? (tip.x > end * 0.5 ? -28 : 28), 9, dt)
            look = look.towards(-lean / 28, 6, dt)
        } else {
            tip = CGPoint(x: tip.x.towards(0, 7, dt), y: tip.y.towards(Board.tray, 7, dt))
            lean = lean.towards(0, 7, dt)
            // From one end to the other: that is where there is something to drink
            look = look.towards(age.truncatingRemainder(dividingBy: 3.2) < 1.6 ? -1 : 1, 7, dt)
        }
        lay(isHome: finger == nil && abs(tip.y - Board.tray) < 4, isResting: finger == nil)
    }

    private func lay(isHome: Bool, isResting: Bool) {
        let since = age.truncatingRemainder(dividingBy: 1.6), t = CGFloat(age)
        // A hop now and then, towards where it looks
        let hop = isHome && since > 1 ? CGFloat(sin((since - 1) / 0.6 * .pi)) : 0
        let shaken = squeaked < 0.5 ? CGFloat(sin(squeaked * 75) * 3.5 * (1 - squeaked * 2)) : 0
        center = tip
        shadow.isHidden = !isHome
        shadow.transform = .init(scaleX: 1 - hop * 0.27, y: 1)
        body.center = CGPoint(x: shaken, y: -hop * 9 - (isGlad ? abs(sin(t * 11)) * 13 : 0))
        body.transform = .init(rotationAngle: (lean + look * hop * 7) * .pi / 180)
        let isDry = level < 0.02, isSqueaking = squeaked < 0.9 && !isGlad, blinks = age.truncatingRemainder(dividingBy: 3.7) < 0.13
        nib.shape.fillColor = (isDry ? shade(0.4) : paint.fill).cgColor
        dregs.isHidden = !isDry
        liquid.isHidden = isDry
        // It swings with the pen
        let top = -26 - 86 * level, wave = sin(t * 9) * min(1, level * 3) * 2
        liquid.draw { $0.chain([(-17, top + wave), (17, top - wave), (17, -20), (-17, -20)], closed: true) }
        for index in 0..<2 {
            crosses[index].isHidden = !isSqueaking
            lids[index].isHidden = isSqueaking || !blinks
            pupils[index].isHidden = isSqueaking || blinks
            pupils[index].center = CGPoint(x: look * 2.4, y: isResting ? -1 : 2)
        }
        gape.isHidden = !isSqueaking
        mouth.isHidden = isSqueaking
        // Glad when it is full, worried when it is not, and as dry as can be
        mouth.draw { path in
            if self.level > 0.35 || self.isGlad { path.arc(0, -57.5, 5, 10, 160) }
            else if isDry { path.arc(0, -51, 4.5, 205, 130) }
            else { path.chain([(-5, -55), (-1.5, -58), (1.5, -54), (5, -57)]) }
        }
        lip.shape.path = mouth.shape.path
        lip.isHidden = isSqueaking
        sweat.isHidden = !(isSqueaking || !isGlad && !isDry && level < 0.35)
        let fall = (t * 1.6).truncatingRemainder(dividingBy: 1)
        sweat.center = CGPoint(x: 22 + fall * 3, y: -98 + fall * 22)
        sweat.alpha = 1 - fall
    }
}

/// A white board, what was wiped off it, and its tray, where the eraser waits; bare, where more is to be on it.
final class Board {
    static let tray: CGFloat = 196, eraser: CGFloat = 236
    private let stage: Scenery, paint: Paint, eraserView = UIView()
    private var blots: [(all: UIView, ring: Shape, drops: Shape, shine: Shape)] = []

    init(_ stage: Scenery, _ paint: Paint, _ end: CGFloat, isBare: Bool) {
        (self.stage, self.paint) = (stage, paint)
        stage.box(12 - stage.right, stage.top + 10, stage.right - 12, Board.tray, round: 14, stage.shade(0.06), stroke: stage.shade(0.3), width: 5)
        // There was a bar there
        for (from, to, y) in [(-0.8, -0.42, -3), (-0.5, -0.1, 4), (0.04, 0.38, -2), (0.3, 0.62, 5), (0.7, 0.82, -1)] as [(CGFloat, CGFloat, CGFloat)] {
            stage.line(from * end, y, to * end, y + 2, stage.shade(0.13), 13)
        }
        if !isBare { buildDoodles() }
        stage.box(-stage.reach * 0.86, Board.tray, stage.reach * 0.86, Board.tray + 11, round: 5, stage.shade(0.45))
        if !isBare { buildCap() }
        buildEraser()
        for side in [-1, 1] as [CGFloat] { buildBlot(side, end) }
    }

    private func buildDoodles() {
        stage.piece(stroke: stage.shade(0.26), width: 4) { path in
            path.disc(-236, -104, 17)
            for ray in 0..<8 {
                let angle = CGFloat(ray) * .pi / 4 + 0.2
                path.line(-236 + 26 * cos(angle), -104 + 26 * sin(angle), -236 + 35 * cos(angle), -104 + 35 * sin(angle))
            }
        }
        let note = stage.group(stage.reach * 0.72, -104)
        note.transform = .init(rotationAngle: 5 * .pi / 180)
        note.box(-38, -26, 38, 30, stage.shade(0.3))
        for (row, wide) in ([46, 58, 30] as [CGFloat]).enumerated() { note.line(-28, CGFloat(row) * 12 - 8, wide - 30, CGFloat(row) * 12 - 8, stage.shade(0.55), 3.5) }
        note.disc(0, -25, 7, paint.ground)
        note.disc(0, -25, 5.5, paint.fill)
    }

    /// The cap of the pen, lost.
    private func buildCap() {
        let cap = stage.group(-Board.eraser, Board.tray)
        cap.box(-26, -21, 20, 0, round: 7, paint.fill)
        cap.line(-14, -25, 12, -25, paint.fill, 4)
        cap.oval(16, -20, 24, -1, stage.shade(0.35))
    }

    private func buildEraser() {
        stage.addSubview(eraserView.at(Board.eraser, Board.tray))
        eraserView.box(-38, -34, 38, -12, round: 7, stage.shade(0.6))
        eraserView.line(-26, -23, 26, -23, stage.shade(0.3), 4)
        eraserView.box(-36, -14, 36, 0, round: 3, stage.shade(0.85))
        // What it ate
        for x in [-24, -6, 16] as [CGFloat] { eraserView.oval(x - 7, -6, x + 9, 0, paint.fill) }
    }

    /// A fat drop of ink, which has run a little: the end of a bar once the rest of the bar is there.
    private func buildBlot(_ side: CGFloat, _ end: CGFloat) {
        let all = stage.group(side * end, 0)
        all.accessibilityIdentifier = side < 0 ? "dot0" : "dot1"
        let ring = all.disc(0, 0, 19, nil, stroke: paint.fill.withAlphaComponent(0.35), width: 3), drops = Shape(stroke: paint.fill, width: 5)
        for (x, y, radius) in [(0, 0, 15), (-11, 5, 7), (10, -7, 8), (8, 9, 6)] as [(CGFloat, CGFloat, CGFloat)] { all.disc(x, y, radius, paint.fill) }
        all.addSubview(drops)
        blots.append((all, ring, drops, all.piece(stroke: paint.ink.withAlphaComponent(0.8), width: 3) { $0.arc(0, 0, 9, 200, 60) }))
    }

    func lay(blot side: Int, full: CGFloat, wet: CGFloat, _ t: CGFloat) {
        let one = blots[side], size = (0.5 + 0.5 * wet) * (0.55 + 0.45 * full) * (1 + 0.07 * sin(t * 4 + CGFloat(side) * 2) * wet)
        one.all.transform = .init(scaleX: side == 0 ? size : -size, y: size)
        one.ring.alpha = wet
        one.shine.alpha = wet > 0.5 ? full : 0
        one.drops.draw { for (x, long) in [(-7, 27), (5, 19)] as [(CGFloat, CGFloat)] { $0.line(x, 4, x, 4 + (long - 4) * wet * (0.4 + 0.6 * full)) } }
    }

    /// It leaps, from 0 to 1.
    func wipe(_ share: CGFloat) {
        let leap = sin(share * .pi)
        eraserView.center = CGPoint(x: Board.eraser - leap * 30, y: Board.tray - leap * 46)
        eraserView.transform = .init(rotationAngle: sin(share * .pi * 4) * 0.21)
    }
}
