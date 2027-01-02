import UIKit

/// All is under a coat to scratch, and the bar there is an empty trough. What fills it is the coat itself: its crumbs
/// fall for real, so it must be scratched above the bar. What is scratched in front of the bar or under it is lost.
///
/// Above the bar, there is `plenty` times what it takes and none of it can miss: however it is scratched, the level can
/// be won.
///
/// HARDCORE: there are stones in the coat, which would break the bar: the finger on one is a fall. And hardly more is
/// left around them than it takes.
final class ScratchCoat: Level {
    /// How wide the finger scratches, and how much sharper than the canvas the coat is.
    private static let brush: CGFloat = 32, cell: CGFloat = 7, margin: CGFloat = 14, sharp: CGFloat = 2
    /// How much more there is above the bar than it takes to fill it.
    private static let plenty: CGFloat = 1.5
    private lazy var plenty = hard(ScratchCoat.plenty, 1.3)
    private lazy var brush = hard(ScratchCoat.brush, 26)
    override var fuse: Double { 45 }
    /// In the HARDCORE mode, where they are and how large.
    static let stone: CGFloat = 15
    private(set) lazy var stones: [CGPoint] = !isHard ? [] : ([(-0.78, 0.42), (-0.4, 0.68), (0.36, 0.34), (0.74, 0.62)] as [(CGFloat, CGFloat)]).map { CGPoint(x: W / 2 + $0 * half + .random(in: -20...20), y: area.minY + (top - area.minY) * $1) }
    /// How high the inside of the bar is, and from there to the middle of its outline.
    private static let high: CGFloat = 32, edge: CGFloat = 6.5
    private static let columns = 48
    /// How many crumbs fall at once, into the bar and beside it, and how wide they are.
    private static let mostAbove = 260, mostLost = 90, sizes: [CGFloat] = [4.5, 6.5, 9]

    /// What fell from `worth` cells of the coat: into the bar, or in front of it.
    private struct Crumb { let layer: CALayer; var place: CGPoint, speed: CGPoint; let isAbove: Bool; var worth: CGFloat }

    /// The coat is a picture for the eye, and cells that hold one share of matter each until they are scratched.
    private let cover = UIView()
    private var paper: CGContext?, isStale = false
    private var cells: [Bool] = [], across = 0
    /// How many cells fill the bar.
    private var needed: CGFloat = 1
    /// How high the crumbs lie along the bar, from 0 to 1.
    private var heap = [CGFloat](repeating: 0, count: ScratchCoat.columns)
    private var crumbs: [Crumb] = [], spare: [CALayer] = []
    private let trough = UIView(), rain = UIView(), sand = UIView(), surface = CAShapeLayer()
    private var from: CGPoint?
    /// What remains of the coat goes by itself once the bar is full.
    private var left: CGFloat = 1
    private weak var backed: UIView?

    /// Not down to the edge, where a finger that goes sideways leaves the game for another one.
    private var area: CGRect { CGRect(x: ScratchCoat.margin, y: ScratchCoat.margin, width: W - 2 * ScratchCoat.margin, height: H - ScratchCoat.margin - 38) }
    /// It is scratched from everywhere.
    override var edges: UIRectEdge { .all }
    /// From the middle of the bar to an end of its inside.
    private var half: CGFloat { barWidth / 2 - ScratchCoat.edge - 2.5 }
    private var top: CGFloat { barY - ScratchCoat.high / 2 }
    private var bottom: CGFloat { barY + ScratchCoat.high / 2 }
    override var overflow: CGRect {
        CGRect(x: W / 2 - half, y: top, width: half * 2, height: ScratchCoat.high).insetBy(dx: -ScratchCoat.edge, dy: -ScratchCoat.edge)
    }

    override func build() {
        bar.isHidden = true
        layTrough()
        cover.frame = area
        cover.isUserInteractionEnabled = false
        // There at once: what it hides must not be seen while the level fades in
        cover.alpha = 0.999
        addSubview(cover)
        rain.isUserInteractionEnabled = false
        addSubview(rain)
        spread()
        stones.forEach(layStone)
        // A corner is already scratched, where the bar ends
        scratch(CGPoint(x: W / 2 + half - 40, y: barY + 3), CGPoint(x: W / 2 + half + 2, y: barY + 3), ScratchCoat.high + 24, falls: false)
        refresh()
    }

    /// The bar, open at the top, and what lies in it.
    private func layTrough() {
        let edge = ScratchCoat.edge, inside = cup(half, bottom, 10)
        trough.isUserInteractionEnabled = false
        addSubview(trough)
        let back = Shape(fill: paint.ground), track = Shape(fill: paint.track), outline = Shape(stroke: paint.ink, width: 5)
        back.shape.path = cup(half + edge, bottom + edge, 16)
        track.shape.path = inside
        outline.shape.path = back.shape.path
        let grains = Shape(fill: paint.fill.over(paint.ground, 0.86))
        grains.draw { path in
            for _ in 0..<160 {
                let place = CGPoint(x: W / 2 + .random(in: -half...half), y: .random(in: top...bottom))
                path.append(UIBezierPath(ovalIn: CGRect(x: place.x - 2, y: place.y - 2, width: 4, height: 4)))
            }
        }
        let body = Shape(fill: paint.fill)
        body.shape.path = inside
        [body, grains].forEach(sand.addSubview)
        // Neither the grains of the ends nor those of the corners stick out of the bar
        surface.path = nil
        sand.layer.mask = surface
        let hold = UIView(), rim = CAShapeLayer()
        rim.path = inside
        hold.layer.mask = rim
        hold.addSubview(sand)
        [back, track, hold, outline].forEach(trough.addSubview)
    }

    private func cup(_ half: CGFloat, _ bottom: CGFloat, _ round: CGFloat) -> CGPath {
        let path = UIBezierPath(), left = W / 2 - half, right = W / 2 + half
        path.move(to: CGPoint(x: left, y: top))
        path.addLine(to: CGPoint(x: left, y: bottom - round))
        path.addQuadCurve(to: CGPoint(x: left + round, y: bottom), controlPoint: CGPoint(x: left, y: bottom))
        path.addLine(to: CGPoint(x: right - round, y: bottom))
        path.addQuadCurve(to: CGPoint(x: right, y: bottom - round), controlPoint: CGPoint(x: right, y: bottom))
        path.addLine(to: CGPoint(x: right, y: top))
        return path.cgPath
    }

    /// Spreads the coat.
    private func spread() {
        let area = area, sharp = ScratchCoat.sharp, cell = ScratchCoat.cell
        paper = CGContext(data: nil, width: Int(area.width * sharp), height: Int(area.height * sharp), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        // The way back to the menu keeps its corner
        let back = CGPoint(x: 28, y: 32), bite: CGFloat = 26
        across = Int(area.width / cell)
        cells = [Bool](repeating: true, count: across * Int(area.height / cell))
        for index in cells.indices { cells[index] = middle(index).distance(to: back) > bite }
        needed = CGFloat(cells.indices.filter { cells[$0] && isAbove(middle($0)) && isFree(middle($0)) }.count) / plenty
        guard let paper else { return }
        // From here on, in the points of the screen
        paper.translateBy(x: 0, y: CGFloat(paper.height))
        paper.scaleBy(x: sharp, y: -sharp)
        paper.translateBy(x: -area.minX, y: -area.minY)
        paper.addPath(UIBezierPath(roundedRect: area, cornerRadius: 18).cgPath)
        paper.setFillColor(paint.fill.over(paint.ground, 0.7).cgColor)
        paper.fillPath()
        paper.setFillColor(paint.fill.over(paint.ground, 0.62).cgColor)
        for _ in 0..<420 {
            let r = CGFloat.random(in: 1.5...4.5), room = area.insetBy(dx: r + 4, dy: r + 4)
            paper.fillEllipse(in: CGRect(x: .random(in: room.minX...room.maxX) - r, y: .random(in: room.minY...room.maxY) - r, width: r * 2, height: r * 2))
        }
        paper.setBlendMode(.clear)
        paper.setLineCap(.round)
        paper.fillEllipse(in: CGRect(x: back.x - bite, y: back.y - bite, width: bite * 2, height: bite * 2))
    }

    /// Darker than the coat, and in relief: it is seen from the start.
    private func layStone(_ p: CGPoint) {
        let stone = UIView(), size = ScratchCoat.stone
        stone.isUserInteractionEnabled = false
        stone.disc(0, 0, size + 3, paint.ground)
        stone.piece(fill: paint.ink.over(paint.ground, 0.45)) { $0.chain([(-size, 2), (-size * 0.6, -size * 0.8), (size * 0.3, -size), (size, -size * 0.2), (size * 0.7, size * 0.8), (-size * 0.5, size * 0.9)], closed: true) }
        stone.line(-size * 0.5, -size * 0.45, size * 0.15, -size * 0.6, paint.ink.over(paint.ground, 0.75), 3)
        addSubview(stone.at(p.x, p.y))
    }

    /// Whether no stone lies there.
    private func isFree(_ p: CGPoint) -> Bool { stones.allSatisfy { $0.distance(to: p) > ScratchCoat.stone } }

    /// The bar would not survive it. By the middle of the finger alone, which hides what is around it.
    private func hits(_ a: CGPoint, _ b: CGPoint) -> Bool {
        stones.contains { stone in
            let way = b - a, along = (((stone.x - a.x) * way.x + (stone.y - a.y) * way.y) / max(0.01, way.x * way.x + way.y * way.y)).clamped(0, 1)
            return stone.distance(to: CGPoint(x: a.x + way.x * along, y: a.y + way.y * along)) < ScratchCoat.stone
        }
    }

    private func crash() {
        from = nil
        Sounds.shared.play(.knock)
        trough.shakeSideways(8)
        fall()
    }

    override func down(_ p: CGPoint) {
        if hits(p, p) { crash(); return }
        from = p
        scratch(p, p, brush)
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        if hits(from, p) { crash(); return }
        scratch(from, p, brush)
        self.from = p
    }

    override func up(_ p: CGPoint) { from = nil }

    private func middle(_ index: Int) -> CGPoint {
        CGPoint(x: area.minX + (CGFloat(index % across) + 0.5) * ScratchCoat.cell, y: area.minY + (CGFloat(index / across) + 0.5) * ScratchCoat.cell)
    }

    /// Whether what is there falls into the bar.
    private func isAbove(_ p: CGPoint) -> Bool { p.y < top && abs(p.x - W / 2) < half }

    /// The cells whose square meets this rectangle.
    private func indices(in rect: CGRect) -> [Int] {
        let cell = ScratchCoat.cell, area = area
        let rows = max(0, Int((rect.minY - area.minY) / cell))..<max(0, min(cells.count / across, Int((rect.maxY - area.minY) / cell) + 1))
        let columns = max(0, Int((rect.minX - area.minX) / cell))..<max(0, min(across, Int((rect.maxX - area.minX) / cell) + 1))
        return rows.flatMap { row in columns.map { row * across + $0 } }
    }

    /// Takes the coat off along a line: only what was still there falls, or vanishes.
    private func scratch(_ a: CGPoint, _ b: CGPoint, _ width: CGFloat, falls: Bool = true) {
        paper?.setLineWidth(width)
        paper?.move(to: a)
        paper?.addLine(to: CGPoint(x: b.x + 0.1, y: b.y))
        paper?.strokePath()
        isStale = true
        let way = b - a, square = max(0.01, way.x * way.x + way.y * way.y)
        var above: [Int] = [], lost: [Int] = []
        let around = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(way.x), height: abs(way.y)).insetBy(dx: -width / 2, dy: -width / 2)
        for index in indices(in: around) where cells[index] {
            let p = middle(index), along = (((p.x - a.x) * way.x + (p.y - a.y) * way.y) / square).clamped(0, 1)
            guard p.distance(to: CGPoint(x: a.x + way.x * along, y: a.y + way.y * along)) < width / 2 else { continue }
            cells[index] = false
            if isAbove(p) { above.append(index) } else { lost.append(index) }
        }
        guard falls else { return }
        crumble(above, true)
        crumble(lost, false)
    }

    /// Each cell is a crumb; when too many are falling already, fewer are seen, and each is worth more.
    private func crumble(_ fallen: [Int], _ isAbove: Bool) {
        guard !fallen.isEmpty else { return }
        let falling = crumbs.filter { $0.isAbove == isAbove }.count
        let seen = min(fallen.count, (isAbove ? ScratchCoat.mostAbove : ScratchCoat.mostLost) - falling)
        guard seen > 0 else {
            if let last = crumbs.lastIndex(where: { $0.isAbove == isAbove }) { crumbs[last].worth += CGFloat(fallen.count) }
            return
        }
        for index in 0..<seen {
            let place = middle(fallen[index * fallen.count / seen]) + CGPoint(x: .random(in: -3...3), y: .random(in: -3...3))
            crumbs.append(Crumb(layer: layer(at: place), place: place, speed: CGPoint(x: .random(in: -30...30), y: .random(in: -50...20)), isAbove: isAbove,
                                worth: CGFloat(fallen.count) / CGFloat(seen)))
        }
    }

    private func layer(at place: CGPoint) -> CALayer {
        let layer = spare.popLast() ?? {
            let new = CALayer(), size = ScratchCoat.sizes.randomElement() ?? 6
            new.bounds.size = CGSize(width: size, height: size)
            new.cornerRadius = size / 2
            new.backgroundColor = paint.fill.cgColor
            rain.layer.addSublayer(new)
            return new
        }()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.position = place
        layer.isHidden = false
        CATransaction.commit()
        return layer
    }

    private func refresh() {
        guard isStale else { return }
        isStale = false
        cover.layer.contents = paper?.makeImage()
    }

    override func tick(_ dt: Double) {
        let dt = CGFloat(dt)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for index in crumbs.indices {
            crumbs[index].speed.y += 1100 * dt
            var place = crumbs[index].place + CGPoint(x: crumbs[index].speed.x * dt, y: crumbs[index].speed.y * dt)
            if crumbs[index].isAbove { place.x = place.x.clamped(W / 2 - half + 3, W / 2 + half - 3) }
            crumbs[index].place = place
            crumbs[index].layer.position = place
        }
        let isDown = crumbs.map { $0.isAbove ? hasLanded($0) : $0.place.y > H + 10 }
        let gone = zip(crumbs, isDown).filter(\.1).map(\.0)
        crumbs = zip(crumbs, isDown).filter { !$0.1 }.map(\.0)
        for crumb in gone {
            crumb.layer.isHidden = true
            spare.append(crumb.layer)
            if crumb.isAbove { land(crumb) }
        }
        settle(dt)
        drawSand()
        CATransaction.commit()
        refresh()
        backHelp()

        let total = heap.reduce(0, +) / CGFloat(ScratchCoat.columns)
        if total > 0.999, heap.min() ?? 0 > 0.93 {
            left = max(0, left - dt * 3.5)
            cover.alpha = left
        }
        filled = left == 0 ? 100 : Double(min(0.99, total)) * 100
    }

    private func column(_ x: CGFloat) -> Int { Int((x - W / 2 + half) / (2 * half) * CGFloat(ScratchCoat.columns)).clamped(0, ScratchCoat.columns - 1) }

    private func hasLanded(_ crumb: Crumb) -> Bool { crumb.place.y >= bottom - min(heap[column(crumb.place.x)], 1) * ScratchCoat.high }

    /// A crumb that reaches the bar takes the coat off in front of it, and lies there, or beside where it is full already.
    private func land(_ crumb: Crumb) {
        uncover(crumb.place.x)
        let columns = CGFloat(ScratchCoat.columns), room = columns - heap.reduce(0, +), under = column(crumb.place.x)
        guard room > 0 else { return }
        let nearest = heap.indices.filter { heap[$0] < 1 }.min { abs($0 - under) < abs($1 - under) } ?? under
        heap[nearest] += min(room, crumb.worth / needed * columns)
    }

    /// Without any crumb, which would seem to leak from the bar.
    private func uncover(_ x: CGFloat) {
        let front = CGRect(x: x - 12, y: top, width: 24, height: ScratchCoat.high + 8)
        // As high as the bar, so that it comes out with straight edges
        if indices(in: front).contains(where: { cells[$0] }) { scratch(CGPoint(x: x - 20, y: barY + 7.5), CGPoint(x: x + 20, y: barY + 7.5), ScratchCoat.high + 15, falls: false) }
    }

    /// The heaps spread until they are level.
    private func settle(_ dt: CGFloat) {
        for _ in 0..<Int((dt * 240).rounded()) {
            for column in 0..<ScratchCoat.columns - 1 {
                let moved = (heap[column] - heap[column + 1]) * 0.35
                heap[column] -= moved
                heap[column + 1] += moved
            }
        }
    }

    private func drawSand() {
        let path = CGMutablePath(), high = ScratchCoat.high, wide = 2 * half / CGFloat(ScratchCoat.columns), start = W / 2 - half
        path.move(to: CGPoint(x: start, y: bottom))
        path.addLine(to: CGPoint(x: start, y: bottom - heap[0] * high))
        for (column, height) in heap.enumerated() { path.addLine(to: CGPoint(x: start + (CGFloat(column) + 0.5) * wide, y: bottom - height * high)) }
        path.addLine(to: CGPoint(x: start + 2 * half, y: bottom - heap[ScratchCoat.columns - 1] * high))
        path.addLine(to: CGPoint(x: start + 2 * half, y: bottom))
        path.closeSubpath()
        surface.path = path
    }

    /// What helps is written over the coat.
    private func backHelp() {
        if let helpSign, helpSign.backgroundColor == nil {
            helpSign.backgroundColor = paint.ground
            helpSign.layer.cornerRadius = 20
        }
        guard let clues, clues !== backed else { return }
        backed = clues
        let back = UIView(frame: clues.bounds.insetBy(dx: -12, dy: -10))
        back.backgroundColor = paint.ground
        back.layer.cornerRadius = 20
        back.isUserInteractionEnabled = false
        clues.insertSubview(back, at: 0)
    }
}
