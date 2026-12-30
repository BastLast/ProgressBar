import CoreHaptics
import UIKit

/// Copy the piece of bar and paste it in the frame, with the menu of the phone, until it is long enough.
final class CopyPaste: Level {
    private static let piece = "█████"
    private let frameToFill = UITextField()

    override func build() {
        let piece = UITextView()
        piece.isEditable = false
        piece.isScrollEnabled = false
        piece.backgroundColor = .clear
        piece.text = CopyPaste.piece
        piece.font = Fonts.heavy(26)
        piece.textColor = paint.fill
        piece.tintColor = paint.ink
        piece.textContainer.maximumNumberOfLines = 1
        piece.named("piece")
        let size = piece.sizeThatFits(CGSize(width: 400, height: 64))
        piece.sized(size.width + 4, size.height)
        frameToFill.sized(340, 64)
        frameToFill.layer.borderColor = paint.line.cgColor
        frameToFill.layer.borderWidth = 2
        frameToFill.layer.cornerRadius = 12
        frameToFill.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 10))
        frameToFill.leftViewMode = .always
        frameToFill.font = Fonts.heavy(26)
        frameToFill.textColor = paint.fill
        frameToFill.tintColor = paint.ink
        // The keyboard would cover the level, and has nothing to do here
        frameToFill.inputView = UIView()
        frameToFill.inputAssistantItem.leadingBarButtonGroups = []
        frameToFill.inputAssistantItem.trailingBarButtonGroups = []
        frameToFill.accessibilityLabel = text("frame")
        frameToFill.named("frame")
        frameToFill.addTarget(self, action: #selector(changed), for: .editingChanged)
        row([piece, frameToFill], gap: 28, y: below)
    }

    @objc private func changed() {
        filled = Double((frameToFill.text ?? "").filter { $0 == CopyPaste.piece.first }.count) * 100 / 20
        if isWon { endEditing(true) }
    }
}
