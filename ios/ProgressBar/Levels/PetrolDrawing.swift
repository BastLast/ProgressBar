import UIKit

/// The petrol station of HoldButton. Drawn the same on Android, in PetrolDrawing.kt.
extension Crayon {
    /// The pick-up at the pump: the button, at this place, is the nozzle in its tank. [tank] and [held] go from 0 to 1;
    /// [gone] is how far it has driven off.
    func refuel(_ x: CGFloat, _ y: CGFloat, _ pump: CGFloat, _ tank: CGFloat, _ held: CGFloat, _ gone: CGFloat) {
        let floor = y + 44, end = pump - 30, high = y - 26
        petrolPump(pump, floor, tank)
        let hose = from(x + 40, y + 8) { $0.curve(x + 110, floor + 12, end - 70, floor + 12, end, high) }
        trace(hose, ground, 13)
        trace(hose, shade(0.55), 8)
        // What goes through it, from the pump to the tank
        if held > 0 {
            each(4) { drop in
                let way = mod(time * 0.9 + drop / 4, 1), back = 1 - way
                disc(back * back * back * end + 3 * back * back * way * (end - 70) + 3 * back * way * way * (x + 110) + way * way * way * (x + 40),
                     back * back * back * high + 3 * back * back * way * (floor + 12) + 3 * back * way * way * (floor + 12) + way * way * way * (y + 8), 5.5, fill)
            }
        }
        box(x - 62, y - 9, x - 40, y + 9, 4, shade(0.6))
        pickUp(x - 142 - gone, floor, (x - gone) / 18, tank, held, gone)
    }

    private func petrolPump(_ x: CGFloat, _ floor: CGFloat, _ tank: CGFloat) {
        box(x - 32, floor - 124, x + 32, floor, 9, shade(0.4))
        box(x - 40, floor - 8, x + 40, floor, 4, shade(0.28))
        box(x - 21, floor - 110, x + 21, floor - 66, 5, ground)
        // A drop on its screen, which fills as the tank does
        let drop = from(x, floor - 106) {
            $0.curve(x + 4, floor - 97, x + 13, floor - 91, x + 13, floor - 83)
            $0.curve(x + 13, floor - 67, x - 13, floor - 67, x - 13, floor - 83)
            $0.curve(x - 13, floor - 91, x - 4, floor - 97, x, floor - 106)
            $0.close()
        }
        fill(drop, shade(0.25))
        clip(x - 14, floor - 71 - 36 * tank, x + 14, floor - 70) { fill(drop, fill) }
        box(x - 34, floor - 80, x - 26, floor - 58, 3, shade(0.65))
    }

    private func pickUp(_ x: CGFloat, _ floor: CGFloat, _ roll: CGFloat, _ tank: CGFloat, _ held: CGFloat, _ gone: CGFloat) {
        let isGlad = held > 0 || gone > 0
        at(x, floor + either(gone > 0, sin(time * 40) * 1.2, 0)) {
            // The bed, then the cab and its bonnet
            box(-14, -60, 92, -20, 6, shade(0.45))
            line(-8, -66, 88, -66, shade(0.45), 5)
            fill(from(-10, -20) {
                $0.to(-10, -92)
                $0.bend(-10, -102, -20, -102)
                $0.to(-54, -102)
                $0.bend(-62, -102, -66, -94)
                $0.to(-78, -64)
                $0.bend(-112, -62, -116, -46)
                $0.to(-116, -20)
                $0.close()
            }, fill)
            let window = from(-20, -64) {
                $0.to(-20, -92)
                $0.to(-53, -92)
                $0.to(-66, -64)
                $0.close()
            }
            fill(window, ground)
            // Who waits looks back at the nozzle, and is soon bored
            disc(-36, -72, 11, ink)
            line(-47, -79, -25, -79, shade(0.5), 6)
            let look = either(gone > 0, -3, 3)
            disc(-40 + look, -72, 1.8, ground)
            disc(-33 + look, -72, 1.8, ground)
            trace(from(-40 + look, either(isGlad, -67.5, -65)) { $0.bend(-36.5 + look, either(isGlad, -63.5, -68.5), -33 + look, either(isGlad, -67.5, -65)) }, ground, 1.8)
            box(-118, -28, 96, -18, 5, shade(0.6))
            disc(-110, -44, 5, ink)
            for wheel in [-76, 54] as [CGFloat] {
                at(wheel, -16, turn: roll * 57) {
                    disc(0, 0, 22, ground)
                    disc(0, 0, 18, shade(0.28))
                    disc(0, 0, 8, shade(0.75))
                    line(-14, 0, 14, 0, shade(0.5), 3)
                    line(0, -14, 0, 14, shade(0.5), 3)
                }
            }
        }
        // Off it goes
        if gone > 0 { each(3) { puff in disc(x + 112 + puff * 20, floor - 14 - puff * 7, 7 + puff * 3, shade(0.5).faded(0.5 - puff * 0.13)) } }
    }

    /// The bar is the edge of a roof, on two posts, with lamps under it.
    func forecourt(_ reach: CGFloat, _ left: CGFloat, _ right: CGFloat, _ floor: CGFloat, _ low: CGFloat) {
        for side in [-1, 1] as [CGFloat] { box(side * (reach - 14) - 5, 4, side * (reach - 14) + 5, floor, 0, shade(0.2)) }
        for lamp in [-0.5, 0, 0.5] as [CGFloat] {
            fill(through(lamp * reach - 16, 14, lamp * reach + 16, 14, lamp * reach + 92, floor, lamp * reach - 92, floor), ink.faded(0.045))
            box(lamp * reach - 18, 7, lamp * reach + 18, 14, 3, shade(0.6))
        }
        box(left, floor, right, low, 0, shade(0.14))
        each(9) { dash in line(left + dash * 110, floor + 20, left + dash * 110 + 46, floor + 20, shade(0.26), 4) }
    }
}
