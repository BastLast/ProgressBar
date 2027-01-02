package com.bastlast.progressbar.workshop

import java.io.File
import java.io.IOException
import java.util.UUID

/** The levels and the chains made on this phone and those received, in one file. */
class Shelf(private val file: File) {
    /** A code given to a level, and what proves that it is ours. */
    data class Share(val code: String, val key: String?)

    /** A level, or several to be played in a row. */
    data class Item(
        val recipes: List<Recipe>,
        val isChain: Boolean = false,
        /** Received from somebody else, and so not to be changed. */
        val isReceived: Boolean = false,
        /** Won as it is now: only then can one's own be shared. */
        val isWon: Boolean = false,
        /** How many of its levels are behind. */
        val reached: Int = 0,
        /** The code it was received by. */
        val code: String? = null,
        /** Every code it was ever shared by, the last one being that of how it is now unless [isChanged]. */
        val shares: List<Share> = emptyList(),
        val isChanged: Boolean = false,
        val id: String = UUID.randomUUID().toString().uppercase()
    ) {
        /** Came with the game: it can be opened to see how it is made, which that of a friend cannot. */
        val isExample: Boolean get() = isReceived && code == null && !isChain

        /** What it can be asked for by, as it is now. */
        val share: Share? get() = if (isChanged) null else shares.lastOrNull()

        fun shared(code: String, key: String?): Item = copy(
            shares = shares.filter { it.code != code } + Share(code, key ?: shares.firstOrNull { it.code == code }?.key), isChanged = false
        )

        val isSound: Boolean get() = recipes.size <= LONGEST && (isChain || recipes.size == 1) && reached >= 0 && recipes.all { it.isSound }

        /** The one to play now. */
        val next: Recipe? get() = recipes.getOrNull(reached) ?: recipes.firstOrNull()

        /** One more of its levels is won. */
        fun won(): Item = if (reached + 1 >= recipes.size) copy(reached = 0, isWon = true) else copy(reached = reached + 1)
        val isAtItsEnd: Boolean get() = reached + 1 >= recipes.size

        fun toJson(): Map<String, Any?> = listOf(
            "id" to id, "recipes" to recipes.map(Recipe::toJson), "isChain" to isChain, "isReceived" to isReceived, "isWon" to isWon, "reached" to reached, "code" to code,
            "shares" to shares.map { share -> listOf("code" to share.code, "key" to share.key).filter { it.second != null }.toMap() }, "isChanged" to isChanged
        ).filter { it.second != null }.toMap()

        companion object {
            const val LONGEST = 20

            fun of(json: Any?): Item = Fields(json).run {
                Item(
                    listOrNull("recipes", Recipe::of) ?: throw Json.Broken("recipes"), flag("isChain"), flag("isReceived"), flag("isWon"), int("reached", 0), stringOrNull("code"),
                    list("shares") { share -> Fields(share).run { Share(stringOrNull("code") ?: throw Json.Broken("code"), stringOrNull("key")) } }, flag("isChanged"),
                    string("id").also { if (!ID.matches(it)) throw Json.Broken("id") }
                )
            }

            private val ID = Regex("[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}")
        }
    }

    var items: List<Item> = emptyList()
        private set

    /** What this version cannot read, kept as it is for the one that can. */
    private val unread = mutableListOf<Any?>()

    init {
        if (file.exists()) read() else items = Samples.ALL.map { Item(listOf(it), isReceived = true) }
    }

    private fun read() {
        val all = try {
            Json.read(file.readText()) as? List<*>
        } catch (_: Json.Broken) {
            null
        } catch (_: IOException) {
            null
        }
        if (all == null) {
            // Put aside rather than written over
            file.renameTo(File(file.path + "." + System.currentTimeMillis() / 1000))
            return
        }
        for (one in all) {
            val item = try {
                Item.of(one)
            } catch (_: Json.Broken) {
                null
            }
            if (item == null || !item.isSound || items.any { it.id == item.id }) {
                unread += one
                continue
            }
            // An example is that of this version, wherever it was written down
            val now = if (item.isExample) Samples.ALL.firstOrNull { it.colour == item.recipes[0].colour } else null
            items = items + if (now != null && now != item.recipes[0]) item.copy(recipes = listOf(now), isWon = false) else item
        }
    }

    val mine: List<Item> get() = items.filter { !it.isReceived && !it.isChain }
    val chains: List<Item> get() = items.filter { !it.isReceived && it.isChain }
    val received: List<Item> get() = items.filter { it.isReceived }

    fun find(id: String?): Item? = items.firstOrNull { it.id == id }

    fun save(item: Item) {
        if (!item.isSound || find(item.id) == item) return
        items = if (find(item.id) == null) items + item else items.map { if (it.id == item.id) item else it }
        write()
    }

    fun remove(id: String) {
        items = items.filter { it.id != id }
        write()
    }

    /** Written aside then renamed, so that a phone dying halfway never leaves half a file. */
    private fun write() {
        val aside = File(file.path + ".new")
        aside.writeText(Json.write(items.map(Item::toJson) + unread))
        aside.renameTo(file)
    }
}

/** The level being made, saved at each change, and the way back. */
class Draft(item: Shelf.Item, private val shelf: Shelf) {
    var item = item
        private set
    private val past = ArrayDeque<Recipe>()
    var selected: Int? = null

    /** Where the list of rules was left. */
    var place = 0
    val recipe: Recipe get() = item.recipes[0]
    val canUndo: Boolean get() = past.isNotEmpty()

    /** A level changed has to be won again. */
    fun change(how: (Recipe) -> Recipe) {
        val before = recipe
        val new = how(before)
        item = shelf.find(item.id) ?: item
        if (new == before || !new.isSound) return
        past += before
        if (past.size > MOST_BACK) past.removeFirst()
        set(new)
    }

    fun undo() {
        past.removeLastOrNull()?.let(::set)
    }

    private fun set(new: Recipe) {
        item = item.copy(
            recipes = listOf(new),
            // Its colour and its clue change nothing to how it is won
            isWon = item.isWon && new.things == recipe.things && new.rules == recipe.rules,
            // The code already given stays that of the level as it was
            isChanged = item.isChanged || item.shares.isNotEmpty()
        )
        if (new.thing(selected) == null) selected = null
        shelf.save(item)
    }

    fun won() {
        // It may have been shared meanwhile
        item = (shelf.find(item.id) ?: item).copy(isWon = true)
        shelf.save(item)
    }

    fun delete() = shelf.remove(item.id)

    fun change(id: Int, how: (Thing) -> Thing) = change { it.change(id, how) }

    /** One more thing, which becomes the one selected. */
    fun add(kind: Thing.Kind, how: (Thing) -> Thing = { it }) = change { recipe ->
        recipe.plus(kind).let { more ->
            val id = more.things.last().id
            selected = id
            more.change(id, how)
        }
    }

    /** One more character, which becomes the one selected. */
    fun addActor(name: String) = add(Thing.Kind.ACTOR) { it.copy(words = name) }

    /** The same again, a little further. */
    fun double(thing: Thing) = add(thing.kind) { new -> thing.copy(id = new.id, x = minOf(1000, thing.x + 30), y = minOf(1000, thing.y + 50)) }

    /** What is asked for most often, whole: it goes about, and sends home what the player brings. */
    fun addEnemy() = change { recipe ->
        val more = recipe.plus(Thing.Kind.SIGN)
        val id = more.things.last().id
        selected = id
        val enemy = more.change(id) { it.copy(words = "ladybug", tint = Thing.Tint.INK, roam = Thing.Roam.ACROSS) }
        val prey = recipe.things.firstOrNull { it.loose != Thing.Loose.NO }
        if (prey == null || recipe.rules.size >= Recipe.MOST_RULES) enemy
        else enemy.copy(rules = enemy.rules + Rule(When(When.Kind.TOUCHING, id, prey.id), then = listOf(Step(Step.Kind.HOME, prey.id), Step(Step.Kind.FAIL))))
    }

    /** What a new rule does before its maker says: something that shows. */
    fun usualStep(kind: When.Kind): Step =
        if (!recipe.isWinnable && (kind == When.Kind.AT_LEAST || kind == When.Kind.TOUCHING)) Step(Step.Kind.WIN)
        // Asked aloud rather than guessed: what is filled in by itself is believed to be meant
        else Step(Step.Kind.NOTHING)

    /** "Button 2": things are told apart by their rank among those of their kind. */
    fun name(id: Int?, text: (String) -> String): String {
        val thing = recipe.thing(id) ?: return "?"
        fun ranked(name: String, alike: List<Thing>) = if (alike.size > 1) "$name ${alike.indexOf(thing) + 1}" else name
        // A number may have a name, which only its maker reads
        if (thing.kind == Thing.Kind.NUMBER && thing.words.isNotEmpty()) return Words.read(thing.words, text)
        val kind = text("w_${thing.kind.key}")
        val alike = recipe.things.filter { it.kind == thing.kind }
        val same = alike.filter { it.words == thing.words }
        if (thing.kind == Thing.Kind.SIGN || thing.kind == Thing.Kind.ACTOR) return ranked(text("w_${thing.kind.key}_${thing.words}"), same)
        // Told by what is written on them, as the player sees them
        if ((thing.kind == Thing.Kind.BUTTON || thing.kind == Thing.Kind.WORDS) && thing.words.isNotEmpty() && same.size == 1) {
            return kind + " " + text("w_quote").format(Words.read(thing.words, text))
        }
        return ranked(kind, alike)
    }

    companion object {
        private const val MOST_BACK = 100

        /** The one being made, which the editor and the rules share; lost when Android closes the game, but for what is on the shelf. */
        var now: Draft? = null
    }
}
