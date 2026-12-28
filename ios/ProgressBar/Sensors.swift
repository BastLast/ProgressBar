import AVFoundation
import CoreMotion
import UIKit

/// How the phone is held, along the axes of the screen as the player sees it: x to the right, y up, z towards them.
struct Motion {
    /// Where the sky is, in g: (0, 0, 1) when lying on its back, (0, 1, 0) when held upright.
    var up = SIMD3<Double>(0, 0.5, 0.87)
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
    private var volume: NSKeyValueObservation?
    private var screen: UIScreen? { Sensors.scene?.screen }
    fileprivate static var scene: UIWindowScene? { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first }

    func startMotion(compass: Bool) {
        guard hasMotion else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 100
        manager.startDeviceMotionUpdates(using: compass ? .xMagneticNorthZVertical : .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.onMotion?(self.read(motion, compass), motion.timestamp)
        }
    }

    private func read(_ motion: CMDeviceMotion, _ compass: Bool) -> Motion {
        let left = Sensors.scene?.interfaceOrientation == .landscapeLeft
        /// From the axes of the phone held upright to those of the screen lying on its side.
        func turned(_ x: Double, _ y: Double, _ z: Double) -> SIMD3<Double> { left ? [y, -x, z] : [-y, x, z] }
        let pull = motion.gravity, hand = motion.userAcceleration, axes = motion.attitude.rotationMatrix
        var now = Motion()
        now.up = -turned(pull.x, pull.y, pull.z)
        now.force = now.up - turned(hand.x, hand.y, hand.z)
        now.spin = motion.rotationRate.z
        if compass {
            // The first row says where the side of the phone points, which is the top of the screen: north, then west
            let side = left ? -1.0 : 1
            now.heading = (atan2(-axes.m12 * side, axes.m11 * side) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
        }
        return now
    }

    func stopMotion() { manager.stopDeviceMotionUpdates() }

    func watchProximity(_ on: Bool) { UIDevice.current.isProximityMonitoringEnabled = on }
    func watchBattery(_ on: Bool) { UIDevice.current.isBatteryMonitoringEnabled = on }

    func watchVolume(_ on: Bool) {
        let session = AVAudioSession.sharedInstance()
        volume = nil
        guard on else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            return
        }
        // Ambient: whoever plays music keeps it
        try? session.setCategory(.ambient)
        try? session.setActive(true)
        volume = session.observe(\.outputVolume, options: [.old, .new]) { [weak self] _, change in
            guard let old = change.oldValue, let new = change.newValue, old != new else { return }
            DispatchQueue.main.async { self?.onVolume?(new > old ? 1 : -1, new >= 0.999) }
        }
    }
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
            case "flat": held(0, 0, 1)
            case "upside": held(0, -0.95, 0.2)
            case "rock": held(sin(t * .pi) * 0.4, 0.4, 0.8)
            case "drop": if t.truncatingRemainder(dividingBy: 0.8) < 0.12 { now.force = [0, 0.1, 0.1] }
            case "ear": held(-0.9, 0.1, 0.4)
            case "knock":
                let beat = t.truncatingRemainder(dividingBy: 3.9)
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
