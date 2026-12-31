import UIKit

/// The clock of the game is wrong: set it to the time it is.
final class WrongClock: Level {
    private enum Hand { case hours, minutes }
    /// Read here so that a test may choose the time.
    var now: () -> Date = Date.init
    private var minutes = 0.0, right = 0.0
    private var held: Hand?, last = 0.0
    private(set) var middle = CGPoint.zero
    private var radius: CGFloat = 0
    private let hours = Shape(), long = Shape(), seconds = Shape()
    private var reading: Text!

    /// Minutes since noon or midnight.
    private var wanted: Double {
        let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: now())
        return Double(parts.hour! % 12 * 60 + parts.minute!) + Double(parts.second!) / 60
    }

    private var off: Double {
        let away = abs(minutes - wanted)
        return min(away, 720 - away)
    }

    override func build() {
        bar.center.y = H - 30
        number.font = Fonts.heavy(76)
        number.fit().at(cornerLeft + number.bounds.width / 2, 58)
        radius = min(150, (H - 118) / 2)
        // Leaves the clues their corner
        middle = CGPoint(x: min(W / 2, barLeft + barWidth - 242 - radius), y: (H - 118) / 2 + 16)
        minutes = (wanted + .random(in: 185...535)).truncatingRemainder(dividingBy: 720)
        let dial = Shape(stroke: paint.ink, width: 5), marks = Shape(stroke: paint.ink, width: 4)
        dial.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -self.radius, y: -self.radius, width: self.radius * 2, height: self.radius * 2))) }
        marks.draw { path in
            for hour in 0..<12 {
                let turn = CGFloat(hour) * .pi / 6, from = self.radius - 12, to = from - (hour % 3 == 0 ? 18 : 9)
                path.move(to: CGPoint(x: sin(turn) * from, y: -cos(turn) * from))
                path.addLine(to: CGPoint(x: sin(turn) * to, y: -cos(turn) * to))
            }
        }
        let hands: [(Shape, UIColor, CGFloat, CGFloat, CGFloat)] = [
            (hours, paint.ink, 13, 0, radius * 0.5), (long, paint.fill, 7, 0, radius * 0.8), (seconds, paint.ink, 2, -18, radius * 0.85)
        ]
        add(dial, middle.x, middle.y)
        add(marks, middle.x, middle.y)
        for (hand, color, width, from, to) in hands {
            hand.shape.strokeColor = color.cgColor
            hand.shape.lineWidth = width
            hand.draw { $0.move(to: CGPoint(x: 0, y: -from)); $0.addLine(to: CGPoint(x: 0, y: -to)) }
            add(hand, middle.x, middle.y)
        }
        reading = Text("00:00", .monospacedDigitSystemFont(ofSize: 30, weight: .bold), paint.ink).fit()
        reading.sized(130, 40)
        reading.named("reading")
        add(reading, middle.x, middle.y + radius + 28)
        tick(0)
    }

    private func angle(_ p: CGPoint) -> Double { atan2(Double(p.x - middle.x), Double(middle.y - p.y)) }

    override func down(_ p: CGPoint) {
        let away = p.distance(to: middle)
        guard away < radius + 34 else { return }
        last = angle(p)
        func gap(_ turn: Double) -> Double { let d = last - turn; return abs(atan2(sin(d), cos(d))) }
        let isHours = away < radius * 0.62 && gap(minutes / 720 * 2 * .pi) < gap(minutes / 60 * 2 * .pi)
        held = isHours ? .hours : .minutes
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        let now = angle(p), turned = atan2(sin(now - last), cos(now - last))
        last = now
        minutes = (minutes + turned / (2 * .pi) * (held == .hours ? 720 : 60) + 720).truncatingRemainder(dividingBy: 720)
    }

    override func up(_ p: CGPoint) {
        if held != nil && off > 4 { seconds.shakeSideways(6); tap() }
        held = nil
    }

    override func tick(_ dt: Double) {
        func turn(_ share: Double) -> CGAffineTransform { .init(rotationAngle: CGFloat(share * 2 * .pi)) }
        hours.transform = turn(minutes / 720)
        long.transform = turn(minutes / 60)
        seconds.transform = turn(Double(Calendar.current.component(.second, from: now())) / 60)
        reading.set(String(format: "%d:%02d", minutes < 60 ? 12 : Int(minutes) / 60, Int(minutes) % 60))
        right = off <= 4 ? right + dt : 0
        filled = right * 100
    }
}
