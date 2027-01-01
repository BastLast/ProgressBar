import UIKit

/// The snow of HoldButton, which melts around a button held warm. Drawn the same on Android, in WinterDrawing.kt.
extension Crayon {
    /// A fir under the snow, which falls off it as it gets warm.
    func fir(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ warm: CGFloat) {
        at(x, y, wide: size, high: size) {
            line(0, 0, 0, -14, shade(0.3), 9)
            each(3) { floor in
                let top = -44 - floor * 26
                let half = 36 - floor * 9
                fill(through(-half, top + 34, 0, top - 4, half, top + 34), shade(0.24 + floor * 0.03))
                let snow = max(0, 1 - warm * 1.5)
                if snow > 0.05 { fill(through(-half * 0.55 * snow, top - 4 + 21 * snow, 0, top - 5, half * 0.55 * snow, top - 4 + 21 * snow, 0, top - 4 + 14 * snow), shade(0.85)) }
            }
        }
    }

    /// The ground, white, and bare where it is warm; the ring of warmth first.
    func snowfield(_ x: CGFloat, _ left: CGFloat, _ right: CGFloat, _ y: CGFloat, _ low: CGFloat, _ warm: CGFloat) {
        if warm > 0.01 {
            each(3) { ring in disc(x, y - 44, (52 + ring * 24) * (0.7 + 0.5 * warm) + 3 * sin(time * 3 + ring), fill.faded(0.13 * warm)) }
        }
        fill(from(left, y + 10) {
            $0.bend(left * 0.7, y - 12, left * 0.4, y + 4)
            $0.bend(0, y + 16, right * 0.4, y + 2)
            $0.bend(right * 0.7, y - 10, right, y + 8)
            $0.to(right, low)
            $0.to(left, low)
            $0.close()
        }, shade(0.82))
        // It melts from the middle
        let melted = warm * (right - left) * 0.5 * (1 + 0.4 * warm)
        if melted > 4 {
            oval(x - melted, y - 3 - warm * 12, x + melted, y + 20 + warm * 140, shade(0.24))
        }
        each(10) { flower in
            let away = (flower - 4.5) * 54
            let grown = min(1, max(0, (warm * 330 - abs(away) + 20) / 70))
            if grown > 0.02 && abs(away) > 60 {
                let footY = y + 12 + 7 * sin(flower * 2.7)
                let sway = sin(time * 2 + flower) * 3
                line(x + away, footY, x + away + sway, footY - 24 * grown, shade(0.6), 3)
                each(5) { petal in
                    let way = petal * CGFloat.pi * 0.4
                    disc(x + away + sway + 6 * grown * sin(way), footY - 24 * grown - 6 * grown * sin(way + CGFloat.pi / 2), 4.5 * grown, fill)
                }
                disc(x + away + sway, footY - 24 * grown, 3.2 * grown, ground)
            }
        }
    }

    /// It snows, less and less.
    func snowfall(_ left: CGFloat, _ right: CGFloat, _ top: CGFloat, _ low: CGFloat, _ warm: CGFloat) {
        each(34) { flake in
            let way = mod(time * (0.1 + 0.04 * mod(flake, 3)) + flake * 0.37, 1)
            let x = left + (right - left) * mod(flake * 0.618, 1) + sin(time * 1.3 + flake * 2) * 12
            disc(x, top + (low - top) * way, 2 + mod(flake, 3) * 0.8, ink.faded(0.7 * max(0, 1 - warm * 1.3)))
        }
    }

    /// What hangs from the bar, and drips away.
    func icicles(_ reach: CGFloat, _ warm: CGFloat) {
        each(15) { one in
            let x = -reach + 24 + one * (reach * 2 - 48) / 14
            let long = (12 + 15 * abs(sin(one * 2.3))) * max(0, 1 - warm * 1.15)
            if long > 2 { fill(through(x - 6, 6, x + 6, 6, x, 8 + long), shade(0.75)) }
            if warm > 0.05 && warm < 0.95 {
                let way = mod(time * 0.9 + one * 0.29, 1)
                disc(x, 10 + long + way * way * 90, 2.6, shade(0.75).faded(1 - way))
            }
        }
        // And the snow on it
        let deep = max(0, 1 - warm * 1.15)
        if deep > 0.05 {
            each(9) { heap in
                let x = -reach + 30 + heap * (reach * 2 - 60) / 8
                oval(x - 34 * deep, -8 - 9 * deep, x + 34 * deep, -5, shade(0.85))
            }
        }
    }

    /// The cap of snow of the button, its shivers, or its hearts.
    func coldOrWarm(_ x: CGFloat, _ y: CGFloat, _ warm: CGFloat, _ held: CGFloat) {
        if held < 0.5 {
            for side in [-1, 1] as [CGFloat] {
                each(2) { wave in arc(x + side * (64 + wave * 10), y, 12, either(side > 0, -40, 140), 80, ink.faded(0.3 + 0.3 * abs(sin(time * 9 + wave))), 3) }
            }
        } else {
            each(3) { one in
                let way = mod(time * 0.8 + one / 3, 1)
                let size = (0.5 + 0.5 * way) * (0.6 + 0.6 * warm)
                at(x + (one - 1) * 30 + 8 * sin(way * 6 + one), y - 56 - way * 44, wide: size, high: size) { heart(fill.faded(1 - way)) }
            }
        }
    }

    func heart(_ colour: UIColor) {
        fill(from(0, 11) {
            $0.curve(-18, -2, -11, -14, 0, -5)
            $0.curve(11, -14, 18, -2, 0, 11)
            $0.close()
        }, colour)
    }
}
