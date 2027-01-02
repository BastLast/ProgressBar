import UIKit

/// Swaps a level, or a chain, for a short code. The game speaks to this server and to no other, and only when the
/// player shares, asks for, reports or takes back a level.
final class Post {
    /// None would take away all that is about codes.
    static var shared: Post? = address.map { Post($0) }
    private static let address: URL? = {
        #if DEBUG
        if let local = UserDefaults.standard.string(forKey: "post") { return URL(string: local) }
        #endif
        return URL(string: "https://levels.bastlast.com")
    }()

    enum Trouble: String, Error { case unknown, gone, tooMany, tooNew, newer, offline }
    struct Receipt: Decodable { let code: String, key: String? }

    private let address: URL
    private let ask: (URLRequest) async throws -> (Data, URLResponse)

    init(_ address: URL, ask: ((URLRequest) async throws -> (Data, URLResponse))? = nil) {
        self.address = address
        // Nothing kept on the phone but the levels themselves
        let settings = URLSessionConfiguration.ephemeral
        settings.urlCache = nil
        let session = URLSession(configuration: settings)
        self.ask = ask ?? { request in try await session.data(for: request) }
    }

    private static let letters = Set("23456789ABCDEFGHJKMNPQRSTVWXYZ")

    /// The code in what was typed, or nothing if it cannot be one.
    static func read(_ typed: String) -> String? {
        let code = typed.uppercased().filter { !" -–—".contains($0) }
        return code.count == 6 && code.allSatisfy(letters.contains) ? code : nil
    }

    static func write(_ code: String) -> String { "\(code.prefix(3))-\(code.dropFirst(3))" }

    private func send(_ method: String, _ path: String, body: Data? = nil, key: String? = nil) async throws -> Data {
        var request = URLRequest(url: address.appendingPathComponent("levels" + path), timeoutInterval: 15)
        request.httpMethod = method
        request.httpBody = body
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if let key { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        guard let (data, response) = try? await ask(request), let status = (response as? HTTPURLResponse)?.statusCode else { throw Trouble.offline }
        switch status {
        case 200..<300: return data
        case 404: throw Trouble.unknown
        case 410: throw Trouble.gone
        case 429: throw Trouble.tooMany
        // The server does not know this level's words yet, or any more
        case 400: throw Trouble.tooNew
        default: throw Trouble.offline
        }
    }

    private struct Parcel: Codable { let recipes: [Recipe], chain: Bool }
    /// What any version writes of a level.
    private struct Outline: Decodable {
        struct One: Decodable { let format: Int }
        let recipes: [One], chain: Bool
    }

    func share(_ item: Shelf.Item) async throws -> Receipt {
        // The names of the numbers are for their maker
        let recipes = item.recipes.map { recipe -> Recipe in
            var recipe = recipe
            for index in recipe.things.indices where recipe.things[index].kind == .number { recipe.things[index].words = "" }
            return recipe
        }
        let data = try await send("POST", "", body: JSONEncoder().encode(Parcel(recipes: recipes, chain: item.isChain)))
        guard let receipt = try? JSONDecoder().decode(Receipt.self, from: data), Post.read(receipt.code) != nil else { throw Trouble.offline }
        return receipt
    }

    /// Never trusted: what comes is checked as anything typed by a stranger. The server only keeps what some version of the
    /// game can play, which it checks as we do: what has the shape of a level, but not one of ours, is from a later one.
    func fetch(_ code: String) async throws -> Shelf.Item {
        let data = try await send("GET", "/\(code)")
        guard let outline = try? JSONDecoder().decode(Outline.self, from: data), outline.chain ? !outline.recipes.isEmpty : outline.recipes.count == 1 else { throw Trouble.offline }
        guard let parcel = try? JSONDecoder().decode(Parcel.self, from: data) else { throw Trouble.newer }
        var item = Shelf.Item(parcel.recipes, isChain: parcel.chain, isReceived: true)
        item.code = code
        guard item.isSound else { throw Trouble.newer }
        return item
    }

    func report(_ code: String) async throws { _ = try await send("POST", "/\(code)/report") }
    func takeBack(_ share: Shelf.Share) async throws { _ = try await send("DELETE", "/\(share.code)", key: share.key) }
}

/// What a screen does with codes.
extension Screen {
    private func tell(_ words: String) { ask(words, [key("OK", "ok") { [unowned self] in self.dismissQuestion() }]) }

    /// Waits for the server, over a screen that may be left meanwhile.
    private func wait<T>(_ work: @escaping () async throws -> T, then: @escaping (T) -> Void) {
        ask(text("w_wait_server"), [key(text("back"), "stop") { [unowned self] in self.dismissQuestion() }])
        let asked = question
        Task { @MainActor [weak self] in
            let result: Result<T, Error>
            do { result = .success(try await work()) } catch { result = .failure(error) }
            guard let self, self.superview != nil, self.question === asked else { return }
            self.dismissQuestion()
            switch result {
            case .success(let value): then(value)
            case .failure(let error): self.tell(text("w_trouble_\((error as? Post.Trouble ?? .offline).rawValue)"))
            }
        }
    }

    /// Shows the code of a level, which is asked for the first time.
    func share(_ item: Shelf.Item, on shelf: Shelf = .shared) {
        guard let post = Post.shared else { return }
        guard item.isWon, item.recipes.count > (item.isChain ? 1 : 0) else { tell(text("w_share_not_won")); return }
        if let share = item.share { show(share.code); return }
        wait({ try await post.share(item) }, then: { [unowned self] receipt in
            // It may have been changed since
            guard var now = shelf.items.first(where: { $0.id == item.id }), now.recipes == item.recipes else { return }
            now.shared(receipt.code, receipt.key)
            shelf.save(now)
            self.game.achievements.shared(now)
            self.game.achievements.send()
            Sounds.shared.play(.token)
            self.show(receipt.code)
        })
    }

    private func show(_ code: String) {
        let code = Post.write(code), copy = key(text("w_copy"), "copy") {}
        copy.onPress = { [unowned copy] in
            UIPasteboard.general.string = code
            copy.title = text("w_copied")
            copy.beat(1.1, 0.2)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        ask("\(text("w_code_is"))\n\(code)", [
            key(text("back"), "close") { [unowned self] in self.dismissQuestion() },
            copy,
            key(text("w_send"), "send") { [unowned self] in
                self.dismissQuestion()
                let sheet = UIActivityViewController(activityItems: [String(format: text("w_send_words"), code)], applicationActivities: nil)
                sheet.popoverPresentationController?.sourceView = self
                sheet.popoverPresentationController?.sourceRect = CGRect(x: self.W / 2, y: self.H / 2, width: 1, height: 1)
                self.game.present(sheet, animated: true)
            }
        ])
    }

    /// Brings in the level of a code, then `then` shows it.
    func receive(_ code: String, on shelf: Shelf = .shared, then: @escaping (Shelf.Item) -> Void) {
        if let known = shelf.items.first(where: { $0.code == code || $0.share?.code == code }) { then(known); return }
        guard let post = Post.shared else { return }
        wait({ try await post.fetch(code) }, then: { [unowned self] item in
            shelf.save(item)
            self.game.achievements.received(item)
            self.game.achievements.send()
            Sounds.shared.play(.token)
            then(item)
        })
    }

    func report(_ item: Shelf.Item) {
        guard let post = Post.shared, let code = item.code else { return }
        ask(text("w_report_sure"), [
            key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
            key(text("w_report"), "report") { [unowned self] in
                self.wait({ try await post.report(code) }, then: { [unowned self] in self.tell(text("w_reported")) })
            }
        ])
    }

    /// Takes back every code ever given to it: those who have it already keep it.
    func takeBack(_ item: Shelf.Item, on shelf: Shelf = .shared, then: @escaping () -> Void) {
        guard let post = Post.shared else { return }
        ask(text("w_take_back_sure"), [
            key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
            key(text("w_take_back"), "take_back") { [unowned self] in
                self.wait({
                    for share in item.shares where share.key != nil {
                        do { try await post.takeBack(share) } catch Post.Trouble.unknown {} catch Post.Trouble.gone {}
                    }
                }, then: {
                    if var now = shelf.items.first(where: { $0.id == item.id }) { now.shares = []; now.isChanged = false; shelf.save(now) }
                    then()
                })
            }
        ])
    }
}
