package com.bastlast.progressbar.workshop

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.updatePadding
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Run
import com.bastlast.progressbar.TheMail
import java.io.File

/** A page that is a list of tiles. */
abstract class TilePage : Page() {
    protected val list by lazy {
        LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            updatePadding(top = dp(6), bottom = dp(20))
        }
    }
    protected val scroll by lazy { ScrollView(this) }
    private var isOpen = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scroll.addView(list, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        page.addView(scroll)
        layoutInflater.inflate(R.layout.back_sign, page)
    }

    override fun onResume() {
        super.onResume()
        // Changed elsewhere, perhaps
        page.doOnLayout { refresh() }
    }

    /** Drawn again from the shelf. */
    protected fun refresh(): List<Tile> {
        val place = scroll.scrollY
        list.removeAllViews()
        // Nothing under the way back
        val tiles = Tiles(this, list, scroll.width - 2 * dp(BACK), !isOpen)
        tiles.fill()
        isOpen = true
        scroll.doOnLayout { scroll.scrollTo(0, place) }
        return tiles.tiles
    }

    protected abstract fun Tiles.fill()

    private companion object {
        const val BACK = 52
    }
}

/** The levels and the chains one made, and those one received, won or not. */
class Workshop : TilePage() {
    /** The level that was won just before this screen came back. */
    private var justWon: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (TheMail.isHere(this)) {
            val code = chip(getString(R.string.code), "code", "receive") { askCode(::receive) }
            page.addView(code, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP or Gravity.END).apply { topMargin = dp(4) })
        }
        if (savedInstanceState == null) intent.getStringExtra(CODE)?.let { code -> page.doOnLayout { receive(code) } }
    }

    override fun onResume() {
        super.onResume()
        late?.let { (errand, answer) ->
            late = null
            page.doOnLayout { settle(errand, answer) }
        }
    }

    override fun Tiles.fill() {
        if (isOpen(this@Workshop)) {
            section(words("w_mine"), listOf(new().key("plus", words("w_new")).named("new_level") { startActivity(Intent(this@Workshop, TemplatesPage::class.java)) }) + shelf.mine.reversed().mapIndexed { index, item ->
                tile(item, "mine${index + 1}") { edit(item) }
            })
            // Nothing to put in a chain before that
            if (shelf.items.count { it.isWon && !it.isChain } >= 2 || shelf.chains.isNotEmpty()) {
                section(words("w_chains"), listOf(new().key("link", words("w_new_chain")).named("new_chain") { startActivity(Intent(this@Workshop, ChainPage::class.java)) }) + shelf.chains.reversed().mapIndexed { index, item ->
                    tile(item, "chain${index + 1}") { edit(item) }
                })
            } else {
                note(words("w_chains_later"))
            }
        } else {
            section(words("w_title"), emptyList())
            note(words(if (Run.isUnlocked(this@Workshop)) "w_locked" else "w_locked_far"))
        }
        val (examples, received) = shelf.received.partition { it.isExample }
        for ((name, items) in listOf("received" to received, "example" to examples)) {
            if (items.isNotEmpty()) section("${words("w_$name")}  ${items.count { it.isWon }}/${items.size}", items.mapIndexed { index, item -> tile(item, "$name${index + 1}") { playNow(item) } })
        }
    }

    private fun edit(item: Shelf.Item) {
        if (item.isChain) {
            startActivity(Intent(this, ChainPage::class.java).putExtra(ChainPage.ITEM, item.id))
        } else {
            startActivity(Editor.of(this, Draft(item, shelf)))
        }
    }

    private fun playNow(item: Shelf.Item) = play(shelf.find(item.id) ?: item)

    private fun Tiles.tile(item: Shelf.Item, name: String, act: () -> Unit) = new().item(item).named(name, act).more(name) { choices(item, act) }

    private fun choices(item: Shelf.Item, act: () -> Unit): List<Choice> = buildList {
        add(Choice(getString(R.string.play), "play", isOff = item.recipes.isEmpty()) { playNow(item) })
        if (!item.isReceived) add(Choice(words("w_edit"), "edit", act = act))
        if (item.isExample && isOpen(this@Workshop)) {
            add(Choice(words("w_see_how"), "tools") { startActivity(Editor.of(this@Workshop, Draft(Shelf.Item(item.recipes), shelf)).putExtra(Editor.IS_COPY, true)) })
        }
        if (TheMail.isHere(this@Workshop)) {
            if (item.isReceived) {
                if (item.code != null) add(Choice(words("w_report"), "report") { report(item) })
            } else {
                val note = item.share?.let { Post.write(it.code) } ?: if (item.isChanged) words("w_changed") else if (item.isWon) null else words("w_not_won")
                add(Choice(words("w_share"), "share", note = note) { share(item) })
                if (item.shares.any { it.key != null }) add(Choice(words("w_take_back"), "undo") { takeBack(item) })
            }
        }
        add(Choice(words("w_delete"), "trash", isApart = true) {
            ask(words(if (item.isChain) "w_delete_chain_sure" else "w_delete_sure"), Key(getString(R.string.back), "stay"), Key(words("w_delete"), "delete") {
                shelf.remove(item.id)
                refresh()
            })
        })
    }

    override fun won(id: String?, colour: Int) {
        super.won(id, colour)
        justWon = id
        page.post {
            val tile = refresh().firstOrNull { it.id == justWon } ?: return@post
            justWon = null
            // Wherever it is in the list, it is seen getting its tick
            scroll.post { scroll.requestChildFocus(tile, tile) }
            tile.postDelayed(tile::cheer, CHEER_AFTER_MS)
            val item = shelf.find(id) ?: return@post
            if (item.isChain) tell(words("w_chain_won", item.recipes.size))
        }
    }

    override fun changed() {
        refresh()
    }

    override fun arrived(item: Shelf.Item) {
        refresh()
        if (item.isReceived) play(item) else tell(words("w_is_yours"))
    }

    companion object {
        /** A code typed elsewhere, to be asked for. */
        const val CODE = "code"
        private const val CHEER_AFTER_MS = 340L

        /** An answer that came once the screen that waited for it was gone. */
        var late: Pair<Errand, Errand.Answer>? = null

        @VisibleForTesting
        internal var tested: Shelf? = null
        private var shelf: Shelf? = null

        fun shelf(context: Context): Shelf = tested ?: shelf ?: Shelf(File(context.filesDir, "levels.json")).also { shelf = it }

        /** Whether everything is open to who tries the game; null is as Android says. */
        @VisibleForTesting
        internal var isTried: Boolean? = null

        /** Making levels is for who knows them all: a run has to be finished first. Playing those of others is for everyone. */
        fun isOpen(context: Context): Boolean = Run.wasFinished(context) || (isTried ?: (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0))
    }
}

/** What a new level starts from. */
class TemplatesPage : TilePage() {
    override fun Tiles.fill() = section(words("w_start_from"), Templates.ALL.map { (name, recipe) ->
        new().level(recipe, caption = words("w_from_$name")).named("from_$name") {
            startActivity(Editor.of(this@TemplatesPage, Draft(Shelf.Item(listOf(recipe)), shelf)))
            // The way back from the level is the workshop
            finish()
        }
    })
}

/** Puts levels one after the other, to be played in a row. They are copies: changing a level later leaves its chains alone. */
class ChainPage : TilePage() {
    private lateinit var item: Shelf.Item
    private lateinit var start: View

    override fun lookNow() = com.bastlast.progressbar.Look.COLOUR

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        item = shelf.find(savedInstanceState?.getString(ITEM) ?: intent.getStringExtra(ITEM)) ?: Shelf.Item(emptyList(), isChain = true)
        start = chip(getString(R.string.play), "try", "play", isStrong = true) { play(shelf.find(item.id) ?: item) }
        page.addView(start, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP or Gravity.END).apply { topMargin = dp(4) })
    }

    override fun onSaveInstanceState(state: Bundle) {
        super.onSaveInstanceState(state)
        state.putString(ITEM, item.id)
    }

    private fun change(how: (List<Recipe>) -> List<Recipe>): List<Tile> {
        val now = shelf.find(item.id) ?: item
        item = now.copy(recipes = how(now.recipes), isChanged = now.isChanged || now.shares.isNotEmpty(), isWon = false, reached = 0)
        if (item.recipes.isEmpty()) shelf.remove(item.id) else shelf.save(item)
        return refresh()
    }

    private fun List<Recipe>.swapped(one: Int, other: Int) = toMutableList().apply { this[one] = this[other].also { this[other] = this[one] } }

    override fun Tiles.fill() {
        shelf.find(item.id)?.let { item = it }
        val count = item.recipes.size
        start.allow(count > 1)
        section(words("w_chain") + " · " + words("w_in_order").replaceFirstChar(Char::lowercaseChar), item.recipes.mapIndexed { index, recipe ->
            new().level(recipe, index + 1).apply { tag = "link${index + 1}" }.opens {
                listOf(
                    Choice(words("w_sooner"), "sooner", isOff = index == 0) { change { it.swapped(index, index - 1) } },
                    Choice(words("w_later"), "later", isOff = index == count - 1) { change { it.swapped(index, index + 1) } },
                    Choice(words("w_take_out"), "out", isApart = true) { change { it.filterIndexed { place, _ -> place != index } } }
                )
            }
        })
        if (count == 0) note(words("w_chain_empty"))
        if (count >= Shelf.Item.LONGEST) return
        // One's own first, then those of friends; only what can be won may be given to somebody
        val all = shelf.mine.reversed() + shelf.received.filter { !it.isChain }
        val won = all.filter { it.isWon }
        section(words("w_add"), won.mapIndexed { index, level ->
            // Without the tick of what is won: it would look chosen already
            new().level(level.recipes[0]).named("choice${index + 1}") {
                // Seen arriving at the end of the row
                change { it + level.recipes[0] }.firstOrNull { it.tag == "link${item.recipes.size}" }?.pop()
            }
        })
        if (won.size < all.size) note(words("w_only_won"))
    }

    override fun won(id: String?, colour: Int) {
        super.won(id, colour)
        tell(words("w_chain_won", item.recipes.size))
    }

    companion object {
        const val ITEM = "item"
    }
}
