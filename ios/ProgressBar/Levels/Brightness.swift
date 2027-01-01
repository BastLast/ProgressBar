import UIKit

/// Turn the brightness of the screen up; who already has it at its highest first turns it down. The bar is the horizon,
/// from behind which the sun rises as the screen gets brighter.
final class Brightness: Level {
    override var whenLeft: WhenLeft { .burns }
    private var wasDim = false
    /// Nothing harder: each phone has its own range, and light that changes by itself.
    override var fuse: Double { 90 }

    private var scene: Scenery!, sun: UIView!, moon: UIView!, lamp: Shape!, boat: UIView!, wake: UIView!
    private var stars: [(view: UIView, seed: CGFloat)] = [], halos: [Shape] = [], rays: [Shape] = [], snow: [Shape] = [], birds: [Shape] = []
    private var waves: [(view: Shape, x: CGFloat)] = [], strips: [UIView] = [], ripples: [Shape] = []
    /// From 0, the night, to 1, the day.
    private var day: CGFloat = 0, age: CGFloat = 0
    /// How much the sun has just been poked, the boat rocked, and the water touched.
    private var shy: CGFloat = 0, rock: CGFloat = 0, ripple: CGFloat = 1
    private var sunAt: CGPoint { CGPoint(x: -scene.reach * (0.66 - 0.14 * day), y: 46 - 156 * day + shy * 34) }

    override func build() {
        scene = Scenery(self)
        drawSky()
        // What is under the horizon is not seen
        scene.box(-scene.right - 4, -6, scene.right + 4, scene.low + 4, paint.ground)
        drawLand()
        drawWater()
        drawBoat()
        for _ in 0..<3 { birds.append(scene.piece(stroke: paint.ink, width: 3) { _ in }) }
        live(0)
    }

    // MARK: The drawing

    private func drawSky() {
        for _ in 0..<46 {
            let x = CGFloat.random(in: -scene.right...scene.right)
            if abs(x) > 84 { stars.append((scene.disc(x, scene.top + .random(in: 8...128), .random(in: 0.8...2.3), paint.ink), .random(in: 0...6))) }
        }
        // The moon goes down on the other side
        moon = scene.group()
        moon.disc(0, 0, 17, scene.shade(0.8))
        moon.disc(8, -5, 15, paint.ground)
        for _ in 0..<3 { halos.append(scene.disc(0, 0, 50, paint.fill.withAlphaComponent(0.1))) }
        sun = scene.group()
        sun.disc(0, 0, 31, paint.fill)
        for index in 0..<12 {
            let ray = sun.line(0, -40, 0, -60, paint.fill, 5.5)
            ray.transform = CGAffineTransform(rotationAngle: CGFloat(index) * .pi / 6)
            rays.append(ray)
        }
    }

    /// Lit by less and less lamps, and standing on the bar.
    private func drawLand() {
        let far = scene.reach, land = scene.group(0, -7)
        mountain(land, far * 0.5, 78, 0.17)
        mountain(land, far * 0.8, 61, 0.24)
        mountain(land, far * 0.3, 44, 0.24)
        // Where the sun comes from
        land.piece(fill: scene.shade(0.26)) { path in
            path.move(to: CGPoint(x: -far + 8, y: 0))
            path.addCurve(to: CGPoint(x: -far * 0.56, y: -24), controlPoint1: CGPoint(x: -far * 0.86, y: -46), controlPoint2: CGPoint(x: -far * 0.68, y: -40))
            path.addCurve(to: CGPoint(x: -far * 0.2, y: 0), controlPoint1: CGPoint(x: -far * 0.46, y: -12), controlPoint2: CGPoint(x: -far * 0.34, y: -24))
            path.close()
        }
        for tree in 0..<4 { pine(land, far * (0.56 + 0.085 * CGFloat(tree)), 20 + 7 * CGFloat(tree * 5 % 3)) }
        let house = land.group(-far * 0.77, -33)
        house.box(7, -26, 12, -12, scene.shade(0.6))
        house.box(-15, -14, 15, 10, scene.shade(0.6))
        house.facet(scene.shade(0.8), (-20, -13), (0, -29), (20, -13))
        lamp = house.box(-9, -8, -1, 1, paint.fill)
        house.box(4, -7, 11, 10, scene.shade(0.3))
    }

    private func mountain(_ land: UIView, _ x: CGFloat, _ high: CGFloat, _ shade: CGFloat) {
        let rock = land.group(x, 0)
        rock.facet(scene.shade(shade), (-high * 1.15, 0), (-high * 0.32, -high * 0.72), (-high * 0.16, -high * 0.64), (high * 0.1, -high), (high * 1.1, 0))
        guard high > 60 else { return }
        snow.append(rock.facet(paint.ink, (high * 0.1, -high), (-high * 0.065, -high * 0.77), (high * 0.04, -high * 0.8), (high * 0.13, -high * 0.7), (high * 0.2, -high * 0.79), (high * 0.33, -high * 0.77)))
    }

    private func pine(_ land: UIView, _ x: CGFloat, _ high: CGFloat) {
        let colour = scene.shade(0.42), tree = land.group(x, 0)
        for floor in 0..<3 {
            let wide = high * (0.36 - CGFloat(floor) * 0.08), base = -high * (0.18 + CGFloat(floor) * 0.25)
            tree.facet(colour, (-wide, base), (0, base - high * 0.44), (wide, base))
        }
        tree.line(0, -1, 0, -high * 0.2, colour, 3)
    }

    private func drawWater() {
        let low = scene.low
        for wave in 0..<26 {
            let y = 30 + CGFloat(wave * 53 % 190) / 190 * (low - 46), x = (CGFloat(wave * 137 % 860) / 430 - 1) * scene.right, long = 8 + y * 0.1
            waves.append((scene.line(-long, 0, long, 0, paint.ink, 3).at(x, y), x))
        }
        // The path of light of the sun
        for strip in 0..<8 {
            let view = UIView().sized(40, 7)
            view.isUserInteractionEnabled = false
            view.backgroundColor = paint.fill
            view.layer.cornerRadius = 3.5
            scene.addSubview(view)
            strips.append(view.at(0, 25 + CGFloat(strip) / 8 * (low - 34)))
        }
        for _ in 0..<2 { ripples.append(scene.piece(stroke: paint.ink, width: 3) { _ in }) }
    }

    private func drawBoat() {
        wake = scene.group()
        wake.line(-30, 25, 36, 25, scene.shade(0.3), 3)
        boat = scene.group()
        boat.line(0, 0, 0, -66, scene.shade(0.7), 3.5)
        boat.piece(fill: paint.ink) { path in
            path.move(to: CGPoint(x: 5, y: -62))
            path.addQuadCurve(to: CGPoint(x: 38, y: -9), controlPoint: CGPoint(x: 34, y: -34))
            path.addLine(to: CGPoint(x: 5, y: -9))
            path.close()
        }
        boat.piece(fill: scene.shade(0.65)) { path in
            path.move(to: CGPoint(x: -5, y: -52))
            path.addQuadCurve(to: CGPoint(x: -26, y: -9), controlPoint: CGPoint(x: -22, y: -30))
            path.addLine(to: CGPoint(x: -5, y: -9))
            path.close()
        }
        boat.piece(fill: paint.fill) { path in
            path.move(to: CGPoint(x: -34, y: 0))
            path.addLine(to: CGPoint(x: 42, y: 0))
            path.addQuadCurve(to: CGPoint(x: 20, y: 17), controlPoint: CGPoint(x: 34, y: 17))
            path.addLine(to: CGPoint(x: -20, y: 17))
            path.addQuadCurve(to: CGPoint(x: -34, y: 0), controlPoint: CGPoint(x: -30, y: 15))
            path.close()
        }
        wake.insertSubview(wake.line(-40, 19, 46, 19, paint.ground, 6), at: 0)
    }

    // MARK: Its life

    override func down(_ p: CGPoint) {
        let at = scene.toStage(p)
        if at.distance(to: sunAt) < 62 {
            shy = 1
        } else if at.y > 12 {
            ripple = 0
            ripples.forEach { $0.center = at }
            rock = max(rock, exp(-at.distance(to: boat.center) / 120))
        }
    }

    override func tick(_ dt: Double) {
        let brightness = game.sensors.brightness * 125
        wasDim = wasDim || brightness < 80
        filled = min(brightness, wasDim ? 100 : 99)
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        // When it is won, it jumps to its highest
        day = day.towards(CGFloat(filled) / 100, isWon ? 9 : 4, dt)
        shy *= exp(-3 * dt)
        rock *= exp(-1.2 * dt)
        ripple = min(1, ripple + dt * 0.9)
        showSky()
        showWater()
        // They only fly by day
        for (index, bird) in birds.enumerated() {
            let index = CGFloat(index), flap = sin(age * 9 + index * 2) * 5
            bird.alpha = ((day - 0.55) * 4).clamped(0, 1)
            bird.at(-scene.reach * (0.92 - 0.11 * index) + sin(age * 0.5 + index) * 12, -118 + (index == 1 ? 13 : 0) - 8 * index + sin(age * 1.3 + index) * 4)
            bird.draw { path in
                path.move(to: CGPoint(x: -11, y: -3 - flap))
                path.addQuadCurve(to: .zero, controlPoint: CGPoint(x: -5, y: -6))
                path.addQuadCurve(to: CGPoint(x: 11, y: -3 - flap), controlPoint: CGPoint(x: 5, y: -6))
            }
        }
    }

    private func showSky() {
        for star in stars { star.view.alpha = max(0, (1.15 - day * 1.3 - star.seed * 0.04) * (0.65 + 0.35 * sin(age * 2.2 + star.seed * 3))) }
        moon.at(scene.reach * 0.31, -132 + 170 * day * day)
        let at = sunAt, size = 1 - 0.18 * shy
        for (index, halo) in halos.enumerated() {
            let wide = (34 + CGFloat(index + 1) * (12 + 16 * day)) / 50
            halo.at(at.x, at.y).transform = CGAffineTransform(scaleX: wide, y: wide)
        }
        sun.at(at.x, at.y).transform = CGAffineTransform(rotationAngle: age * 14 * .pi / 180).scaledBy(x: size, y: size)
        for (index, ray) in rays.enumerated() { ray.shape.strokeEnd = (8 + 9 * day + 2.5 * sin(age * 3 + CGFloat(index) * 2)) / 20 }
        // Somebody puts the light out once it is day
        lamp.shape.fillColor = (day < 0.8 ? paint.fill : scene.shade(0.3)).cgColor
        for one in snow { one.shape.fillColor = scene.shade(0.42 + 0.4 * day).cgColor }
    }

    private func showWater() {
        for (index, wave) in waves.enumerated() {
            wave.view.center.x = wave.x + sin(age * 0.7 + CGFloat(index)) * 9
            wave.view.alpha = 0.2 + 0.14 * day
        }
        let sun = sunAt, seen = ((18 - sun.y) / 60).clamped(0, 1)
        for (index, strip) in strips.enumerated() {
            let index = CGFloat(index), deep = index / 8
            strip.bounds.size.width = 7 + 2 * (36 - 20 * deep + 9 * sin(age * 2.1 + index * 1.9)) * (0.5 + 0.5 * day)
            strip.center.x = sun.x + sin(age * 1.4 + index * 2.3) * 7 * (0.4 + deep)
            strip.alpha = seen * (1 - 0.65 * deep)
        }
        for (index, one) in ripples.enumerated() {
            let wide = ripple * 48 * CGFloat(index + 1)
            one.alpha = 0.6 * (1 - ripple)
            one.draw { $0.addEllipse(CGRect(x: -wide, y: -wide * 0.3, width: wide * 2, height: wide * 0.6)) }
        }
        boat.at(scene.reach * 0.5 + sin(age * 0.3) * 14, scene.low * 0.56 + sin(age * 1.5) * 2)
        boat.transform = CGAffineTransform(rotationAngle: (sin(age * 1.1) * 3 + sin(age * 6) * 13 * rock) * .pi / 180)
        wake.center = boat.center
    }
}
