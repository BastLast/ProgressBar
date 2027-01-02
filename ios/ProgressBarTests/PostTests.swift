import XCTest
@testable import ProgressBar

/// Levels swapped for codes, with a server made up here; or a real one, whose address is in POST.
final class PostTests: XCTestCase {
    private var file: URL!

    override func setUp() { file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json") }
    override func tearDown() { try? FileManager.default.removeItem(at: file) }

    private func post(_ status: Int, _ body: String = "{}", seen: ((URLRequest) -> Void)? = nil) -> Post {
        Post(URL(string: "https://example.com")!) { request in
            seen?(request)
            return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
        }
    }

    func testCodesAreReadAsTheyAreTyped() {
        XCTAssertEqual(Post.read(" k7q-m2x "), "K7QM2X")
        XCTAssertEqual(Post.write("K7QM2X"), "K7Q-M2X")
        // Neither too short, nor with a letter that could be another, nor the secret of the settings
        for typed in ["K7QM2", "K7QM20", "K7QMIX", "", "fzbyeifea"] { XCTAssertNil(Post.read(typed), typed) }
    }

    func testWhatIsSentSaysNothingMore() async throws {
        var item = Shelf.Item([.first()]), sent: URLRequest?
        let number = item.recipes[0].add(.number)
        item.recipes[0].things[number - 1].words = "secret"
        let receipt = try await post(201, #"{"code":"K7QM2X","key":"k"}"#) { sent = $0 }.share(item)
        XCTAssertEqual(receipt.code, "K7QM2X")
        XCTAssertEqual(sent?.httpMethod, "POST")
        XCTAssertEqual(sent?.url?.absoluteString, "https://example.com/levels")
        let body = String(decoding: try XCTUnwrap(sent?.httpBody), as: UTF8.self)
        XCTAssertFalse(body.contains("secret"))
        XCTAssertFalse(body.contains(item.id.uuidString))
    }

    func testWhatComesIsNotTrusted() async throws {
        let sound = String(decoding: try JSONEncoder().encode(Recipe.first()), as: UTF8.self)
        let good = try await post(200, #"{"recipes":[\#(sound)],"chain":false}"#).fetch("K7QM2X")
        XCTAssertTrue(good.isReceived)
        XCTAssertFalse(good.isWon)
        XCTAssertEqual(good.code, "K7QM2X")
        // No level at all: whoever answered is not the server
        for body in [#"{"recipes":[],"chain":true}"#, #"{"recipes":[\#(sound),\#(sound)],"chain":false}"#, #"{"recipes":[{"clue":"hello"}],"chain":false}"#, "<html>"] {
            do { _ = try await post(200, body).fetch("K7QM2X"); XCTFail(body) } catch { XCTAssertEqual(error as? Post.Trouble, .offline, body) }
        }
        // One that the server took, and that this version cannot play: of another format, or with more than it knows in the same
        for recipe in [#"{"format":2}"#, #"{"format":2,"scenes":[{"things":{}}]}"#, #"{"format":1,"clue":"dragon"}"#, #"{"format":1,"decor":"moon"}"#, #"{"format":1,"weather":"rain"}"#,
                       #"{"format":1,"things":[{"id":1,"kind":"actor","words":"dragon"}]}"#, #"{"format":1,"things":[{"id":1,"kind":"cloud"}]}"#,
                       #"{"format":1,"rules":[{"when":{"kind":"tap"},"then":[{"kind":"fly"}]}]}"#] {
            for body in [#"{"recipes":[\#(recipe)],"chain":false}"#, #"{"recipes":[\#(sound),\#(recipe)],"chain":true}"#] {
                do { _ = try await post(200, body).fetch("K7QM2X"); XCTFail(body) } catch { XCTAssertEqual(error as? Post.Trouble, .newer, body) }
            }
        }
        for (status, trouble) in [(404, Post.Trouble.unknown), (410, .gone), (429, .tooMany), (400, .tooNew), (503, .offline)] {
            do { _ = try await post(status).fetch("K7QM2X"); XCTFail("\(status)") } catch { XCTAssertEqual(error as? Post.Trouble, trouble) }
        }
    }

    func testEveryTroubleIsTold() {
        for trouble in [Post.Trouble.unknown, .gone, .tooMany, .tooNew, .newer, .offline] { XCTAssertNotEqual(text("w_trouble_\(trouble.rawValue)"), "w_trouble_\(trouble.rawValue)") }
    }

    /// One edits one's level, not a copy: only its code is no longer the right one.
    func testChangingASharedLevelAsksForANewCode() {
        let shelf = Shelf(file)
        var item = Shelf.Item([.first()])
        item.isWon = true
        item.shared("AAAAAA", "one")
        shelf.save(item)
        let draft = Draft(item, on: shelf)
        draft.change { $0.rules[0].then[0].amount = 20 }
        var now = Shelf(file).mine[0]
        XCTAssertTrue(now.isChanged)
        XCTAssertNil(now.share)
        XCTAssertFalse(now.isWon)
        now.shared("BBBBBB", "two")
        XCTAssertEqual(now.share?.code, "BBBBBB")
        // Both can still be taken back
        XCTAssertEqual(now.shares.map(\.key), ["one", "two"])
        // The same content again has the same code, without its key
        now.shared("AAAAAA", nil)
        XCTAssertEqual(now.share?.key, "one")
    }

    func testARealServer() async throws {
        guard let address = ProcessInfo.processInfo.environment["POST"].flatMap(URL.init) else { throw XCTSkip("no server") }
        let post = Post(address)
        // As many as one sender may post in a day
        for remake in RemakeTests.all.prefix(55) {
            guard let recipe = remake.recipe else { continue }
            let receipt = try await post.share(Shelf.Item([recipe])), back = try await post.fetch(receipt.code)
            XCTAssertEqual(back.recipes.map(\.rules), [recipe.rules], "\(remake.id)")
            if let key = receipt.key { try await post.takeBack(Shelf.Share(code: receipt.code, key: key)) }
            do { _ = try await post.fetch(receipt.code); XCTFail("still there") } catch { XCTAssertEqual(error as? Post.Trouble, .gone) }
        }
    }
}
