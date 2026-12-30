import UIKit
import XCTest
@testable import ProgressBar

extension SolveTests {
    private func write(_ typed: String) {
        let field = find("field") as! UITextField
        for end in 1...typed.count where !isWon {
            field.text = String(typed.prefix(end))
            field.sendActions(for: .editingChanged)
        }
    }

    private func popAll() { for index in 0..<19 { press("bubble\(index)"); wait(0.05) } }

    func solveB(_ birth: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch birth {
        case 49: wait(0.5); write("12 petits chats !"); wait(0.6)
        case 55:
            wait(1.6)
            for _ in 0..<3 { let p = at(W / 2, H / 2); tap(p); wait(0.1); tap(p); wait(0.7) }
            wait(0.5)
        case 56:
            let level = l as! Popcorn, p = at(W / 2, H - 60)
            level.down(p); wait(3); level.up(p); wait(0.5)
            level.down(p)
            for _ in 0..<200 where !level.isQuiet { wait(0.1) }
            wait(0.5); XCTAssertFalse(isWon)
            level.up(p); wait(0.7)
        case 67: let corner = middle("corner"); drag([corner, at(corner.x - 300, corner.y - 20)]); wait(0.7)
        case 68: popAll(); XCTAssertEqual(l.filled, 95); wait(0.5); press("loop")
        case 70:
            wait(0.5); press("piece"); wait(0.5)
            let piece = middle("piece")
            drag([piece, at((l as! LongBrick).well + 6, piece.y + 14)]); wait(1.6)
        case 75: wait(5); press("stuck"); wait(0.6)
        case 76: let shackle = middle("shackle"); drag([shackle, at(shackle.x, shackle.y - 80)]); wait(0.7)
        case 79: wait(0.5); drag([at(W / 2, l.barY), at(W / 2 + 20, l.barY + 140)]); wait(1)
        default: return false
        }
        return true
    }

    var mistakesB: [Int: () -> Void] {
        [
            49: { self.write("123456"); self.wait(1); self.write("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"); self.wait(1) },
            55: { self.wait(2); for _ in 0..<6 { self.tap(self.at(300, 200)); self.wait(0.6) }; self.drag([self.at(300, 100), self.at(300, 300)]); self.wait(1) },
            56: {
                let p = self.at(300, 300)
                self.level.down(p); self.wait(12); self.level.up(p); self.wait(3)
                for _ in 0..<5 { self.tap(p); self.wait(0.3) }
            },
            67: { let corner = self.middle("corner"); for _ in 0..<5 { self.drag([corner, self.at(corner.x - 300, corner.y)], in: 2); self.wait(1) } },
            68: { self.popAll(); self.popAll(); self.wait(3) },
            70: {
                // Lying across the column, then standing beside it
                let level = self.level as! LongBrick, side = (level.well - level.W / 2) / 2.5, piece = self.middle("piece")
                self.drag([piece, self.at(level.well, piece.y + 40)]); self.wait(1.5)
                self.press("piece"); self.wait(0.5)
                let standing = self.middle("piece")
                self.drag([standing, self.at(level.well + side, standing.y + 40)]); self.wait(1.5)
            },
            75: { self.wait(5); self.press("again"); self.wait(5); for x in 3..<9 { self.tap(self.at(self.level.W / 2 - 200 + CGFloat(x) * 50, 100)); self.wait(0.2) } },
            76: {
                for turn in 0..<40 { self.press("digit\(turn % 4)"); self.wait(0.05) }
                let shackle = self.middle("shackle")
                self.drag([shackle, self.at(shackle.x, shackle.y + 50)]); self.wait(1)
                for _ in 0..<3 { self.press("shackle"); self.wait(0.2) }
            },
            79: { for _ in 0..<6 { self.drag([self.at(300, self.level.barY), self.at(300, self.level.barY + 70)]); self.wait(0.2) }; self.wait(2) }
        ]
    }
}
