import XCTest
@testable import ProgressBar

/// The characters and the places that players put in their levels.
final class ActorTests: XCTestCase {
    private let names = ["cat", "mouse", "snail", "penguin", "crab", "mole", "fox", "mule", "bear", "puppet"], moods = ["calm", "happy", "surprised", "asleep"]
    private let decors = ["meadow", "sea", "street", "circus", "ice", "bedroom"]

    /// What is drawn, over the ground of the look.
    private func image(_ look: Look, _ size: CGSize, _ time: CGFloat = 1.3, _ draw: @escaping (Crayon) -> Void) -> UIImage {
        let picture = Picture(look.paint(2), CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)) { draw(Crayon(on: $0, time: time)) }
        picture.backgroundColor = picture.paint.ground
        let format = UIGraphicsImageRendererFormat()
        (format.scale, format.preferredRange) = (1, .standard)
        return UIGraphicsImageRenderer(bounds: picture.bounds, format: format).image { picture.layer.render(in: $0.cgContext) }
    }

    /// How light each of its points is, from 0 to 255.
    private func greys(_ image: UIImage) -> [UInt8] {
        let wide = Int(image.size.width), high = Int(image.size.height)
        var greys = [UInt8](repeating: 0, count: wide * high)
        greys.withUnsafeMutableBytes {
            CGContext(data: $0.baseAddress, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: wide, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)?
                .draw(image.cgImage!, in: CGRect(x: 0, y: 0, width: wide, height: high))
        }
        return greys
    }

    /// Each of them is itself in each mood, and never leaves its square.
    func testEachActorIsDrawnInEachMood() {
        for look in Look.allCases {
            var seen: Set<[UInt8]> = []
            for name in names {
                for mood in moods {
                    let drawn = greys(image(look, CGSize(width: 100, height: 100)) { $0.actor(name, mood, 2, 0, .zero) })
                    XCTAssertGreaterThan(drawn.filter { $0.distance(to: drawn[0]).magnitude > 40 }.count, 900, "\(name) \(mood) \(look)")
                    seen.insert(drawn)
                }
            }
            XCTAssertEqual(seen.count, names.count * moods.count, "\(look)")
        }
        for name in names {
            for mood in moods {
                for instant in 0..<24 {
                    let time = CGFloat(instant) * 0.37, since = CGFloat(instant) * 0.06, gaze = CGPoint(x: sin(time * 3), y: cos(time * 2))
                    let drawn = greys(image(.colour, CGSize(width: 104, height: 104), time) { $0.actor(name, mood, since, CGFloat(instant) * 5, gaze) })
                    let isIn = (0..<104).allSatisfy { place in
                        let edge: [Int] = [place, 103 * 104 + place, place * 104, place * 104 + 103]
                        return edge.allSatisfy { drawn[$0] < 24 }
                    }
                    XCTAssertTrue(isIn, "\(name) \(mood) at \(time)")
                }
            }
        }
    }

    func testWhoIsUnknownIsTheCalmCat() {
        func drawn(_ name: String, _ mood: String) -> [UInt8] { greys(image(.colour, CGSize(width: 100, height: 100)) { $0.actor(name, mood, 2, 0, .zero) }) }
        XCTAssertEqual(drawn("dragon", "calm"), drawn("cat", "calm"))
        XCTAssertEqual(drawn("cat", "angry"), drawn("cat", "calm"))
    }

    /// There, and never as light as what is laid on it.
    func testEachDecorIsDrawnAndQuiet() {
        for look in Look.allCases {
            for size in [CGSize(width: 760, height: 400), CGSize(width: 920, height: 570)] {
                let empty = greys(image(look, size) { $0.decor("nowhere", size.width, size.height) })
                for name in decors {
                    let drawn = greys(image(look, size) { $0.decor(name, size.width, size.height) })
                    let far = zip(drawn, empty).map { Int($0) - Int($1) }.map(\.magnitude)
                    XCTAssertGreaterThan(far.filter { $0 > 3 }.count, far.count / 10, "\(name) \(look)")
                    XCTAssertLessThan(far.filter { $0 > 64 }.count, far.count / 20, "\(name) \(look)")
                    XCTAssertLessThan(far.max()!, 150, "\(name) \(look)")
                }
            }
        }
    }
}
