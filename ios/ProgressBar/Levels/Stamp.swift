import UIKit

/// A part of a drawing made once into a picture, then shown as often as needed: a layer for each rather than one for each
/// of its shapes, which the phone would draw over and over.
final class Stamped: UIView {
    init(_ picture: UIImage) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        sized(picture.size.width, picture.size.height)
        show(picture)
    }

    required init?(coder: NSCoder) { nil }

    func show(_ picture: UIImage) { if let image = picture.cgImage, layer.contents as AnyObject? !== image { layer.contents = image } }

    /// What is drawn there, as far as this on every side of its middle.
    static func picture(_ reach: CGFloat, _ draw: (UIView) -> Void) -> UIImage {
        let drawing = UIView(), format = UIGraphicsImageRendererFormat()
        draw(drawing)
        // Sharp on the finest screen, where the canvas is enlarged too
        format.scale = 4.5
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: reach * 2, height: reach * 2), format: format).image { context in
            context.cgContext.translateBy(x: reach, y: reach)
            drawing.layer.render(in: context.cgContext)
        }
    }
}
