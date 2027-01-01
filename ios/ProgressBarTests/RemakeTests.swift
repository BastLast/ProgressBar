import XCTest
@testable import ProgressBar

/// The levels of the game made again in the workshop: what it can do, and must go on doing.
final class RemakeTests: XCTestCase {
    static let all: [Remake] = {
        let urls = Bundle(for: RemakeTests.self).urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls.compactMap { url in
            do { return try JSONDecoder().decode(Remake.self, from: Data(contentsOf: url)) } catch { XCTFail("\(url.lastPathComponent): \(error)"); return nil }
        }
    }()

    func testEveryLevelWasTried() { XCTAssertEqual(Set(Self.all.map(\.id)), Set(Levels.order)) }

    func testEachIsWonItsOwnWay() {
        for remake in Self.all { for problem in remake.problems() { XCTFail(problem) } }
        let made = Self.all.filter { $0.verdict != .none }.count, same = Self.all.filter { $0.verdict == .same }.count
        print("remakes: \(same) the same, \(made - same) close, \(Self.all.count - made) out of reach")
        XCTAssertGreaterThanOrEqual(made, 98)
        // 90 is only close since its mouse brings the cheese home
        XCTAssertGreaterThanOrEqual(same, 78)
    }
}
