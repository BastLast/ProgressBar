import simd
import UIKit

/// The end of the bar is behind a wall: it goes at a constant speed, so press when it must be full.
final class BehindTheWall: Level {
    private struct Brick { let view: UIView; var speed = CGPoint.zero, spin: CGFloat = 0 }
    private enum State { case running, shown, broken }
    private var state = State.running, bricks: [Brick] = [], beats: [UIView] = [], beaten = 0
    private let wall = UIView(), plate = UIView(), gap = Shape()
    private var tolerance = 8.0
    /// Where the bar has got to; past 100, it is late.
    private(set) var reached = 0.0

    override func build() {
        // Four beats before the wall, as many behind it
        for beat in 1...4 {
            let dot = UIView().sized(10, 10)
            dot.backgroundColor = paint.line
            dot.layer.cornerRadius = 5
            dot.isUserInteractionEnabled = false
            beats.append(add(dot, x(Double(beat) * 12.5 - (beat == 4 ? 1.5 : 0)), barY + 26))
        }
        let wide = barWidth / 2 + 14, high: CGFloat = 88, columns = Int((wide / 58).rounded()), step = wide / CGFloat(columns)
        wall.sized(wide, high)
        wall.isUserInteractionEnabled = false
        plate.frame = CGRect(x: 0, y: 0, width: wide, height: high)
        plate.backgroundColor = paint.ground
        wall.addSubview(plate)
        for row in 0..<4 {
            // Every other row starts with half a brick
            var left: CGFloat = 0, long = row % 2 == 0 ? step : step / 2
            while left < wide - 1 {
                long = min(long, wide - left)
                let brick = UIView(frame: CGRect(x: left + 1.5, y: CGFloat(row) * 22 + 1.5, width: long - 3, height: 19))
                brick.backgroundColor = paint.mid
                brick.layer.cornerRadius = 4
                wall.addSubview(brick)
                bricks.append(Brick(view: brick))
                left += long
                long = step
            }
        }
        add(wall, W / 2 + wide / 2, barY + 10)
        gap.shape.strokeColor = paint.ink.cgColor
        gap.shape.fillColor = nil
        gap.shape.lineWidth = 4
        gap.isHidden = true
        add(gap, 0, 0)
        add(key("+", "key") { [unowned self] in self.press() }, W / 2, below + 22)
    }

    private func x(_ share: Double) -> CGFloat { barLeft + barWidth * CGFloat(share) / 100 }

    override func tick(_ dt: Double) {
        switch state {
        case .running:
            reached += dt * 25
            bar.set(min(100, reached))
            let beat = min(4, Int(reached / 12.5))
            if beat > beaten { beaten = beat; sound(beats[beat - 1]) }
            // It hums as long as something moves behind it, and tells no more
            let hum: CGFloat = reached > 50 ? 1.3 : 0
            wall.transform = .init(translationX: CGFloat(sin(time * 71)) * hum, y: CGFloat(cos(time * 57)) * hum)
            if reached >= 125 { show(); bar.shakeSideways() }
        case .shown: break
        case .broken:
            for index in bricks.indices {
                bricks[index].speed.y += 1500 * CGFloat(dt)
                bricks[index].view.center.x += bricks[index].speed.x * CGFloat(dt)
                bricks[index].view.center.y += bricks[index].speed.y * CGFloat(dt)
                bricks[index].view.transform = bricks[index].view.transform.rotated(by: bricks[index].spin * CGFloat(dt))
            }
        }
    }

    private func sound(_ dot: UIView) {
        dot.backgroundColor = paint.ink
        dot.transform = .init(scaleX: 1.5, y: 1.5)
        dot.hop(9, 0.3)
        tap()
        Sounds.shared.play(.step, share: 0.4)
    }

    private func press() {
        guard state == .running else { return }
        if abs(reached - 100) <= tolerance { tumble(); return }
        tolerance = 12
        show()
        shake()
    }

    private func tumble() {
        state = .broken
        bar.set(100)
        plate.isHidden = true
        wall.transform = .identity
        wall.clipsToBounds = false
        // Pushed by the end of the bar, the nearest ones fly the furthest
        for index in bricks.indices {
            let near = bricks[index].view.center.x / wall.bounds.width
            bricks[index].speed = CGPoint(x: .random(in: -120...160) + near * 120, y: -.random(in: 60...260) - near * 200)
            bricks[index].spin = .random(in: -7...7)
        }
        bar.shakeSideways(6)
        tap(.heavy)
        after(0.25) { [unowned self] in self.tap(.medium) }
        after(0.7) { [unowned self] in self.filled = 100 }
    }

    /// Seen through, the wall shows where the bar was, and how much was missing or too much.
    private func show() {
        state = .shown
        wall.transform = .identity
        UIView.animate(withDuration: 0.15) { self.wall.alpha = 0.18 }
        let a = x(min(reached, 105)), b = x(100), y = barY - 20
        gap.draw { path in
            for end in [a, b] {
                path.move(to: CGPoint(x: end, y: y - 9))
                path.addLine(to: CGPoint(x: end, y: y + 9))
            }
            path.move(to: CGPoint(x: a, y: y))
            path.addLine(to: CGPoint(x: b, y: y))
        }
        gap.isHidden = false
        after(1.3) { [unowned self] in self.restart() }
    }

    private func restart() {
        state = .running
        reached = 0
        beaten = 0
        bar.set(0)
        gap.isHidden = true
        for dot in beats { dot.backgroundColor = paint.line; dot.transform = .identity }
        UIView.animate(withDuration: 0.15) { self.wall.alpha = 1 }
    }
}
