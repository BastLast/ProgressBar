import UIKit

extension UIBezierPath {
    /// A path told as in a picture of the web, "M 0 0 L 9 0 Q 9 9 0 9 Z": the same text draws the same on Android.
    static func told(_ text: String) -> UIBezierPath {
        let path = UIBezierPath(), words = text.split(separator: " ")
        var index = 0
        func next() -> CGPoint { index += 2; return CGPoint(x: Double(words[index - 2]) ?? 0, y: Double(words[index - 1]) ?? 0) }
        while index < words.count {
            index += 1
            switch words[index - 1] {
            case "M": path.move(to: next())
            case "L": path.addLine(to: next())
            case "Q": let by = next(); path.addQuadCurve(to: next(), controlPoint: by)
            case "C": let by = next(), then = next(); path.addCurve(to: next(), controlPoint1: by, controlPoint2: then)
            default: path.close()
            }
        }
        return path
    }
}
