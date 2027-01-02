package com.bastlast.progressbar.workshop

import android.annotation.SuppressLint
import android.graphics.drawable.GradientDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.animation.OvershootInterpolator
import android.widget.FrameLayout
import android.widget.GridLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.widget.TextViewCompat
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.min
import kotlin.math.roundToInt

/** A level in small, with whether it is won; or a key as large. */
@SuppressLint("ViewConstructor")
class Tile(private val page: Page, private val wide: Int, private val high: Int) : FrameLayout(page) {
    /** That of the shelf it stands for. */
    var id: String? = null
        private set
    private var tick: View? = null

    /** What has an edge: a name may stand below it. */
    private val board = FrameLayout(page).apply {
        clipToOutline = true
        foreground = ContextCompat.getDrawable(page, R.drawable.tile)
    }

    init {
        isFocusable = true
        addView(board, LayoutParams(wide, high))
        layoutParams = GridLayout.LayoutParams().apply {
            width = wide
            height = high
            setMargins(0, 0, page.dp(GAP), page.dp(GAP))
        }
        ground(page.paint(R.attr.ground))
    }

    private fun ground(colour: Int) {
        board.background = GradientDrawable().apply {
            setColor(colour)
            cornerRadius = page.dp(14).toFloat()
        }
    }

    private fun put(view: View, gravity: Int, width: Int = LayoutParams.WRAP_CONTENT, height: Int = LayoutParams.WRAP_CONTENT, start: Int = 0, top: Int = 0, end: Int = 0, bottom: Int = 0) =
        board.addView(view, LayoutParams(width, height, gravity).apply { setMargins(start, top, end, bottom) })

    private fun sign(name: String, size: Int, colour: Int) = ImageView(page).apply { setImageDrawable(SignDrawable(name, colour, page.dp(size))) }

    private fun caption(text: String, colour: Int) = page.lettering(text, 13f, isHeavy = true).apply {
        setTextColor(colour)
        gravity = Gravity.CENTER
        maxLines = 1
        // A long name is written smaller
        TextViewCompat.setAutoSizeTextTypeUniformWithConfiguration(this, 8, 13, 1, TypedValue.COMPLEX_UNIT_SP)
        setPadding(page.dp(8), 0, page.dp(8), page.dp(5))
    }

    fun named(name: String, act: () -> Unit) = apply {
        tag = name
        setOnClickListener { act() }
    }

    /** A key. */
    fun key(name: String, title: String) = apply {
        val onFill = page.paint(R.attr.on_fill)
        ground(page.paint(R.attr.fill))
        board.foreground = null
        put(sign(name, 30, onFill), Gravity.CENTER, bottom = page.dp(12))
        put(caption(title, onFill), Gravity.BOTTOM, LayoutParams.MATCH_PARENT, page.dp(25))
        contentDescription = title
    }

    /** A level as it opens. */
    fun level(recipe: Recipe?, rank: Int? = null, caption: String? = null) = apply {
        val inks = Inks.of(page, recipe?.colour ?: 1)
        ground(inks.ground)
        if (recipe != null) {
            val picture = Stage(page, page.board, inks).apply { show(recipe) }
            ViewCompat.setImportantForAccessibility(picture, ViewCompat.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS)
            put(picture, Gravity.TOP or Gravity.CENTER_HORIZONTAL, wide, high)
        }
        if (caption != null) {
            layoutParams.height = high + page.dp(CAPTION)
            // On the page, and not on the level
            addView(caption(caption, page.paint(R.attr.ink)), LayoutParams(LayoutParams.MATCH_PARENT, page.dp(CAPTION), Gravity.BOTTOM))
        }
        if (rank != null) badge("$rank", null, inks)
        contentDescription = caption ?: ((if (rank == null) "" else "$rank. ") + (recipe?.clue?.takeIf { it.isNotEmpty() }?.let(page::read) ?: page.words("w_one_level")))
    }

    /** One of the shelf. */
    fun item(item: Shelf.Item) = level(item.next).apply {
        id = item.id
        val inks = Inks.of(page, item.next?.colour ?: 1)
        // An empty ring on one's own would look like a box to tick
        if (item.isWon || item.isReceived) {
            tick = sign(if (item.isWon) "won" else "ring", 19, if (item.isWon) inks.fill else inks.mid).also { put(it, Gravity.TOP or Gravity.END, top = page.dp(6), end = page.dp(6)) }
        }
        // Out there, as it is now or as it was
        if (item.shares.isNotEmpty()) put(sign(if (item.isChanged) "changed" else "share", 15, inks.ink), Gravity.TOP or Gravity.END, top = page.dp(7), end = page.dp(30))
        if (item.isChain) {
            badge((if (item.reached > 0) "${item.reached}/" else "") + item.recipes.size, "link", inks)
            contentDescription = "${page.words("w_chain")} ${item.recipes.size}"
        }
        contentDescription = "$contentDescription, ${page.words(if (item.isWon) "w_is_won" else "w_not_won")}"
    }

    /** The one chosen now, among others. */
    fun mark() {
        isSelected = true
        board.foreground = GradientDrawable().apply {
            setStroke(page.dp(3), page.paint(R.attr.fill))
            cornerRadius = page.dp(14).toFloat()
        }
    }

    private fun badge(text: String, sign: String?, inks: Inks) {
        val label = TextView(page, null, 0, R.style.Heavy).apply {
            textSize = 13f
            letterSpacing = 0f
            setTextColor(inks.onFill)
            label(text, sign)
            setPadding(page.dp(7), page.dp(1), page.dp(7), page.dp(1))
            background = GradientDrawable().apply {
                setColor(inks.fill)
                cornerRadius = page.dp(10).toFloat()
            }
        }
        put(label, Gravity.TOP or Gravity.START, start = page.dp(6), top = page.dp(6))
    }

    /** What more can be done to it: under a finger that stays, and in its corner for who does not think of staying. */
    fun more(name: String, choices: () -> List<Choice>) = apply {
        val dots = page.chip("", name + "_more", "more", said = page.words("w_more")).opens(choices)
        dots.setBackgroundColor(0)
        dots.setTextColor(0xFFFFFFFF.toInt())
        dots.setPadding(page.dp(14), page.dp(14), page.dp(14), page.dp(2))
        put(dots, Gravity.BOTTOM or Gravity.END)
        setOnLongClickListener {
            openMenu(dots, choices())
            true
        }
    }

    /** Comes out of nothing, a little too large at first. */
    fun pop(after: Long = 0) {
        scaleX = 0f
        scaleY = 0f
        animate().scaleX(1f).scaleY(1f).setStartDelay(after).setInterpolator(OvershootInterpolator(1.2f)).duration = POP_MS
    }

    /** Jumps, and its tick with it. */
    fun cheer() {
        val high = page.dp(12).toFloat()
        animate().translationY(-high).setDuration(CHEER_MS / 3).withEndAction { animate().translationY(0f).setInterpolator(OvershootInterpolator(3f)).duration = CHEER_MS * 2 / 3 }
        tick?.run { animate().scaleX(2.2f).scaleY(2.2f).setDuration(CHEER_MS / 2).withEndAction { animate().scaleX(1f).scaleY(1f).duration = CHEER_MS / 2 } }
    }

    private companion object {
        const val GAP = 12
        const val CAPTION = 24
        const val POP_MS = 240L
        const val CHEER_MS = 450L
    }
}

/** Lays tiles four by four, under titles. */
class Tiles(private val page: Page, private val list: LinearLayout, width: Int, private val pops: Boolean) {
    private val gap = page.dp(12)
    private val wide = min(page.dp(178), (width - 3 * gap) / COLUMNS)
    private val high = (wide * page.board.height / page.board.width).roundToInt()
    private var popped = 0
    val tiles = mutableListOf<Tile>()

    /** Under each other, no wider than four tiles. */
    private fun put(view: View, above: Int, below: Int) = list.addView(view, LinearLayout.LayoutParams(COLUMNS * wide + 3 * gap, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
        topMargin = page.dp(above)
        bottomMargin = page.dp(below)
    })

    fun new() = Tile(page, wide, high)

    fun section(name: String, new: List<Tile>) {
        put(page.lettering(name, 22f, isHeavy = true).also { ViewCompat.setAccessibilityHeading(it, true) }, 8, 8)
        if (new.isEmpty()) return
        val grid = GridLayout(page).apply { columnCount = COLUMNS }
        for ((index, tile) in new.withIndex()) {
            if (index % COLUMNS == COLUMNS - 1) (tile.layoutParams as GridLayout.LayoutParams).rightMargin = 0
            grid.addView(tile)
            // Only when the screen opens, as the numbers of the levels do
            if (pops) tile.pop(minOf(popped++, 16) * 15L)
        }
        tiles += new
        put(grid, 0, 2)
    }

    fun note(text: String) = put(page.lettering(text, 15f), 0, 12)

    private companion object {
        const val COLUMNS = 4
    }
}
