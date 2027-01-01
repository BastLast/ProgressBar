import UIKit

/// Those the player of `CardGame` plays with, behind the bar: a fox, a goose and an owl, who cheat openly, with their
/// cards face down in front of them and the biscuits at stake.
final class CardPlayers {
    /// The size of the card of the player.
    static let wide: CGFloat = 212, high: CGFloat = 138
    private static let fox = 0, goose = 1, owl = 2
    /// Where each sits, and where its card lies.
    private static let seats: [CGFloat] = [-236, 84, 252]
    private static let cards = [CGPoint(x: -262, y: 66), CGPoint(x: 152, y: 48), CGPoint(x: 282, y: 78)]
    private static let skews: [CGFloat] = [-0.25, 0.1, 0.25]
    private static let cardWide: CGFloat = 92, cardHigh: CGFloat = 46
    /// The two piles of biscuits on the bar, their places once won, and how many each ends up with.
    private static let piles: [CGFloat] = [-128, -66]
    private static let wonX: CGFloat = 162, pile = 5
    private static let lasts: CGFloat = 1

    private static let ear = "M -46 -12 Q -52 -46 -46 -66 Q -22 -58 -6 -38 Z"
    private static let innerEar = "M -39 -32 Q -41 -46 -39 -54 Q -29 -49 -21 -41 Z"
    private static let foxFace = "M 0 -46 C 28 -46 48 -38 50 -12 L 62 10 C 44 18 32 42 0 42 C -32 42 -44 18 -62 10 L -50 -12 C -48 -38 -28 -46 0 -46 Z"
    private static let muzzle = "M -60 9 C -36 2 -18 4 -10 8 Q 0 0 10 8 C 18 4 36 2 60 9 C 44 18 32 42 0 42 C -32 42 -44 18 -60 9 Z"
    private static let shoulders = "M -52 110 C -52 52 -34 30 0 30 C 34 30 52 52 52 110 Z"
    private static let chest = "M -20 110 Q -26 60 0 30 Q 26 60 20 110 Z"
    private static let laugh = "M -15 22 Q 0 26 15 20 Q 12 37 0 37 Q -12 37 -15 22 Z"
    private static let smirk = "M -13 26 Q 4 35 16 20"
    private static let pout = "M -11 32 Q 0 22 11 32"
    private static let owlBody = "M -54 110 C -62 30 -60 -30 -50 -58 Q -34 -46 0 -46 Q 34 -46 50 -58 C 60 -30 62 30 54 110 Z"
    private static let crown = "M -28 -48 C -30 -88 30 -88 28 -48 Z"
    private static let band = "M -28 -48 L -27 -60 L 27 -60 L 28 -48 Z"
    private static let owlBeak = "M -9 2 Q 0 -5 9 2 L 0 20 Z"
    private static let gooseHead = "M -26 2 C -26 -24 8 -26 20 -12 C 26 -4 26 8 18 13 C 4 22 -26 22 -26 2 Z"
    private static let beak = "M 17 -12 C 30 -12 44 -4 54 4 Q 36 8 18 5 Z"
    private static let jaw = "M 18 5 Q 34 9 46 7 Q 36 16 17 13 Z"

    /// An eye, its pupil and its brow, which says what it thinks of the card.
    private struct Eye {
        let holder: UIView, open: UIView, pupil: UIView, brow: UIView, shut: UIView
        let who: Int, size: CGFloat, far: CGFloat, side: CGFloat
    }

    let front: Scenery
    private let back: Scenery, paint: Paint
    private var eyes: [Eye] = [], ears: [UIView] = [], arms: [Arm] = [], hands: [UIView] = [], notes: [UIView] = []
    private var biscuits: [[(whole: UIView, bitten: UIView)]] = [], crumbs: [UIView] = []
    private let foxBody: UIView, foxHead: UIView, owlBody: UIView, owlHead: UIView, gooseHead: UIView
    private var laugh = UIView(), smirk = UIView(), pout = UIView(), whistling = UIView()
    private var owlJaw = UIView(), hat = UIView(), gooseJaw = UIView()
    private let neckEdge = Shape(), neck = Shape()

    private struct Arm { let edge: Shape, sleeve: Shape, paw: UIView }

    /// How much of the card is seen, how full the bar is, and how much they sulk: all from 0 to 1.
    private var seen: CGFloat = 1, pot: CGFloat = 0, sulk: CGFloat = 0, won: CGFloat = 0, time: CGFloat = 0
    /// Seconds they still chew.
    private var chewing: CGFloat = 0
    /// Where a finger hides the card from them, if one does, and how far they have leaned to look round it.
    var covered: CGFloat?
    private var round: CGFloat = 0
    /// Seconds each still looks innocent, and still holds its card tight.
    private var innocent: [CGFloat] = [0, 0, 0], tight: [CGFloat] = [0, 0, 0]
    private var at = CardPlayers.seats.map { CGPoint(x: $0, y: -76) }

    init(_ back: Scenery, _ front: Scenery, _ paint: Paint) {
        (self.back, self.front, self.paint) = (back, front, paint)
        // The goose is behind the others
        let goose = back.group()
        gooseHead = UIView()
        foxBody = back.group()
        foxHead = UIView()
        owlBody = back.group()
        owlHead = UIView()
        buildGoose(goose)
        buildFox()
        buildOwl()
        for _ in 0...2 {
            let note = back.group()
            note.oval(-6, -4, 5, 4, paint.fill)
            note.line(4, 0, 4, -20, paint.fill, 3)
            note.line(4, -20, 12, -14, paint.fill, 3)
            notes.append(note)
        }
        buildTable()
    }

    // MARK: How they are drawn

    /// A thin blank around each part tells it from the next, whatever the look.
    @discardableResult
    private func part(_ view: UIView, _ path: String, _ colour: UIColor) -> UIView {
        draw(view, path, stroke: paint.ground, width: 7)
        return draw(view, path, fill: colour)
    }

    /// Lines and curves told as in a picture of the web.
    @discardableResult
    private func draw(_ view: UIView, _ path: String, fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0) -> Shape {
        view.piece(fill: fill, stroke: stroke, width: width) { shape in
            let words = path.split(separator: " ")
            var index = 0
            func point() -> CGPoint { index += 2; return CGPoint(x: Double(words[index - 2]) ?? 0, y: Double(words[index - 1]) ?? 0) }
            while index < words.count {
                index += 1
                switch words[index - 1] {
                case "M": shape.move(to: point())
                case "L": shape.addLine(to: point())
                case "Q": let by = point(); shape.addQuadCurve(to: point(), controlPoint: by)
                case "C": let by = point(), then = point(); shape.addCurve(to: point(), controlPoint1: by, controlPoint2: then)
                default: shape.close()
                }
            }
        }
    }

    private func eye(_ who: Int, in view: UIView, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ colour: UIColor, _ pupil: CGFloat, _ side: CGFloat) {
        let holder = view.group(x, y), open = holder.group(), dot: UIView, brow = holder.group()
        open.disc(0, 0, size, paint.ground)
        open.disc(0, 0, size - 2.5, colour)
        dot = open.group()
        dot.disc(0, 0, pupil, paint.ground)
        brow.line(-size * 0.75, 0, size * 0.75, 0, paint.ground, 4.5)
        let shut = holder.line(2 - size, 0, size - 2, 0, paint.ground, 4)
        eyes.append(Eye(holder: holder, open: open, pupil: dot, brow: brow, shut: shut, who: who, size: size, far: size - 2 - pupil, side: side))
    }

    private func buildFox() {
        part(foxBody, CardPlayers.shoulders, paint.fill)
        part(foxBody, CardPlayers.chest, paint.ink)
        foxBody.addSubview(foxHead)
        for side in [1, -1] as [CGFloat] {
            let mirror = foxHead.group(), ear = mirror.group(-28, -28), inside = ear.group(28, 28)
            mirror.transform = .init(scaleX: side, y: 1)
            part(inside, CardPlayers.ear, paint.fill)
            draw(inside, CardPlayers.innerEar, fill: paint.ground)
            ears.append(ear)
        }
        part(foxHead, CardPlayers.foxFace, paint.fill)
        draw(foxHead, CardPlayers.muzzle, stroke: paint.ground, width: 4)
        draw(foxHead, CardPlayers.muzzle, fill: paint.ink)
        foxHead.oval(-8, 8, 8, 18, paint.ground)
        laugh = draw(foxHead, CardPlayers.laugh, fill: paint.ground)
        smirk = draw(foxHead, CardPlayers.smirk, stroke: paint.ground, width: 4)
        pout = draw(foxHead, CardPlayers.pout, stroke: paint.ground, width: 4)
        whistling = foxHead.disc(0, 29, 4, paint.ground)
        for side in [-1, 1] as [CGFloat] { eye(CardPlayers.fox, in: foxHead, side * 21, -14, 10, paint.ink, 4.5, side) }
    }

    private func buildOwl() {
        part(owlBody, CardPlayers.owlBody, back.shade(0.48))
        for row in 0...1 {
            for feather in -1...1 {
                let x = CGFloat(feather * 22 + row * 11 - 5), y = CGFloat(42 + row * 14)
                draw(owlBody, "M \(x - 5) \(y) L \(x) \(y + 5) L \(x + 5) \(y)", stroke: paint.ground, width: 3.5)
            }
        }
        owlBody.addSubview(owlHead)
        for side in [-1, 1] as [CGFloat] { owlHead.disc(side * 22, -14, 26, back.shade(0.85)) }
        for side in [-1, 1] as [CGFloat] { eye(CardPlayers.owl, in: owlHead, side * 22, -14, 17, paint.fill, 8, side) }
        owlJaw = owlHead.group()
        part(owlJaw, CardPlayers.owlBeak, back.shade(0.3))
        part(owlHead, CardPlayers.owlBeak, paint.fill)
        hat = owlHead.group()
        part(hat, CardPlayers.crown, back.shade(0.3))
        draw(hat, CardPlayers.band, fill: paint.fill)
        hat.line(-40, -47, 40, -47, paint.ground, 14)
        hat.line(-40, -47, 40, -47, back.shade(0.3), 8)
    }

    private func buildGoose(_ goose: UIView) {
        let seat = CardPlayers.seats[CardPlayers.goose]
        goose.oval(seat - 34, -36, seat + 62, 60, stroke: paint.ground, width: 7)
        for (line, colour, width) in [(neckEdge, paint.ground, 37), (neck, paint.ink, 30)] as [(Shape, UIColor, CGFloat)] {
            line.shape.fillColor = nil
            line.shape.strokeColor = colour.cgColor
            line.shape.lineWidth = width
        }
        goose.addSubview(neckEdge)
        goose.oval(seat - 34, -36, seat + 62, 60, paint.ink)
        goose.addSubview(neck)
        let scarf = goose.group(seat + 8, -40)
        scarf.line(-16, 0, 18, 2, paint.ground, 21)
        scarf.line(14, 2, 28, 22, paint.ground, 20)
        scarf.line(14, 2, 28, 22, paint.fill, 13)
        scarf.line(-16, 0, 18, 2, paint.fill, 14)
        goose.addSubview(gooseHead)
        gooseJaw = gooseHead.group(18, 6)
        part(gooseJaw.group(-18, -6), CardPlayers.jaw, back.shade(0.6))
        part(gooseHead, CardPlayers.beak, paint.fill)
        draw(gooseHead, CardPlayers.gooseHead, fill: paint.ink)
        eye(CardPlayers.goose, in: gooseHead, 2, -2, 9, paint.ink, 4.5, 1)
    }

    private func buildTable() {
        front.box(-3000, 8, 3000, front.low + 3000, front.shade(0.09))
        for who in 0...2 {
            let hand = front.group(), colour = [paint.fill, paint.ink, front.shade(0.48)][who]
            let slanted = hand.group()
            slanted.transform = CGAffineTransform(a: 1, b: 0, c: CardPlayers.skews[who], d: 1, tx: 0, ty: 0)
            cardBack(in: slanted, CardPlayers.cardWide, CardPlayers.cardHigh)
            hands.append(hand)
            let edge = Shape(stroke: paint.ground, width: 29), sleeve = Shape(stroke: colour, width: 22)
            front.addSubview(edge)
            front.addSubview(sleeve)
            let paw = front.group()
            paw.oval(-15, -11, 15, 11, stroke: paint.ground, width: 5)
            paw.oval(-15, -11, 15, 11, who == CardPlayers.fox ? paint.ink : colour)
            for finger in [-5, 5] as [CGFloat] { paw.line(finger, 2, finger, 9, paint.ground, 3) }
            arms.append(Arm(edge: edge, sleeve: sleeve, paw: paw))
        }
    }

    func cardPaper(in view: UIView, _ wide: CGFloat, _ high: CGFloat) {
        view.box(-wide / 2, -high / 2, wide / 2, high / 2, round: high * 0.1, stroke: paint.ground, width: 6)
        view.box(-wide / 2, -high / 2, wide / 2, high / 2, round: high * 0.1, paint.ink)
    }

    /// The same lattice on all of them, that of the player included.
    @discardableResult
    func cardBack(in view: UIView, _ wide: CGFloat, _ high: CGFloat) -> UIView {
        let back = view.group(), rim = high * 0.11, right = wide / 2 - rim, low = high / 2 - rim
        cardPaper(in: back, wide, high)
        back.box(-right, -low, right, low, round: 3, paint.ground)
        back.box(1.5 - right, 1.5 - low, right - 1.5, low - 1.5, round: 3, paint.fill)
        back.piece(stroke: paint.ground, width: 2.5) { path in
            let right = right - 3, low = low - 3
            for x in stride(from: high * 0.13 - right - 2 * low, to: right, by: high * 0.26) {
                let from = max(x, -right), to = min(x + 2 * low, right)
                for way in [-1, 1] as [CGFloat] {
                    path.move(to: CGPoint(x: from, y: way * (from - x - low)))
                    path.addLine(to: CGPoint(x: to, y: way * (to - x - low)))
                }
            }
        }
        return back
    }

    /// Over all the rest: to be called once the card of the player is there.
    func pileUp() {
        crumbs = (0...5).map { _ in front.disc(0, 0, 3, front.shade(0.72)) }
        biscuits = (0...1).map { _ in (0..<CardPlayers.pile).map { _ in (biscuit(to: 26), biscuit(to: 7)) } }
    }

    private func biscuit(to right: CGFloat) -> UIView {
        let view = front.group()
        view.box(-29, -11, right + 3, 11, round: 7, paint.ground)
        view.box(-23, -4, right - 3, 4, round: 1, paint.fill)
        view.box(-26, -8.5, right, -2.5, round: 3, front.shade(0.72))
        view.box(-26, 2.5, right, 8.5, round: 3, front.shade(0.72))
        return view
    }

    // MARK: What they do

    private func isLaughing(_ who: Int) -> Bool { seen > 0.6 && innocent[who] == 0 && tight[who] == 0 && won == 0 && sin(time * 1.5 + CGFloat(who) * 2.1) > 0.1 }

    /// Whoever is touched looks elsewhere; who owns the card that is, holds it.
    func touch(_ p: CGPoint) -> Bool {
        if let who = CardPlayers.cards.firstIndex(where: { abs(p.x - $0.x) < CardPlayers.cardWide / 2 + 8 && abs(p.y - $0.y) < CardPlayers.cardHigh / 2 + 10 }) {
            tight[who] = CardPlayers.lasts
            return true
        }
        guard let who = (0...2).min(by: { p.distance(to: at[$0]) < p.distance(to: at[$1]) }), p.distance(to: at[who]) <= 75 else { return false }
        innocent[who] = CardPlayers.lasts
        return true
    }

    func step(_ dt: CGFloat, seen: CGFloat, pot: CGFloat, won: CGFloat) {
        chewing = pot < self.pot ? 0.25 : max(0, chewing - dt)
        (self.seen, self.pot, self.won) = (seen, pot, won)
        time += dt
        sulk = sulk.towards(won > 0 ? 1 : 0, 9, dt)
        round = round.towards(covered.map { $0 < 0 ? 1 : -1 } ?? 0, 9, dt)
        for who in 0...2 {
            innocent[who] = max(0, innocent[who] - dt)
            tight[who] = max(0, tight[who] - dt)
            place(who)
            hold(who)
            let age = 1 - innocent[who] / CardPlayers.lasts
            notes[who].alpha = innocent[who] > 0 ? sin(age * .pi) : 0
            notes[who].center = CGPoint(x: at[who].x + sin(age * 9) * 5 + 52 + age * 14, y: at[who].y - 18 - age * 34)
        }
        poseFox()
        poseOwl()
        poseGoose()
        eyes.forEach(look)
    }

    /// While the card turns up, they stretch to see over it; then they sit back.
    private func place(_ who: Int) {
        let stretch = sin(seen * .pi) * 20 + abs(round) * 16, side: CGFloat = who == CardPlayers.fox ? 1 : -1
        let near = (18 * seen + round * 26) * (1 - sulk) - 12 * sulk, shy = min(1, innocent[who] * 4)
        let jolt = isLaughing(who) ? abs(sin(time * 15 + CGFloat(who))) * 5 : 0
        if who == CardPlayers.goose {
            let low = sulk * 38 + sin(time * 1.3) * 5 * seen + jolt
            at[who] = CGPoint(x: 26 + round * 46 + shy * 34 - 8 * sulk, y: -64 - stretch * 1.3 - (1 - seen) * 46 - shy * 34 + low)
        } else {
            let low = jolt + 12 * sulk + sin(time * 1.7 + CGFloat(who)) * 1.5
            at[who] = CGPoint(x: CardPlayers.seats[who] + side * near * (1 - shy) - side * 8 * shy, y: -76 - stretch * (1 - shy) + low)
        }
    }

    private func turn(_ degrees: CGFloat) -> CGAffineTransform { .init(rotationAngle: degrees * .pi / 180) }

    private func poseFox() {
        foxBody.center = at[CardPlayers.fox]
        foxHead.transform = turn(7 * seen * (1 - sulk) + round * 8 - min(0.3, innocent[CardPlayers.fox]) * 30)
        for ear in ears { ear.transform = turn(-46 * sulk - 8 * (1 - seen)) }
        let isShy = innocent[CardPlayers.fox] > 0, isCross = !isShy && (sulk > 0.5 || seen < 0.35), isLoud = !isShy && !isCross && isLaughing(CardPlayers.fox)
        whistling.isHidden = !isShy
        pout.isHidden = !isCross
        laugh.isHidden = !isLoud
        smirk.isHidden = isShy || isCross || isLoud
    }

    private func poseOwl() {
        owlBody.center = at[CardPlayers.owl]
        owlHead.transform = turn(-6 * seen * (1 - sulk) + round * 8 + min(0.3, innocent[CardPlayers.owl]) * 30)
        owlJaw.center.y = open(CardPlayers.owl) * 0.25
        // Its hat comes down with its hopes
        hat.center.y = 22 * sulk - (isLaughing(CardPlayers.owl) ? abs(sin(time * 15)) * 4 : 0)
    }

    private func poseGoose() {
        let head = at[CardPlayers.goose], seat = CardPlayers.seats[CardPlayers.goose], isShy = innocent[CardPlayers.goose] > 0.125
        for line in [neckEdge, neck] {
            line.draw {
                $0.move(to: CGPoint(x: seat, y: 40))
                $0.addCurve(to: CGPoint(x: head.x + 6, y: head.y), controlPoint1: CGPoint(x: seat + 26, y: -60), controlPoint2: CGPoint(x: head.x + 92 - 30 * sulk, y: head.y - 78 + 20 * sulk))
            }
        }
        gooseHead.center = head
        gooseHead.transform = turn(isShy ? -14 : 46 * seen * (1 - sulk) + 8).concatenating(.init(scaleX: isShy ? 1.15 : -1.15, y: 1.15))
        gooseJaw.transform = turn(open(CardPlayers.goose))
    }

    /// How open a beak is, in degrees.
    private func open(_ who: Int) -> CGFloat { innocent[who] > 0 ? 8 : isLaughing(who) ? 8 + abs(sin(time * 15 + CGFloat(who))) * 18 : 0 }

    /// It looks at the card, and from closer as it vanishes.
    private func look(_ eye: Eye) {
        let who = eye.who, isShut = (time * 0.31 + CGFloat(who) * 0.37).truncatingRemainder(dividingBy: 1) < 0.035, isGoose = who == CardPlayers.goose
        eye.open.isHidden = isShut
        eye.brow.isHidden = isShut
        eye.shut.isHidden = !isShut
        let inwards = [1, 0.9, -1][who] as CGFloat, isShy = innocent[who] > 0, isTight = tight[who] > 0
        let way = isShy ? CGPoint(x: -inwards * 0.5, y: -0.9) : isTight ? CGPoint(x: -inwards * 0.3, y: 0.95) : sulk > 0.5 ? CGPoint(x: -inwards * 0.8, y: 0.5) : CGPoint(x: inwards * (0.75 - round * 0.3), y: 0.3 + 0.4 * seen)
        eye.pupil.center = CGPoint(x: way.x * eye.far, y: way.y * eye.far)
        // Sly, then worried, then cross
        let tilt: CGFloat = isShy ? -6 : isTight ? 24 : 16 * seen * (1 - sulk) - 22 * (1 - seen) - 20 * sulk
        eye.brow.center.y = -eye.size - (isShy ? 9 : isGoose ? 0 : 2 + (1 - seen) * 5)
        eye.brow.transform = turn(tilt * (isGoose ? 0.5 : eye.side))
    }

    /// Over the bar, a paw on its card.
    private func hold(_ who: Int) {
        let hold = min(1, tight[who] * 4), card = CardPlayers.cards[who], x = card.x + sin(time * 50) * 2 * hold, y = card.y - hold * 10
        hands[who].center = CGPoint(x: x, y: y)
        let from = [at[0].x - 26, CardPlayers.seats[1] + 42, at[2].x + 30][who]
        let tapping = hold == 0 ? max(0, sin(time * 6 + CGFloat(who) * 2) - 0.6) * 8 : 0
        let to = CGPoint(x: x + (from - x) * 0.35, y: y - 6 + hold * 6 - tapping)
        for line in [arms[who].edge, arms[who].sleeve] { line.draw { $0.move(to: CGPoint(x: from, y: -6)); $0.addLine(to: to) } }
        arms[who].paw.center = CGPoint(x: to.x, y: to.y + 2)
        arms[who].paw.transform = .init(scaleX: 1 + hold * 0.27, y: 1)
    }

    /// The biscuits pile up with the bar, and are eaten as long as the card is seen. Won, they jump over to the card of the player.
    func stake(_ middle: CGFloat) {
        let count = 2 + Int(CGFloat(CardPlayers.pile - 2) * pot + 0.01)
        for (pile, all) in biscuits.enumerated() {
            for (rank, biscuit) in all.enumerated() {
                let way = ((won - 0.12 - CGFloat(count - rank) * 0.07) / 0.4).clamped(0, 1), isBitten = way == 0 && rank == count - 1
                biscuit.whole.isHidden = rank >= count || isBitten
                biscuit.bitten.isHidden = rank >= count || !isBitten
                let start = CardPlayers.piles[pile], end = pile == 0 ? -CardPlayers.wonX : CardPlayers.wonX
                let from = -18 - CGFloat(rank) * 17, to = middle + 54 - CGFloat(count - 1 - rank) * 17
                let place = CGPoint(x: start + (end - start) * way + (rank % 2 == 0 ? 1.5 : -1.5), y: from + (to - from) * way - sin(way * .pi) * 50)
                biscuit.whole.center = place
                biscuit.bitten.center = place
            }
        }
        let isEating = chewing > 0 && seen >= 0.5
        for (index, crumb) in crumbs.enumerated() {
            let turn = CGFloat(index), age = (time * 1.9 + turn * 0.37).truncatingRemainder(dividingBy: 1), who = index % 2 == 0 ? CardPlayers.fox : CardPlayers.goose
            crumb.alpha = isEating ? 1 - age * age : 0
            crumb.center = CGPoint(x: at[who].x + (index % 2 == 0 ? 4 : -30) + sin(turn * 2.4) * (6 + age * 20), y: at[who].y + 34 + age * age * middle * 0.5)
        }
    }
}
