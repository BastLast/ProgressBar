import UIKit

/// The lift of ExactSum and its landing. Who is in it stands between its back and its doors.
final class Lift {
    struct State {
        let moved: CGPoint
        let sink, alarm, leaving, waited, poked, hoping, missing: CGFloat
        let isCalm: Bool
    }

    private static let tall: CGFloat = 172, head: CGFloat = 26
    let floor: CGFloat, left: CGFloat, right: CGFloat, reach: CGFloat
    private let paint: Paint, back: Scenery, front: Scenery, bars: Scenery
    private let cabin: UIView, doors: UIView, cables: [Shape], plate: Shape, load: Text
    private var panels: [UIView] = [], lamps: [Shape] = []
    private let arrow: Shape, gap: Shape
    private let isHard: Bool

    init(_ level: Level, isHard: Bool) {
        self.isHard = isHard
        paint = level.paint
        back = Scenery(level)
        front = Scenery(level, over: true)
        bars = Scenery(level, over: true)
        front.layer.zPosition = Rider.behindTheDoors + 1
        reach = back.reach
        floor = back.low - 26
        right = reach - 10
        left = right - 280
        let top = floor - Lift.tall, edge = back.right + 4, low = back.low + 4, x = left - 24, head = Lift.head, middle = (left + right) / 2
        let back = back, paint = paint, left = left, right = right, floor = floor
        // The shaft, behind the lift, from the bar that it hangs from
        back.box(left - 8, 8, right + 8, low, back.shade(0.07))
        for (from, to) in [(-edge, left - 8), (right + 8, edge)] { back.box(from, floor, to, low, back.shade(0.2)) }
        for tile in 0..<8 {
            let at = -edge + CGFloat(tile) * 66
            if at < left - 12 { back.line(at, floor + 2, at - 14, low, paint.ground.withAlphaComponent(0.5), 2) }
        }
        // The button that nobody needs to press
        back.box(x - 9, floor - 92, x + 9, floor - 58, round: 6, back.shade(0.22))
        arrow = back.facet(back.shade(0.6), (x - 5, floor - 72), (x, floor - 79), (x + 5, floor - 72))
        cables = [left + 60, right - 60].map { back.line($0, 10, $0, top, back.shade(0.4), 4) }
        cabin = back.group()
        cabin.box(left, top, right, floor + 7, round: 8, back.shade(0.3))
        cabin.box(left + 7, top + head, right - 7, floor, back.shade(0.12))
        // The rail at the back
        cabin.line(left + 16, floor - 52, right - 16, floor - 52, back.shade(0.22), 5)

        doors = front.group()
        for side in [left + 7, right - 7] {
            let window = doors.window(left + 7, top + head, right - 7, floor), panel = window.group(), wide = (right - left - 14) / 2, out: CGFloat = side < middle ? -1 : 1
            panel.box(min(side, side + out * wide), top + head, max(side, side + out * wide), floor, back.shade(0.45))
            panel.line(side - out * -1, top + head + 2, side - out * -1, floor - 2, back.shade(0.62), 3)
            panels.append(panel)
        }
        doors.box(left, top, right, top + head, round: 8, back.shade(0.3))
        plate = doors.box(middle - 31, top + 2, middle + 31, top + head - 2, round: 5, paint.ground)
        load = Text("100", Fonts.heavy(20), paint.ink).fit()
        load.isAccessibilityElement = false
        doors.addSubview(load)
        load.at(middle, top + head / 2)
        for side in isHard ? [-78, -54, 54, 78] : [-54, 54] as [CGFloat] {
            lamps.append(doors.disc(middle + side, top + head / 2, isHard ? 7 : 6, paint.fill, stroke: isHard ? back.shade(0.55) : nil, width: 2))
        }
        gap = bars.piece(stroke: paint.fill, width: 3) { _ in }
        gap.shape.lineDashPattern = [6, 5]
        gap.shape.lineCap = .butt
    }

    func show(_ now: State) {
        cabin.at(now.moved.x, now.moved.y)
        doors.at(now.moved.x, now.moved.y)
        for (cable, x) in zip(cables, [left + 60, right - 60]) {
            let end = floor - Lift.tall + now.moved.y
            cable.isHidden = end < 12
            cable.draw { $0.move(to: CGPoint(x: x, y: 10)); $0.addLine(to: CGPoint(x: x + now.moved.x, y: end)) }
        }
        // They shut on exactly 100, and only mean to otherwise
        let shut: CGFloat
        if now.leaving >= 0 { shut = min(1, now.leaving / ExactSum.doorsLast) }
        else if now.alarm >= 0 { shut = 0.1 + (now.isCalm ? 0 : 0.06 * sin(now.alarm * 40)) }
        else { shut = 0.05 + 0.17 * sin(now.poked * .pi) }
        let wide = (right - left - 14) / 2
        panels[0].center.x = wide * shut
        panels[1].center.x = -wide * shut
        let isLit = now.alarm >= 0 && now.alarm.truncatingRemainder(dividingBy: 0.26) < 0.15 || now.leaving >= 0
        plate.shape.fillColor = (isLit ? paint.fill : paint.ground).cgColor
        load.textColor = isLit ? paint.onFill : paint.ink
        arrow.shape.fillColor = (now.leaving >= 0 ? paint.fill : back.shade(0.6)).cgColor
        for (index, lamp) in lamps.enumerated() {
            // One after the other, until the doors shut
            let isOn = now.waited < ExactSum.countdown * CGFloat(ExactSum.lamps - index) / CGFloat(ExactSum.lamps)
            if isHard { lamp.shape.fillColor = (isOn ? paint.fill : paint.ground).cgColor } else { lamp.isHidden = !isLit }
        }
        // What is missing on the bar, once the right ones are in
        gap.isHidden = now.hoping < 0.4
        if !gap.isHidden {
            gap.alpha = now.isCalm ? 0.9 : 0.55 + 0.45 * sin(now.hoping * 5)
            gap.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -reach + 2 * reach * now.missing + 2, y: -6.5, width: 2 * reach * (1 - now.missing) - 3.5, height: 13), cornerRadius: 6.5)) }
        }
    }
}
