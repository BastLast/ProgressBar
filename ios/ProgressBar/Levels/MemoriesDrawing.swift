import UIKit

/// What GrandFinale remembers of the levels, small and around the middle of each. Drawn the same on Android, in MemoriesDrawing.kt.
extension Crayon {
    /// The button of the first levels.
    func plainKey(_ x: CGFloat, _ y: CGFloat, _ sign: String, _ colour: UIColor, _ size: CGFloat) {
        at(x, y, wide: size, high: size) {
            box(-52, -32, 52, 32, 20, colour)
            write(sign, 0, 0, 26, onFill)
        }
    }

    /// 4: the ball at one end of its lane, and a skittle at the other; [way] tells where the ball is, from its end.
    func smallLane(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat, _ way: CGFloat, _ hit: CGFloat) {
        at(x, y) {
            box(-170, 30, 170, 44, 7, shade(0.3))
            each(3) { mark in
                let arrow = (mark - 1) * 24
                trace(through(arrow + side * 5, 51, arrow - side * 4, 57, arrow + side * 5, 63, isClosed: false), shade(0.6), 3)
            }
            let stands = -side * 142
            if hit <= 0 {
                skittle(stands, 30, 1, sin(time * 2) * 2, side, way, 1)
            } else if hit < 0.6 {
                skittle(stands - side * hit * 170, 30 - hit * 300 + hit * hit * 560, 1, -side * hit * 620, 0, 1, 1 - hit * 1.6)
            }
            let ball = side * (142 - way * 252)
            bowl(ball, 9, 21, ball * 2.6)
        }
    }

    /// 17: the button in the snow, under which it melts as it is held.
    func coldButton(_ x: CGFloat, _ y: CGFloat, _ warm: CGFloat, _ held: CGFloat) {
        fill(from(-190, y + 52) {
            $0.bend(-90, y + 30, 0, y + 42)
            $0.bend(90, y + 30, 190, y + 52)
            $0.bend(0, y + 68, -190, y + 52)
            $0.close()
        }, shade(0.82))
        if warm > 0.03 { oval(x - 90 * warm, y + 40, x + 90 * warm, y + 40 + 16 * warm, shade(0.24)) }
        coldOrWarm(x, y, warm, held)
        buddy(x, y, 1, 0, either(held > 0.5, 0, 0.5), held, 0, 0, 0)
        each(12) { flake in
            let fall = mod(time * 0.3 + flake * 0.37, 1)
            disc(-180 + mod(flake * 97, 360) + 8 * sin(time + flake), y - 62 + fall * 110, 2.4, ink.faded(0.7 * (1 - warm)))
        }
    }

    /// 27: the accordion, pulled open.
    func smallAccordion(_ x: CGFloat, _ y: CGFloat, _ half: CGFloat) {
        at(x, y) {
            each(8) { fold in
                let left = -half + fold * half / 4
                fill(through(left, -34, left + half / 8, -42, left + half / 8, 42, left, 34), fill)
                fill(through(left + half / 8, -42, left + half / 4, -34, left + half / 4, 34, left + half / 8, 42), fill.faded(0.6))
            }
            for side in [-1, 1] as [CGFloat] {
                let middle = side * (half + 22)
                box(middle - 25, -49, middle + 25, 49, 12, ground)
                box(middle - 22, -46, middle + 22, 46, 10, ink)
                each(5) { row in
                    if side < 0 {
                        disc(middle - 8, -32 + row * 16, 3.6, ground)
                        disc(middle + 7, -32 + row * 16, 3.6, ground)
                    } else {
                        line(middle + 2, -32 + row * 16, middle + 18, -32 + row * 16, ground, 5)
                    }
                }
            }
        }
    }

    /// 14: the radio, whose knob turns and whose loudspeakers beat as it gets louder.
    func smallRadio(_ x: CGFloat, _ y: CGFloat, _ loud: CGFloat, _ press: CGFloat) {
        at(x, y) {
            trace(from(-44, -36) {
                $0.to(-44, -56)
                $0.to(44, -56)
                $0.to(44, -36)
            }, shade(0.3), 7)
            line(92, -38, 116, -66, shade(0.5), 3)
            disc(117, -67, 4, fill)
            box(-118, -40, 118, 52, 14, shade(0.26))
            for side in [-1, 1] as [CGFloat] {
                let beat = abs(sin(time * 8)) * loud * 4
                disc(side * 74, 8, 35, shade(0.45))
                disc(side * 74, 8, 31 + beat, fill)
                disc(side * 74, 8, 12 + beat, ground)
            }
            box(-26, -28, 26, -4, 4, ground)
            disc(-11, -16, 6, shade(0.7))
            disc(11, -16, 6, shade(0.7))
            at(0, 27, turn: -130 + 250 * loud + press * 12) {
                disc(0, 0, 17, shade(0.82))
                line(0, -5, 0, -12, ground, 4)
            }
            each(3) { note in
                let way = mod(time * 0.8 + note / 3, 1)
                let seen = loud * (1 - way)
                oval(-130 - way * 30 - 5, -24 - note * 14 - way * 26, -130 - way * 30 + 5, -16 - note * 14 - way * 26, ink.faded(seen))
                line(-126 - way * 30, -20 - note * 14 - way * 26, -126 - way * 30, -40 - note * 14 - way * 26, ink.faded(seen), 2.5)
            }
        }
    }

    /// 15: the rocket, which lies until the phone stands up.
    func smallRocket(_ x: CGFloat, _ y: CGFloat, _ stands: CGFloat) {
        line(x - 74, y + 46, x + 74, y + 46, shade(0.34), 6)
        at(x, y + 40 - 62 * stands, turn: -90 * (1 - stands)) {
            if stands > 0.5 {
                let flame = (stands - 0.5) * (46 + 12 * sin(time * 50))
                fill(from(-13, 52) {
                    $0.bend(-13, 52 + flame, 0, 56 + flame * 1.6)
                    $0.bend(13, 52 + flame, 13, 52)
                    $0.close()
                }, fill)
            }
            for side in [-1, 1] as [CGFloat] { fill(through(side * 15, 12, side * 34, 50, side * 15, 44), fill) }
            fill(from(-17, 48) {
                $0.curve(-28, 10, -20, -30, 0, -60)
                $0.curve(20, -30, 28, 10, 17, 48)
                $0.close()
            }, ink)
            fill(from(-15, -28) {
                $0.bend(-9, -46, 0, -60)
                $0.bend(9, -46, 15, -28)
                $0.close()
            }, fill)
            disc(0, -6, 11, shade(0.45))
            disc(0, -6, 7.5, ground)
        }
    }

    /// 40: the crack in the pipe and what comes out of it, over the duck.
    func smallLeak(_ x: CGFloat, _ low: CGFloat, _ held: CGFloat, _ patched: CGFloat) {
        fill(from(x - 120, low) {
            $0.bend(x - 60, low - 8 + 3 * sin(time * 3), x, low)
            $0.bend(x + 60, low + 8 + 3 * sin(time * 3), x + 120, low)
            $0.bend(x, low + 30, x - 120, low)
            $0.close()
        }, fill)
        if held < 0.5 {
            each(9) { drop in
                let way = mod(time * 1.7 + drop / 9, 1)
                disc(x + sin(drop * 2.1) * 3, 12 + way * way * (low - 14), 4.5, fill)
            }
        } else {
            each(6) { spray in
                let way = mod(time * 3 + spray / 6, 1)
                disc(x + (spray - 2.5) * 15 * way, 14 - 18 * way + 40 * way * way, 2.6, fill.faded(1 - way))
            }
        }
        // The duck looks up
        at(x + 58, low - 3 + 2 * sin(time * 2.6), turn: 4 * sin(time * 2.6 + 1)) {
            fill(from(-24, -14) {
                $0.curve(-16, -9, -8, -12, 0, -11)
                $0.to(17, -11)
                $0.curve(20, 2, 10, 9, -3, 9)
                $0.curve(-16, 9, -23, 0, -24, -14)
                $0.close()
            }, ink)
            disc(-10, -23, 10.5, ink)
            fill(through(-19, -25, -31, -23, -19, -19), fill)
            disc(-13, -25, 2.2, ground)
        }
        line(x - 8, -7, x + 3, 0, ground, 4)
        line(x + 3, 0, x - 4, 8, ground, 4)
        if patched > 0 { arc(x, 0, 30, -90, 360 * min(1, patched), ink, 5) }
    }

    // Those of the HARDCORE mode

    /// 5: three numbers side by side.
    func threeNumbers(_ y: CGFloat, _ first: String, _ second: String, _ third: String, _ beat: CGFloat) {
        let size = 62 * (1 + 0.1 * beat)
        write(first, -190, y, size, ink)
        write(second, 0, y, size, ink)
        write(third, 190, y, size, ink)
    }

    /// 48: the dial of the tower, until the fog hides it, and its bell.
    func smallTower(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ hidden: CGFloat, _ ring: CGFloat) {
        at(x, y) {
            fill(through(-46, -44, 0, -72, 46, -44), fill)
            box(-40, -44, 40, 62, 5, shade(0.3))
            disc(0, 0, 31, ink)
            each(8) { mark in
                let way = mark * CGFloat.pi / 4
                line(24 * sin(way), -24 * cos(way), 28 * sin(way), -28 * cos(way), ground, 3)
            }
            at(0, 0, turn: turn * 360) { line(0, 0, 0, -23, pick(ring > 0, fill, ground), 4) }
            disc(0, 0, 3.5, ground)
            at(-66, 10, turn: 18 * ring * sin(time * 40)) {
                line(0, -20, 24, -20, shade(0.3), 5)
                fill(from(-18, 20) {
                    $0.bend(-11, 14, -11, 0)
                    $0.curve(-10, -18, 10, -18, 11, 0)
                    $0.bend(11, 14, 18, 20)
                    $0.close()
                }, fill)
            }
            if hidden > 0.02 {
                each(9) { puff in disc(-44 + mod(puff, 3) * 44 + (1 - hidden) * 190 + 4 * sin(time + puff), -52 + (puff - mod(puff, 3)) / 3 * 46, 36, shade(0.26)) }
                write("?", (1 - hidden) * 190, 0, 44, shade(0.6))
            }
        }
    }

    /// 7: a lace with two knots; the end that was pulled is used up.
    func smallLace(_ x: CGFloat, _ y: CGFloat, _ knots: CGFloat, _ used: CGFloat, _ pullSide: CGFloat, _ pull: CGFloat) {
        at(x, y) {
            for side in [-1, 1] as [CGFloat] {
                let far = 128 + either(pullSide == side, pull, 0)
                trace(from(0, 0) { $0.curve(side * 20, 34, side * 76, 60, side * far, 44) }, pick(used == side, shade(0.45), fill), 12)
                disc(side * far, 44, 4, onFill)
                trace(from(0, 0) {
                    $0.curve(side * 46, -66, side * 132, -62, side * 116, -14)
                    $0.curve(side * 104, 22, side * 46, 14, 0, 0)
                }, ground, 19)
                trace(from(0, 0) {
                    $0.curve(side * 46, -66, side * 132, -62, side * 116, -14)
                    $0.curve(side * 104, 22, side * 46, 14, 0, 0)
                }, fill, 12)
            }
            each(2) { one in
                if one < knots {
                    box(-18, -18 - one * 24, 18, 16 - one * 24, 10, ground)
                    box(-15, -15 - one * 24, 15, 13 - one * 24, 8, fill)
                    line(-5, -7 - one * 24, -3, 5 - one * 24, onFill, 2.5)
                    line(4, -7 - one * 24, 6, 5 - one * 24, onFill, 2.5)
                }
            }
        }
    }

    /// 19: a button that begs to be pressed, more and more.
    func begging(_ x: CGFloat, _ y: CGFloat, _ more: CGFloat) {
        let hop = abs(sin(time * 7)) * more * 14
        buddy(x, y - hop, 1, sin(time * 3), -0.3, 0, 0, 0, 0)
        each(3) { ray in
            let way = (ray - 1) * 0.5
            line(x + 92 * sin(way), y - hop - 6 - 64 * cos(way), x + 104 * sin(way), y - hop - 6 - (72 + 10 * more) * cos(way), ink.faded(max(0, sin(time * 7)) * more), 4)
        }
    }
}
