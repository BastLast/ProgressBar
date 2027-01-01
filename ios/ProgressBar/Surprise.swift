import UIKit

/// What some words do where the secret code goes; they are worth nothing but a smile.
enum Surprise: CaseIterable {
    case bananas, crownicles

    /// Bananas in every language of the game.
    private var words: Set<String> {
        switch self {
        case .bananas: return ["banane", "bananen", "banana", "bananas", "bananes", "plátano", "platano", "pisang", "バナナ", "ばなな", "바나나",
                               "banaan", "banan", "банан", "бананы", "muz", "香蕉", "🍌"]
        case .crownicles: return ["crownicles", "draftbot"]
        }
    }

    static func of(_ text: String) -> Surprise? {
        let word = text.filter { !$0.isWhitespace }.lowercased()
        return allCases.first { $0.words.contains(word) }
    }
}

/// A shower of bananas over a screen, which stays usable under it and is left clean.
final class BananaRain: UIView {
    init(over screen: Screen) {
        super.init(frame: screen.whole)
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        accessibilityIdentifier = "bananas"
        layer.zPosition = 95
        var last = 0.0
        for _ in 0..<70 {
            let size = CGFloat.random(in: 28...62), wait = Double.random(in: 0...2.6), angle = CGFloat.random(in: 0...(2 * .pi))
            let banana = UILabel()
            banana.text = "🍌"
            banana.font = .systemFont(ofSize: size)
            banana.sizeToFit()
            banana.center = CGPoint(x: .random(in: 0...bounds.width), y: -size)
            banana.transform = CGAffineTransform(rotationAngle: angle)
            addSubview(banana)
            UIView.animate(withDuration: 1.6, delay: wait, options: .curveEaseIn) {
                banana.center.y = self.bounds.height + size
                banana.transform = CGAffineTransform(rotationAngle: angle + .random(in: -3...3))
            }
            last = max(last, wait + 1.6)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + last) { [weak self] in self?.removeFromSuperview() }
    }

    required init?(coder: NSCoder) { nil }
}

extension Screen {
    func play(_ surprise: Surprise) {
        Sounds.shared.play(.token)
        switch surprise {
        case .bananas: addSubview(BananaRain(over: self))
        case .crownicles:
            ask(text("code_crownicles"), [
                key(text("back"), "close") { [unowned self] in self.dismissQuestion() },
                key("crownicles.com", "site") { [unowned self] in
                    self.dismissQuestion()
                    if let site = URL(string: text("crownicles_url")) { UIApplication.shared.open(site) }
                }
            ])
        }
    }
}
