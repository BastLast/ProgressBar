import UIKit

/// The picture of StepBack. Drawn the same on Android, in AbyssDrawing.kt.
extension Crayon {
    /// What StepBack draws back from: a level, on the phone of somebody, who sits on a planet, which is the bar of a level.
    /// [near] is how much larger than itself the planet is when the phone fills the screen, [zoom] how much it is now.
    func abyss(_ reach: CGFloat, _ near: CGFloat, _ zoom: CGFloat, _ share: CGFloat, _ label: String, _ labelY: CGFloat, _ size: CGFloat) {
        let high = 8 + 15 * min(1, (zoom - 1) / 2), far = min(1, max(0, (26 - zoom) / 18))
        // Somebody is that small on it
        let small = 0.05, atX = -reach * 0.26, atY = -high - 100 * small
        let fixed = near / (near - 1) * (1 - zoom)
        stars(reach, far)
        at(atX * fixed, atY * fixed, wide: zoom, high: zoom) {
            if zoom > 20 {
                // So near that only the ground around is drawn
                let side = reach * 1.6 / zoom, lit = -reach + 2 * reach * share, edge = min(atX + side, max(atX - side, lit))
                box(atX - side, -high, edge, -high + side, 0, fill)
                box(edge, -high, atX + side, -high + side, 0, shade(0.22))
            } else {
                barPlanet(reach, high, share)
                village(reach, -high, atX)
            }
            at(atX, atY, wide: small, high: small) { playsOutside(label, labelY / (near * small), size / (near * small), reach / (near * small), share) }
        }
        write(label, 0, labelY, size, ink.faded((3.4 - zoom) / 1.8))
    }

    private func stars(_ reach: CGFloat, _ seen: CGFloat) {
        if seen > 0 {
            each(46) { star in
                let x = (mod(star * 0.5698, 1) * 2.5 - 1.25) * reach, y = mod(star * 0.7549, 1) * 420 - 190
                disc(x, y, 1.2 + mod(star * 0.73, 1) * 1.6, ink.faded(seen * (0.45 + 0.3 * sin(time * 1.5 + star))))
            }
        }
    }

    private func barPlanet(_ reach: CGFloat, _ high: CGFloat, _ share: CGFloat) {
        let deep = (high - 8) / 15
        box(-reach, -high, reach, high, high, shade(0.22))
        clip(-reach, -high, -reach + 2 * reach * share, high) { box(-reach, -high, reach, high, high, fill) }
        // Its seas
        each(7) { sea in
            let x = (-0.84 + sea * 0.28) * reach, y = 5 + 5 * sin(sea * 2.1)
            oval(x - 30 - 8 * sin(sea * 3), y - 4, x + 30 + 9 * sin(sea * 5), y + 4, ground.faded(0.3 * deep))
        }
    }

    /// Houses, trees and hills, all along; but not where somebody sits.
    private func village(_ reach: CGFloat, _ y: CGFloat, _ away: CGFloat) {
        each(23) { one in
            let x = (-0.9 + one * 0.082) * reach, size = 5 + 3 * abs(sin(one * 2.7))
            if abs(x - away) > 11 {
                if mod(one, 5) == 2 {
                    fill(through(x - size * 1.9, y + 0.5, x, y - size * 2.1, x + size * 1.9, y + 0.5), shade(0.32))
                } else if mod(one, 3) == 0 {
                    box(x - size * 0.7, y - size, x + size * 0.7, y + 0.5, 0, shade(0.5))
                    fill(through(x - size, y - size, x, y - size * 1.8, x + size, y - size), shade(0.72))
                    box(x - size * 0.2, y - size * 0.55, x + size * 0.2, y + 0.5, 0, shade(0.2))
                } else {
                    line(x, y, x, y - size, shade(0.4), size * 0.2)
                    disc(x, y - size * 1.3, size * 0.55, shade(0.58))
                }
            }
        }
    }

    /// Seen from behind, a phone in both hands; its screen is 77 wide, and its middle 3 under the bar of its level.
    private func playsOutside(_ label: String, _ labelY: CGFloat, _ size: CGFloat, _ reach: CGFloat, _ share: CGFloat) {
        each(9) { tuft in
            let x = -232 + tuft * 58 + 9 * sin(tuft * 4)
            if abs(x) > 40 { each(3) { blade in line(x + blade * 4, 101, x + blade * 7 - 3, 89 - 3 * sin(blade * 1.6), shade(0.4), 3) } }
        }
        line(152, 102, 152, 24, shade(0.34), 13)
        disc(152, -8, 44, shade(0.42))
        disc(122, 14, 28, shade(0.42))
        disc(184, 10, 30, shade(0.42))
        box(-43.5, -18, 43.5, 24, 5.5, shade(0.5))
        box(-38.5, -15.5, 38.5, 21.5, 2.5, ground)
        write(label, 0, labelY, size, ink)
        let half = 0.9
        box(-reach, -half, reach, half, half, shade(0.16))
        if share > 0.01 { box(-reach, -half, -reach + 2 * reach * share, half, half, fill) }
        // Arms, then a back and a head with its cap
        for side in [-1, 1] as [CGFloat] {
            trace(from(side * 21, 66) { $0.bend(side * 52, 56, side * 43, 19) }, ground, 14)
            trace(from(side * 21, 66) { $0.bend(side * 52, 56, side * 43, 19) }, fill, 10)
            line(side * 42.5, 18, side * 38, 9, ink, 7)
        }
        fill(from(-30, 102) {
            $0.curve(-34, 74, -24, 60, 0, 60)
            $0.curve(24, 60, 34, 74, 30, 102)
            $0.close()
        }, fill)
        disc(0, 44, 17, ground)
        disc(0, 44, 14.5, ink)
        fill(from(-15, 43) {
            $0.curve(-15, 23, 15, 23, 15, 43)
            $0.close()
        }, shade(0.45))
    }
}
