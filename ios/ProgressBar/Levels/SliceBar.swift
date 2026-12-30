import UIKit

/// The bar is not too empty, it is too long: slice off what is empty.
final class SliceBar: Level {
    private var fill: CGFloat = 0, end: CGFloat = 0
    private var from: CGPoint?
    private var isBusy = false, cuts = 0
    private let track = UIView(), inner = UIView(), scissors = UIView(), blades = [Shape(), Shape()]
    private var falling: [(view: UIView, speed: CGFloat)] = []
    override var overflow: CGRect { track.frame }

    override func build() {
        bar.isHidden = true
        fill = barWidth * 0.61
        end = barWidth
        track.backgroundColor = paint.track
        track.clipsToBounds = true
        track.layer.cornerRadius = 17
        track.isUserInteractionEnabled = false
        inner.backgroundColor = paint.fill
        track.addSubview(inner)
        addSubview(track)
        lay(0)
        drawScissors()
        // They come and go under the bar, snipping
        scissors.transform = .init(scaleX: 1.2, y: 1.2)
        idle(add(scissors, W / 2, below + 8)) { .init(translationX: CGFloat(sin($0 * 1.1)) * 90, y: 0).scaledBy(x: 1.2, y: 1.2) }
        snip()
    }

    /// Two halves turning around their screw, each with its blade, its shank and its ring.
    private func drawScissors() {
        for (blade, side) in zip(blades, [-1, 1] as [CGFloat]) {
            blade.shape.fillColor = paint.ink.cgColor
            blade.draw { path in
                path.move(to: CGPoint(x: -side * 5, y: 6))
                path.addLine(to: CGPoint(x: side * 4, y: 4))
                path.addQuadCurve(to: CGPoint(x: -side, y: -48), controlPoint: CGPoint(x: side * 6, y: -26))
                path.close()
            }
            let ring = Shape(stroke: paint.ink, width: 5)
            ring.draw { path in
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: -side * 5, y: 22))
                path.append(UIBezierPath(ovalIn: CGRect(x: -side * 9 - 10, y: 20, width: 20, height: 26)))
            }
            blade.addSubview(ring)
            scissors.addSubview(blade)
        }
        let screw = Shape(fill: paint.ground)
        screw.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -2.5, y: -2.5, width: 5, height: 5))) }
        scissors.addSubview(screw)
    }

    private func snip() {
        let open = CGFloat(8 + 14 * abs(sin(time * 3.2))) * .pi / 180
        blades[0].transform = .init(rotationAngle: -open)
        blades[1].transform = .init(rotationAngle: open)
    }

    private func lay(_ push: CGFloat) {
        track.frame = CGRect(x: barLeft, y: barY - 17, width: end, height: 34)
        inner.frame = CGRect(x: 0, y: 0, width: min(end, fill + push), height: 34)
    }

    override func tick(_ dt: Double) {
        snip()
        if !isBusy { lay(CGFloat(max(0, sin(time * 4))) * 9) }
        for index in falling.indices {
            falling[index].speed += 1500 * CGFloat(dt)
            falling[index].view.center.y += falling[index].speed * CGFloat(dt)
            falling[index].view.transform = falling[index].view.transform.rotated(by: CGFloat(dt) * 0.6)
        }
        falling.filter { $0.view.center.y > H + 200 }.forEach { $0.view.removeFromSuperview() }
        falling.removeAll { $0.view.center.y > H + 200 }
    }

    override func down(_ p: CGPoint) { from = p }

    override func move(_ p: CGPoint) {
        guard let a = from, !isBusy, min(a.y, p.y) < barY - 17, max(a.y, p.y) > barY + 17 else { return }
        from = nil
        cut(a.x + (p.x - a.x) * (barY - a.y) / (p.y - a.y))
    }

    /// A mere touch on the bar cuts it too, for who does not slice well.
    override func up(_ p: CGPoint) {
        if let a = from, !isBusy, abs(p.y - barY) < 30, p.distance(to: a) < 12 { cut(p.x) }
        from = nil
    }

    private func cut(_ x: CGFloat) {
        let x = x - barLeft
        guard x > 20, x < end - 6 else { return }
        cuts += 1
        Sounds.shared.play(.slice)
        tap(.medium)
        if x < fill - 14 {
            // What is cut off the full part falls with the rest, then grows again
            isBusy = true
            drop(x, end, paint.track)
            drop(x, fill, paint.fill)
            let keep = end
            end = x
            lay(0)
            shake(track)
            after(0.8) { [unowned self] in self.end = keep; self.isBusy = false }
            return
        }
        let cut = max(x, fill)
        drop(cut, end, paint.track)
        end = cut
        lay(0)
        guard end - fill < 32 else { return }
        if cuts == 1 { game.achievements.earn(.steadyHand) }
        isBusy = true
        after(0.35) { [unowned self] in
            UIView.animate(withDuration: 0.26) { self.end = self.barWidth; self.fill = self.barWidth; self.lay(0) }
            self.after(0.32) { [unowned self] in self.filled = 100 }
        }
    }

    private func drop(_ from: CGFloat, _ to: CGFloat, _ color: UIColor) {
        guard to - from > 2 else { return }
        let piece = UIView(frame: CGRect(x: barLeft + from, y: barY - 17, width: to - from, height: 34))
        piece.backgroundColor = color
        piece.layer.cornerRadius = 12
        piece.isUserInteractionEnabled = false
        insertSubview(piece, belowSubview: track)
        falling.append((piece, 0))
    }
}
