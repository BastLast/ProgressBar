import AVFoundation
import CoreMotion
import UIKit

/// How the phone is held, along the axes of the screen as the player sees it: x to the right, y up, z towards them.
struct Motion {
    /// Where the sky is, in g: (0, 0, 1) when lying on its back, (0, 1, 0) when held upright.
    var up = SIMD3<Double>(0, 0.5, 0.87)
    /// The same along the axes the screen had when the level opened: a window may turn with the phone meanwhile.
    var held: SIMD3<Double> { fromStart ?? up }
    var fromStart: SIMD3<Double>?
    /// Whether the level opened in a phone or a tablet held upright.
    var isPortrait = false
    /// The same with what the hand adds: its length is 1 at rest and 0 in a fall.
    var force = SIMD3<Double>(0, 0.5, 0.87)
    /// Turning flat on a table, in radians per second, anticlockwise.
    var spin = 0.0
    /// Where the top of the screen points, in degrees clockwise from the north.
    var heading: Double?
}

/// Everything the game feels of the phone. Nothing here needs a permission.
class Sensors {
    var onMotion: ((Motion, TimeInterval) -> Void)?
    /// Called for each press on a volume button: 1 is up, -1 is down; and whether the volume is now at its highest.
    var onVolume: ((Int, Bool) -> Void)?

    var hasMotion: Bool { manager.isDeviceMotionAvailable }
    var hasCompass: Bool { CMMotionManager.availableAttitudeReferenceFrames().contains(.xMagneticNorthZVertical) }
    var isNear: Bool { UIDevice.current.proximityState }
    var isPlugged: Bool { [.charging, .full].contains(UIDevice.current.batteryState) }
    var brightness: Double { Double(screen?.brightness ?? 0) }

    private let manager = CMMotionManager()
    /// How the screen was turned when the level opened.
    private var start = UIInterfaceOrientation.landscapeRight
    private var volume: NSKeyValueObservation?
    private var screen: UIScreen? { Sensors.scene?.screen }
    fileprivate static var scene: UIWindowScene? { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first }

    func startMotion(compass: Bool) {
        guard hasMotion else { return }
        start = orientation
        manager.deviceMotionUpdateInterval = 1.0 / 100
        manager.startDeviceMotionUpdates(using: compass ? .xMagneticNorthZVertical : .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.onMotion?(self.read(motion, compass), motion.timestamp)
        }
    }

    /// The phone was folded or unfolded: its sides are told from the screen in use once that has settled.
    func startAgain() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in if let self { self.start = self.orientation } }
    }

    private var orientation: UIInterfaceOrientation {
        guard let scene = Sensors.scene else { return .landscapeRight }
        if #available(iOS 16, *) { return scene.effectiveGeometry.interfaceOrientation }
        return scene.interfaceOrientation
    }

    /// From the axes of the phone held upright to those of its screen, turned this way.
    static func turned(_ x: Double, _ y: Double, _ z: Double, _ orientation: UIInterfaceOrientation) -> SIMD3<Double> {
        switch orientation {
        case .landscapeLeft: return [y, -x, z]
        case .portrait: return [x, y, z]
        case .portraitUpsideDown: return [-x, -y, z]
        default: return [-y, x, z]
        }
    }

    private func read(_ motion: CMDeviceMotion, _ compass: Bool) -> Motion {
        let orientation = orientation, pull = motion.gravity, hand = motion.userAcceleration, axes = motion.attitude.rotationMatrix
        var now = Motion()
        now.up = -Sensors.turned(pull.x, pull.y, pull.z, orientation)
        now.fromStart = -Sensors.turned(pull.x, pull.y, pull.z, start)
        now.isPortrait = start.isPortrait
        now.force = now.up - Sensors.turned(hand.x, hand.y, hand.z, orientation)
        now.spin = motion.rotationRate.z
        if compass {
            // Each row says where an axis of the phone points: north, then west. The top of the screen is one of them
            let north = Sensors.turned(axes.m11, axes.m21, 0, orientation).y, west = Sensors.turned(axes.m12, axes.m22, 0, orientation).y
            now.heading = (atan2(-west, north) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
        }
        return now
    }

    func stopMotion() { manager.stopDeviceMotionUpdates() }

    func watchProximity(_ on: Bool) { UIDevice.current.isProximityMonitoringEnabled = on }
    func watchBattery(_ on: Bool) { UIDevice.current.isBatteryMonitoringEnabled = on }

    func watchVolume(_ on: Bool) {
        let session = AVAudioSession.sharedInstance()
        volume = nil
        guard on else { return }
        Sounds.openSession()
        volume = session.observe(\.outputVolume, options: [.old, .new]) { [weak self] _, change in
            guard let old = change.oldValue, let new = change.newValue, old != new else { return }
            DispatchQueue.main.async { self?.onVolume?(new > old ? 1 : -1, new >= 0.999) }
        }
    }
}

/// A knock comes out of the blue on a phone held still, is over at once, and pushes the phone away from the finger,
/// through its screen. A hand that moves does none of the three, and does not count.
struct KnockEar {
    private struct Blow {
        let start: Double
        var end: Double
        let wasCalm: Bool
        /// At its strongest, and how much of it went through the screen.
        var strength = 0.0, push = 0.0
    }

    private var blow: Blow?
    /// The last time the phone was not still.
    private var stirred = 0.0
    private var smooth = SIMD3<Double>(0, 0.5, 0.87)

    /// When the knock that has just ended began. Deaf, it still follows the hand.
    mutating func hear(_ motion: Motion, _ dt: Double, at time: Double, isDeaf: Bool) -> Double? {
        let jolt = motion.force - smooth, strength = length(jolt), isLoud = strength > 0.18
        // What is still follows the hand, but hardly the jolts
        smooth += jolt * min(1, dt * (isLoud ? 1.5 : 12))
        let calm = time - stirred
        if strength > 0.13 { stirred = time }
        guard !isDeaf else { blow = nil; return nil }
        if isLoud {
            if blow == nil { blow = Blow(start: time, end: time, wasCalm: calm > 0.06) }
            blow?.end = time
            if strength > blow!.strength { blow?.strength = strength; blow?.push = abs(jolt.z) }
        } else if let one = blow, time - stirred > 0.05 {
            blow = nil
            if one.wasCalm && one.end - one.start < 0.1 && one.push > one.strength * 0.5 { return one.start }
        } else if let one = blow, time - one.start > 0.3 {
            // Still trembling: it was the hand
            blow = nil
        }
        return nil
    }
}

/// How far the device stands up, from 0 to 1: on one of its ends for a game that lies on its side, as iPhones do.
/// An iPad may be held upright from the start: it stands once raised, or once turned if it already did.
struct Standing {
    private let isRaised: Bool

    init(_ first: Motion) { isRaised = first.isPortrait && first.held.y < 0.6 }

    func share(_ motion: Motion) -> Double { abs(way(motion)) }
    /// The same, with its sign for the end it stands on.
    func way(_ motion: Motion) -> Double { isRaised ? motion.held.y : motion.held.x }
}

#if DEBUG
/// The phone as a test imagines it: `play` tells how it is held at each instant.
final class FakeSensors: Sensors {
    var motion: (TimeInterval) -> Motion = { _ in Motion() }
    var near = false, plugged = false, light = 0.5
    /// Where a level would like to be tilted, for the tests to follow.
    static var wanted: SIMD2<Double>?
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0

    override var hasMotion: Bool { true }
    override var hasCompass: Bool { true }
    override var isNear: Bool { near }
    override var isPlugged: Bool { plugged }
    override var brightness: Double { light }

    override func startMotion(compass: Bool) {
        stopMotion()
        start = CACurrentMediaTime()
        link = CADisplayLink(target: self, selector: #selector(step))
        link?.add(to: .main, forMode: .common)
    }

    @objc private func step() {
        let time = CACurrentMediaTime()
        onMotion?(motion(time - start), time)
    }

    override func stopMotion() { link?.invalidate(); link = nil }
    override func watchProximity(_ on: Bool) {}
    override func watchBattery(_ on: Bool) {}
    override func watchVolume(_ on: Bool) {}

    /// A gesture made with the phone, by its name, from two seconds after the level opened.
    static func gesture(_ name: String) -> (TimeInterval) -> Motion {
        { time in
            var now = Motion()
            let t = time - 2
            guard t > 0 else { return now }
            func held(_ x: Double, _ y: Double, _ z: Double) { now.up = [x, y, z]; now.force = now.up }
            switch name {
            case "stand": held(-min(1, t), max(0, 0.5 - t), 0)
            case "shake": now.force = now.up * (Int(t * 8) % 2 == 0 ? 2.5 : 0.8)
            case "north": now.heading = max(0, 150 - t * 60)
            case "spin": now.spin = -2
            case "face": held(0, 0, -1)
            // Turned over slowly, then back
            case "flip": let slope = (t < 4.6 ? max(0, 2.2 - t) : min(2.2, (t - 4.6) * 3)); held(0, sin(slope), -cos(slope))
            case "flat": held(0, 0, 1)
            case "upside": held(0, -0.95, 0.2)
            case "rock": held(sin(t * .pi) * 0.4, 0.4, 0.8)
            case "drop": if t.truncatingRemainder(dividingBy: 0.8) < 0.12 { now.force = [0, 0.1, 0.1] }
            case "ear": held(-0.9, 0.1, 0.4)
            case "knock":
                let beat = t.truncatingRemainder(dividingBy: 6)
                for knock in [1.7, 2.1, 2.5] where beat > knock && beat < knock + 0.03 { now.force += [0, 0, 1.2] }
            case "steer":
                let to = wanted ?? .zero
                held(-to.x * 0.4, to.y * 0.4, 0.8)
            default: break
            }
            return now
        }
    }
}
#endif
