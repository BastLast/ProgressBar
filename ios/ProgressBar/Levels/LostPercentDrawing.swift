import UIKit

/// The last percent of the bar of NinetyNine, as it is at an instant.
struct PercentPose {
    /// Its feet, or what it sits on; from there, it is so many times as large as it is drawn.
    var x: CGFloat = 0, y: CGFloat = 0, size: CGFloat = PercentPose.grown
    /// Lying in the bar, from 0 to 1, its eyes shut or not.
    var lie: CGFloat = 0, sleep: CGFloat = 0
    /// Where its legs are as it runs, in radians, and how wide they go; the side it goes to.
    var stride: CGFloat = 0, pace: CGFloat = 0, way: CGFloat = 0
    /// Where it looks. From 1 to -1, it turns its back.
    var gazeX: CGFloat = 0, gazeY: CGFloat = 0, turn: CGFloat = 1
    var isSeated = false
    var sad: CGFloat = 0, fright: CGFloat = 0

    /// Its size once it stands, and that of the place it has left in the bar.
    static let grown: CGFloat = 1.35, asleep: CGFloat = 0.74, hole: CGFloat = 24
}

/// The last percent of NinetyNine, the door it runs through and what is behind. Drawn the same on Android, in LostPercentDrawing.kt.
extension Crayon {
    /// A piece of the bar, its round end up, with eyes and two legs.
    func percent(_ pose: PercentPose, _ body: UIColor, _ face: UIColor) {
        let up = 1 - pose.lie, leg = either(pose.isSeated, 0, 11 * up), isBack = pose.turn < 0
        at(pose.x, pose.y - 16 * pose.fright * either(pose.isSeated, 1, 0.6), turn: 90 * pose.lie, wide: pose.size, high: pose.size) {
            if pose.isSeated {
                // Over the bar it sits on, and on the other side of it once it has turned its back
                if !isBack {
                    each(2) { one in
                        let side = one * 2 - 1, swing = 5 * sin(time * 3.2 + one * 2.2) * (1 - pose.sad)
                        limb(side * 5, -2, side * 5 + swing * 0.4, 6, body)
                        limb(side * 5 + swing * 0.4, 6, side * 5 + swing, 13, body)
                        shoe(side * 5 + swing, 16, side)
                    }
                }
            } else if up > 0.05 {
                each(2) { one in
                    let phase = pose.stride + one * 3.1416
                    let footX = (one * 2 - 1) * 5 * (1 - pose.pace * 0.7) + pose.pace * 10 * cos(phase) * either(pose.way < 0, -1, 1), footY = -max(0, pose.pace * 7 * sin(phase))
                    limb((one * 2 - 1) * 4.5, -leg - 1, footX, footY - 3, body)
                    shoe(footX, footY, either(pose.way == 0, one * 2 - 1, pose.way))
                }
            }
            at(0, -leg, turn: pose.way * pose.pace * 9 * (1 - pose.sad), wide: max(0.18, abs(pose.turn))) {
                let piece = from(-11, 0) {
                    $0.to(-11, -22)
                    $0.curve(-11, -37, 11, -37, 11, -22)
                    $0.to(11, 0)
                    $0.close()
                }
                if pose.lie < 0.95 { trace(piece, ground, 4) }
                arms(pose, up, body)
                fill(piece, body)
                if isBack { write("1%", 0, -17, 11.5, face) } else { look(pose, body, face) }
            }
        }
        if pose.fright > 0.1 { write("!", pose.x + 32, pose.y - 62 - 16 * pose.fright, 34 * min(1, pose.fright * 2), ink) }
    }

    private func limb(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat, _ colour: UIColor) {
        line(x, y, toX, toY, ground, 7.5)
        line(x, y, toX, toY, colour, 4.2)
    }

    private func shoe(_ x: CGFloat, _ y: CGFloat, _ way: CGFloat) {
        oval(x - 5.5 + way * 1.5, y - 6, x + 5.5 + way * 1.5, y + 1, ground)
        oval(x - 4.2 + way * 1.5, y - 5, x + 4.2 + way * 1.5, y, ink)
    }

    private func arms(_ pose: PercentPose, _ up: CGFloat, _ body: UIColor) {
        if up < 0.3 { return }
        for side in [-1, 1] as [CGFloat] {
            let swing = pose.pace * 5 * sin(pose.stride) * side * (1 - pose.sad)
            limb(side * 10, -13, side * (15 + 5 * pose.fright), -4 - 25 * pose.fright + swing + either(pose.isSeated, 3, 0), body)
        }
    }

    private func look(_ pose: PercentPose, _ body: UIColor, _ face: UIColor) {
        let y = -20.5 + pose.gazeY * 1.5 + pose.sad * 4, isShut = pose.sleep > 0.5 || mod(time, 3.3) < 0.11 && pose.fright < 0.1
        for side in [-1, 1] as [CGFloat] {
            let x = side * 5 + pose.gazeX * 0.9
            if isShut {
                line(x - 3, y, x + 3, y, face, 2)
            } else {
                disc(x, y, 4.8 + pose.fright, face)
                disc(x + pose.gazeX * 2.2, y + pose.gazeY * 2 + pose.sad * 1.6, 2.1, body)
                // The lids of who is sorry
                if pose.sad > 0.3 {
                    fill(through(x + side * 6, y - 1, x - side * 5, y - 5.5, x - side * 5, y - 8, x + side * 6, y - 8), body)
                }
            }
        }
        if pose.sleep > 0.5 { return }
        let low = -9.5 + pose.sad * 2, joy = 1 - 2 * pose.sad
        if pose.fright > 0.3 {
            oval(pose.gazeX - 2.6, low - 3, pose.gazeX + 2.6, low + 3.6, face)
        } else {
            trace(from(pose.gazeX - 3.6, low - joy) { $0.bend(pose.gazeX, low + joy * 3.4, pose.gazeX + 3.6, low - joy) }, face, 1.9)
        }
    }

    /// The wall, the floor and a souvenir of better days: a bar that had all of itself.
    func hallway(_ edge: CGFloat, _ low: CGFloat, _ floor: CGFloat) {
        box(-edge, floor, edge, low + 4, 0, shade(0.1))
        box(-edge, floor - 15, edge, floor - 4, 0, shade(0.1))
        line(-edge, floor, edge, floor, shade(0.34), 3)
        each(9) { one in line((one - 4) * 104 - 26, floor + 10 + mod(one, 2) * 8, (one - 4) * 104 + 26, floor + 10 + mod(one, 2) * 8, shade(0.2), 2.5) }
        // A mat in front of the door
        oval(-58, floor + 5, 58, floor + 21, shade(0.26))
        at(-206, 74, turn: 2.5 * sin(time * 0.9)) {
            line(0, -14, -34, 8, shade(0.4), 2.5)
            line(0, -14, 34, 8, shade(0.4), 2.5)
            disc(0, -14, 3.4, shade(0.6))
            box(-62, 8, 62, 62, 5, shade(0.42))
            box(-54, 16, 54, 54, 2, ground)
            box(-44, 29, 30, 41, 0, fill)
            fill(from(29, 29) {
                $0.to(38, 29)
                $0.curve(46, 29, 46, 41, 38, 41)
                $0.to(29, 41)
                $0.close()
            }, fill)
            line(28.5, 27, 28.5, 43, ground, 2)
            for eye in [33, 39] as [CGFloat] { disc(eye, 34, 2, onFill) }
        }
    }

    /// The bar, as full as it can be without its last piece: [full] goes from 0 to 1, more once it has it back; [wobble] shakes the place left at its end.
    func shortBar(_ end: CGFloat, _ full: CGFloat, _ hole: CGFloat, _ wobble: CGFloat) {
        box(-end, -8, end, 8, 8, pick(full > 1, fill, track))
        if full > 1 { return }
        let edge = -end + (2 * end - PercentPose.hole) * full
        if full > 0.01 {
            clip(-end, -9, edge, 9) { box(-end, -8, max(edge, -end + 16) + 10, 8, 8, fill) }
        }
        if hole > 0 {
            at(end - PercentPose.hole / 2, 0, turn: 14 * wobble, wide: 1 + 0.25 * abs(wobble), high: 1 + 0.5 * abs(wobble)) {
                let half = PercentPose.hole / 2
                let gap = from(-half + 3, -8) {
                    $0.to(half - 8, -8)
                    $0.curve(half + 2.5, -8, half + 2.5, 8, half - 8, 8)
                    $0.to(-half + 3, 8)
                    $0.close()
                }
                fill(gap, ground.faded(hole))
                trace(gap, ink.faded(0.75 * hole), 2.2)
            }
        }
    }

    /// Half as wide as the door is, and how high.
    static let doorHalf: CGFloat = 38, doorTall: CGFloat = 112

    /// What is around the door and behind it; [there] and [light] are the colours of the level it leads to.
    func doorway(_ floor: CGFloat, _ open: CGFloat, _ there: UIColor, _ light: UIColor) {
        let half = Crayon.doorHalf, top = floor - Crayon.doorTall
        if open > 0.02 {
            fill(through(half - 14 * open - 8, floor, half, floor, half + 30, floor + 20, half - 40, floor + 20), light.faded(0.35))
        }
        box(-half - 12, top - 12, half + 12, floor + 1, 7, ground)
        box(-half - 9, top - 9, half + 9, floor + 1, 6, shade(0.45))
        box(-half, top, half, floor, 2, there)
        if open > 0.02 { box(half - 8, top, half, floor, 0, light) }
    }

    /// The door itself, hinged on its left, with the tile of the first level on it, and two eyes at its keyhole.
    func door(_ floor: CGFloat, _ open: CGFloat, _ rattle: CGFloat, _ peek: CGFloat, _ there: UIColor, _ light: UIColor) {
        let half = Crayon.doorHalf, top = floor - Crayon.doorTall
        at(-half + 3 * rattle * sin(time * 46), 0, wide: 1 - 0.84 * open) {
            box(0, top, 2 * half, floor - 1, 3, ground)
            box(0, top, 2 * half - 1.5, floor - 1, 3, shade(0.25))
            box(half - 24, top + 9, half + 24, top + 57, 13, there)
            frame(half - 24, top + 9, half + 24, top + 57, 13, light, 2.6)
            write("1", half, top + 33, 32, light)
            // The handle jumps when somebody tries it
            at(2 * half - 12, top + 72, turn: 22 * rattle * sin(time * 31)) {
                disc(0, 0, 5, ink)
                line(0, 0, -11, 0, ink, 4.5)
            }
            let low = top + 84
            fill(through(half - 11, low + 2, half + 5, low + 2, half + 8, low + 23, half - 14, low + 23), ground)
            disc(half - 3, low, 13, ground)
            if peek > 0.03 {
                clip(half - 16, low - 12, half + 10, low + 11) {
                    for side in [-1, 1] as [CGFloat] {
                        let y = low + 24 * (1 - peek)
                        if mod(time, 1.7) < 0.1 {
                            line(half - 3 + side * 5.5 - 3, y, half - 3 + side * 5.5 + 3, y, ink, 2)
                        } else {
                            disc(half - 3 + side * 5.5, y, 4.8, ink)
                            disc(half - 3 + side * 5.5 + 1.8 * sin(time * 2.3), y, 2.2, ground)
                        }
                    }
                }
            }
        }
    }

    /// Somebody laughs behind the door.
    func giggle(_ floor: CGFloat, _ much: CGFloat) {
        if much < 0.03 { return }
        for side in [-1, 1] as [CGFloat] {
            each(3) { one in
                let near = Crayon.doorHalf + 18 + 5 * abs(sin(time * 17 + one)), y = floor - 52 + (one - 1) * 17
                line(side * near, y, side * (near + 13), y + (one - 1) * 7, ink.faded(much), 3.5)
            }
        }
    }

    /// Where things are in the first level, seen through its door.
    static let roomHalf: CGFloat = 262, roomTop: CGFloat = -150, roomBar: CGFloat = 12, roomEnd: CGFloat = 200, roomKey: CGFloat = 100

    /// The first level, in its own colours: its number, its bar, its button. [there] is the crayon that has them, [seen] how wide
    /// its door is open, from 0 to 1, and [press] how far its button is down.
    func levelOne(_ there: Crayon, _ floor: CGFloat, _ seen: CGFloat, _ press: CGFloat, _ inside: () -> Void) {
        let top = Crayon.roomTop, half = Crayon.roomHalf, middle = (top + floor) / 2, doorMiddle = floor - Crayon.doorTall / 2
        let wide = Crayon.doorHalf / half, high = Crayon.doorTall / (floor - top)
        at(0, doorMiddle + (middle - doorMiddle) * seen, wide: wide + (1 - wide) * seen, high: high + (1 - high) * seen) {
            at(0, -middle) {
                box(-half - 14, top - 14, half + 14, floor + 2, 12, ground)
                box(-half - 10, top - 10, half + 10, floor + 2, 10, shade(0.45))
                box(-half, top, half, floor, 3, there.ground)
                there.write("1", 0, -82, 84, there.ink)
                there.box(-Crayon.roomEnd, Crayon.roomBar - 8, Crayon.roomEnd, Crayon.roomBar + 8, 8, there.track)
                at(0, Crayon.roomKey, wide: 1 - 0.08 * press, high: 1 - 0.08 * press) {
                    there.box(-52, -32, 52, 32, 20, there.fill)
                    there.write("+", 0, 0, 22, there.onFill)
                }
                inside()
            }
        }
    }

    /// It hums, as nobody is there; or wonders whether somebody is.
    func humming(_ x: CGFloat, _ y: CGFloat, _ much: CGFloat, _ doubt: CGFloat) {
        each(2) { one in
            let way = mod(time * 0.8 + one * 0.5, 1), seen = much * min(1, 4 * way * (1 - way))
            let left = x + 24 + way * 26 + 5 * sin(way * 9), up = y - 40 - way * 30
            oval(left - 6, up - 4, left + 3, up + 3, ink.faded(seen))
            line(left + 2, up, left + 2, up - 17, ink.faded(seen), 2.4)
            line(left + 2, up - 17, left + 9, up - 12, ink.faded(seen), 2.4)
        }
        if doubt > 0.05 { write("?", x + 32, y - 58, 30 * doubt, ink) }
    }
}

/// The lost percent on the bar of the first level, as long as it is lost: touched, it gives up.
final class LostGuest {
    private var picture: Picture!
    private let x: CGFloat, y: CGFloat
    private var age: CGFloat = 0
    private(set) var caughtFor: CGFloat = -1
    var isCaught: Bool { caughtFor >= 0 }
    /// Seconds from the finger to the way back.
    static let surprise: CGFloat = 1.1
    /// Where it stops the bar, in percent, and seconds since it last did.
    let stop: Double
    private var bumpedFor: CGFloat = 1

    init(_ level: Level) {
        x = level.W / 2 + level.barWidth / 2 - 36
        y = level.barY - 8
        stop = Double((1 - 58 / level.barWidth) * 100)
        picture = Picture(level, CGRect(x: level.barWidth / 2 - 86, y: -120, width: 100, height: 150)) { [unowned self] in self.draw(Crayon(on: $0, time: self.age)) }
        picture.named("lost")
        picture.isAccessibilityElement = true
        picture.accessibilityTraits = .button
        picture.accessibilityLabel = "1 %"
    }

    private func draw(_ crayon: Crayon) {
        var pose = PercentPose()
        let since = max(0, caughtFor)
        pose.x = x - picture.superview!.bounds.width / 2
        let laugh = isCaught ? 0 : max(0, 1 - bumpedFor)
        pose.y = -8 - 9 * laugh * abs(sin(bumpedFor * 16))
        pose.isSeated = true
        pose.fright = isCaught ? LostGuest.fright(since) : 0
        pose.sad = LostGuest.regret(since)
        pose.gazeX = isCaught ? 0 : laugh > 0 ? -0.8 : sin(age * 1.1)
        pose.gazeY = isCaught ? 0 : 0.3 * sin(age * 0.7)
        crayon.percent(pose, crayon.fill, crayon.onFill)
    }

    /// It jumps, then gives up: how much of each, so many seconds after the finger.
    static func fright(_ since: CGFloat) -> CGFloat { max(0, min(1, since * 12) - max(0, since - 0.35) * 5) }
    static func regret(_ since: CGFloat) -> CGFloat { max(0, min(1, (since - 0.45) * 5)) }

    /// Well around it: it is much smaller than a finger.
    func isUnder(_ p: CGPoint) -> Bool { !isCaught && abs(p.x - x) < 48 && p.y > y - 84 && p.y < y + 46 }

    func startle() { caughtFor = 0 }
    func bump() { bumpedFor = 0 }

    func live(_ dt: Double) {
        age += CGFloat(dt)
        bumpedFor = min(1, bumpedFor + CGFloat(dt) * 1.1)
        if isCaught { caughtFor += CGFloat(dt) }
        picture.redraw()
    }
}
