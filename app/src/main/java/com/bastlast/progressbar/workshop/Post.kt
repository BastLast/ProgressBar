package com.bastlast.progressbar.workshop

/**
 * Swaps a level, or a chain, for a short code. What is asked goes through [ask], which answers with a status and a
 * text, or nothing when the server cannot be reached; it is waited for, and so never on the thread of the screen.
 * The server is that of https://github.com/BastLast/progressbar-levels, the same for both games.
 */
class Post(private val ask: (Request) -> Answer?) {
    class Request(val method: String, val path: String, val body: String? = null, val key: String? = null)

    class Answer(val status: Int, val body: String)

    class Trouble(val kind: Kind) : Exception(kind.name) {
        enum class Kind : Named { UNKNOWN, GONE, TOO_MANY, TOO_NEW, NEWER, OFFLINE }
    }

    data class Receipt(val code: String, val key: String?)

    private fun send(request: Request): String {
        val answer = ask(request) ?: throw Trouble(Trouble.Kind.OFFLINE)
        throw when (answer.status) {
            in 200..299 -> return answer.body
            404 -> Trouble(Trouble.Kind.UNKNOWN)
            410 -> Trouble(Trouble.Kind.GONE)
            429 -> Trouble(Trouble.Kind.TOO_MANY)
            // The server does not know this level's words yet, or any more
            400 -> Trouble(Trouble.Kind.TOO_NEW)
            else -> Trouble(Trouble.Kind.OFFLINE)
        }
    }

    fun share(item: Shelf.Item): Receipt {
        val answer = send(Request("POST", "/levels", pack(item)))
        return try {
            receipt(Fields(Json.read(answer)))
        } catch (_: Json.Broken) {
            throw Trouble(Trouble.Kind.OFFLINE)
        }
    }

    fun fetch(code: String): Shelf.Item = open(code, send(Request("GET", "/levels/$code")))

    fun report(code: String) {
        send(Request("POST", "/levels/$code/report", ""))
    }

    /** Takes back every code of a level; one that is no longer there is as good as taken back. */
    fun takeBack(item: Shelf.Item) {
        for (share in item.shares) {
            try {
                send(Request("DELETE", "/levels/${share.code}", key = share.key ?: continue))
            } catch (trouble: Trouble) {
                if (trouble.kind != Trouble.Kind.UNKNOWN && trouble.kind != Trouble.Kind.GONE) throw trouble
            }
        }
    }

    companion object {
        const val ADDRESS = "https://levels.bastlast.com"
        private const val LETTERS = "23456789ABCDEFGHJKMNPQRSTVWXYZ"
        private const val LONG = 6

        /** The code in what was typed, or nothing if it cannot be one. */
        fun read(typed: String): String? = typed.uppercase().filterNot { it in " -–—" }.takeIf { it.length == LONG && it.all(LETTERS::contains) }

        fun write(code: String): String = code.take(LONG / 2) + "-" + code.drop(LONG / 2)

        /** What is sent of a level. The names of the numbers are for their maker. */
        fun pack(item: Shelf.Item): String = Json.write(
            mapOf(
                "recipes" to item.recipes.map { recipe -> recipe.copy(things = recipe.things.map { if (it.kind == Thing.Kind.NUMBER) it.copy(words = "") else it }).toJson() },
                "chain" to item.isChain
            )
        )

        internal fun receipt(from: Fields): Receipt = Receipt(from.stringOrNull("code")?.takeIf { read(it) == it } ?: throw Json.Broken("code"), from.stringOrNull("key"))

        /**
         * Never trusted: what comes is checked as anything typed by a stranger. The server only keeps what some version of
         * the game can play, which it checks as we do: what has the shape of a level, but not one of ours, is from a later one.
         */
        fun open(code: String, body: String): Shelf.Item {
            val (recipes, isChain) = try {
                Fields(Json.read(body)).run { (list("recipes") { one -> one.also { Fields(it).int("format") } }) to (get("chain") as? Boolean ?: throw Json.Broken("chain")) }
            } catch (_: Json.Broken) {
                throw Trouble(Trouble.Kind.OFFLINE)
            }
            if (if (isChain) recipes.isEmpty() else recipes.size != 1) throw Trouble(Trouble.Kind.OFFLINE)
            return try {
                Shelf.Item(recipes.map(Recipe::of), isChain, isReceived = true, code = code).takeIf { it.isSound }
            } catch (_: Json.Broken) {
                null
            } ?: throw Trouble(Trouble.Kind.NEWER)
        }
    }
}
