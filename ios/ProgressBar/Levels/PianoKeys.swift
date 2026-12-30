import UIKit

/// Seven keys to be lit together, that go out too fast to be tapped: slide over them all.
final class PianoKeys: Level {
    private static let glow = 0.75
    private var notes: [UIView] = [], lights: [UIView] = [], sharps: [(view: UIView, after: Int)] = [], left = [Double](repeating: 0, count: 7)
    private var finger: CGPoint?
    private var gap: CGFloat { W / 10 }
    private var high: CGFloat { (H - barY) * 0.57 }

    override func build() {
        for index in 0..<7 {
            let note = UIView().sized(gap - 6, high).named("note\(index)"), light = UIView()
            for view in [note, light] { view.isUserInteractionEnabled = false }
            // Square above and round below, as the keys of a piano
            note.layer.cornerRadius = 14
            note.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
            note.clipsToBounds = true
            note.backgroundColor = paint.track
            note.layer.borderWidth = 3
            note.layer.borderColor = paint.mid.cgColor
            light.backgroundColor = paint.fill
            note.addSubview(light)
            notes.append(add(note, W / 2 + CGFloat(index - 3) * gap, below + 4))
            lights.append(light)
        }
        // The black keys are only there to say piano: the finger goes through them
        for index in [0, 1, 3, 4, 5] {
            let sharp = UIView().sized(gap * 0.5, high * 0.5), top = UIView(frame: sharp.bounds.insetBy(dx: 4, dy: 4))
            sharp.isUserInteractionEnabled = false
            sharp.backgroundColor = paint.ground
            sharp.layer.cornerRadius = 7
            top.backgroundColor = paint.mid
            top.layer.cornerRadius = 5
            sharp.addSubview(top)
            sharps.append((add(sharp, W / 2 + (CGFloat(index) - 2.5) * gap, below + 4 - high * 0.25 - 5), index))
        }
    }

    // Several fingers light several keys, but only the first one slides
    override func touched(_ p: CGPoint) { light(p) }
    override func down(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func move(_ p: CGPoint) {
        guard let from = finger else { return }
        // A fast finger jumps over keys between two frames
        let steps = max(1, Int(from.distance(to: p) / 20))
        for step in 1...steps {
            let share = CGFloat(step) / CGFloat(steps)
            light(CGPoint(x: from.x + (p.x - from.x) * share, y: from.y + (p.y - from.y) * share))
        }
        finger = p
    }

    private func light(_ p: CGPoint) {
        guard let index = notes.firstIndex(where: { abs(p.x - $0.center.x) <= gap / 2 && abs(p.y - $0.center.y) < high / 2 + 12 }) else { return }
        if left[index] <= 0 { tap() }
        left[index] = PianoKeys.glow
    }

    override func tick(_ dt: Double) {
        left = left.map { max(0, $0 - dt) }
        if let finger { light(finger) }
        // Now and then a wave runs along the keys, as a finger would
        let wave = time.truncatingRemainder(dividingBy: 3.5) * 14 - 6
        let rises = (0..<7).map { finger == nil ? CGFloat(max(0, 1 - abs(wave - Double($0)))) * 14 : 0 }
        for index in 0..<7 {
            let share = CGFloat(left[index] / PianoKeys.glow)
            lights[index].frame = CGRect(x: 0, y: high * (1 - share), width: gap - 6, height: high * share)
            notes[index].transform = .init(translationX: 0, y: share > 0 ? 5 : -rises[index])
            notes[index].layer.borderColor = (share > 0 ? paint.fill : paint.mid).cgColor
        }
        for sharp in sharps { sharp.view.transform = .init(translationX: 0, y: -(rises[sharp.after] + rises[sharp.after + 1]) / 2) }
        filled = Double(left.filter { $0 > 0 }.count) / 7 * 100
    }
}
