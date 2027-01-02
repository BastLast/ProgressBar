package com.bastlast.progressbar.workshop

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.os.Bundle
import android.os.SystemClock
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withSave
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.TheMail
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/** A page about the level being made. */
abstract class DraftPage : LevelPage() {
    protected val draft by lazy {
        val id = intent.getStringExtra(ID)
        Draft.now?.takeIf { id == null || it.item.id == id }
            // Android closed the game meanwhile: what was on the shelf is still there, but not the way back
            ?: shelf.find(id)?.let { Draft(it, shelf) }.also { Draft.now = it }
    }
    override val colour get() = draft?.recipe?.colour ?: 1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (draft == null) finish()
    }

    protected fun tints(now: Thing.Tint, done: (Thing.Tint) -> Unit): List<Choice> = Inks.of(this, colour).let { inks ->
        Thing.Tint.entries.map { tint -> Choice(words("w_tint_${tint.key}"), isOn = tint == now, colour = if (tint == Thing.Tint.GROUND) null else inks.of(tint)) { done(tint) } }
    }

    /** What stands for a thing in a menu. */
    protected fun sign(thing: Thing?): String? = thing?.let { if (it.kind == Thing.Kind.SIGN) it.words else it.kind.key }

    private val painter by lazy { Painter(Inks.of(this, colour), this) }

    /** What a thing looks like, where its name alone would not tell: a character, as it feels at first or in another [mood]. */
    protected fun portrait(thing: Thing?, mood: Thing.Mood? = null, size: Int = 28): Bitmap? =
        if (thing?.kind == Thing.Kind.ACTOR) painter.portrait(thing.words, mood ?: thing.mood, dp(size)) else null

    /** Each with its picture, and the word for it. */
    protected fun moods(now: Thing.Mood?, thing: Thing?, name: (Thing.Mood) -> String, done: (Thing.Mood) -> Unit): List<Choice> =
        Thing.Mood.entries.map { mood -> Choice(name(mood), picture = portrait(thing, mood), isOn = now?.let { it == mood }) { done(mood) } }

    override fun won(id: String?, colour: Int) {
        super.won(id, colour)
        draft?.let(::tellWon)
    }

    companion object {
        const val ID = "draft"
    }
}

/** Where a level is made: the screen as it will be, a little smaller, with what can be done to it around. */
class Editor : DraftPage() {
    @VisibleForTesting
    internal lateinit var stage: EditorStage
        private set
    private val tools by lazy { LinearLayout(this).apply { orientation = LinearLayout.VERTICAL } }
    private val details by lazy { LinearLayout(this).apply { gravity = Gravity.CENTER_VERTICAL } }
    private val strip by lazy {
        HorizontalScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            // That there is more is seen at its end
            isHorizontalFadingEdgeEnabled = true
            setFadingEdgeLength(dp(40))
            addView(details, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }
    }

    /** Whose details were last shown. */
    private var shown: Int? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val draft = draft ?: return
        page.doOnLayout {
            stage = EditorStage(this, draft, board, Inks.of(this, draft.recipe.colour), ::refresh, ::writeClue)
            val screen = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
            screen.addView(stage, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = dp(6) })
            screen.addView(strip, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(56)))
            page.addView(LinearLayout(this).apply {
                addView(tools, LinearLayout.LayoutParams(dp(TOOLS), ViewGroup.LayoutParams.MATCH_PARENT).apply { marginEnd = dp(10) })
                addView(screen, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f))
            })
            refresh()
            if (savedInstanceState == null && intent.getBooleanExtra(IS_COPY, false)) tell(words("w_is_copy"))
        }
    }

    override fun onResume() {
        super.onResume()
        // The rules may have changed it, and its colour with them
        if (::stage.isInitialized) refresh()
    }

    private fun tool(title: String, name: String, sign: String, isStrong: Boolean = false, said: String? = null) = chip(title, name, sign, isStrong, said).apply { setPadding(dp(6), 0, dp(6), 0) }

    /** Drawn again from the level, after any change. */
    private fun refresh() {
        val draft = draft ?: return
        if (isFinishing) return
        stage.refresh()
        tools.removeAllViews()
        val all = listOf(
            tool("", "back", "back", said = getString(R.string.back)).apply { setOnClickListener { finish() } },
            tool(words("w_add"), "add", "add").opens(::additions).allow(draft.recipe.things.size < Recipe.MOST_THINGS),
            tool("${words("w_rules")} ${draft.recipe.rules.size}", "rules", "rules").apply { setOnClickListener { openRules() } },
            tool(words("w_level"), "level", "level").opens(::settings),
            tool(words("w_undo"), "undo", "undo").apply { setOnClickListener { undo() } }.allow(draft.canUndo),
            tool(words("w_try"), "try", "play", isStrong = true).apply { setOnClickListener { tryOut(draft) } }
        )
        for (one in all) tools.addView(FrameLayout(this).apply { addView(one, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(48), Gravity.CENTER_VERTICAL)) }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        showDetails(draft)
    }

    private fun openRules(atEnd: Boolean = false) {
        Draft.now = draft
        startActivity(Intent(this, RulesPage::class.java).putExtra(ID, draft?.item?.id).putExtra(RulesPage.AT_END, atEnd))
    }

    private fun additions(): List<Choice> {
        val draft = draft ?: return emptyList()
        fun added(add: () -> Unit) {
            add()
            refresh()
            stage.arrive()
        }
        // The characters first: a list may be longer than a phone is high
        return listOf(Choice(words("w_actor") + "…", "actor") { pickActor { name -> added { draft.addActor(name) } } }) +
            (Thing.Kind.entries - Thing.Kind.ACTOR).mapIndexed { index, kind -> Choice(words("w_${kind.key}"), kind.key, isApart = index == 0) { added { draft.add(kind) } } } +
            Choice(words("w_enemy"), "ladybug", note = words("w_enemy_does"), isApart = true) { added(draft::addEnemy) }
    }

    private fun undo() {
        val colour = colour
        draft?.undo()
        if (colour != this.colour) recreate() else refresh()
    }

    private fun writeClue() = openWords(draft?.recipe?.clue.orEmpty()) { clue ->
        draft?.change { it.copy(clue = clue) }
        refresh()
    }

    private fun settings(): List<Choice> {
        val draft = draft ?: return emptyList()
        val recipe = draft.recipe
        return listOfNotNull(
            Choice(words("w_clue"), "clue", note = if (recipe.clue.isEmpty()) words("w_no_clue") else read(recipe.clue), act = ::writeClue),
            Choice(words("w_colour"), "colour", inside = (1..7).map { place ->
                Choice(words("w_colour_$place"), isOn = recipe.colour == place, colour = Inks.of(this, place).fill) {
                    draft.change { it.copy(colour = place) }
                    recreate()
                }
            }),
            Choice(words("w_decor") + "…", "decor", note = words("w_decor_" + recipe.decor.ifEmpty { "none" })) {
                pickDecor(recipe) { name ->
                    draft.change { it.copy(decor = name) }
                    refresh()
                }
            },
            if (TheMail.isHere(this)) Choice(words("w_share"), "share", note = if (draft.item.isWon) null else words("w_not_won")) { share(draft.item) } else null,
            Choice(words("w_delete_level"), "trash", isApart = true) {
                ask(words("w_delete_sure"), Key(getString(R.string.back), "stay"), Key(words("w_delete"), "delete") {
                    draft.delete()
                    Draft.now = null
                    finish()
                })
            }
        )
    }

    // What is selected

    private fun showDetails(draft: Draft) {
        details.removeAllViews()
        fun put(view: View) = details.addView(view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { marginEnd = dp(7) })
        val thing = draft.recipe.thing(draft.selected)
        if (shown != draft.selected) strip.scrollTo(0, 0)
        shown = draft.selected
        if (thing == null) {
            put(lettering(words(if (draft.recipe.things.isEmpty()) "w_add_first" else "w_select"), 14f))
            return
        }
        val id = thing.id
        fun change(how: (Thing) -> Thing) {
            draft.change(id, how)
            refresh()
        }
        put(lettering(draft.name(id, ::words), 16f, isHeavy = true).apply { maxWidth = dp(190) })
        // What the thing does, from the thing itself
        put(chip(words("w_rule"), "thing_rule", "add", isStrong = true).opens { ruleAbout(draft, thing) })
        if (thing.counts) {
            val some = if (thing.kind == Thing.Kind.BAR) listOf(0, 10, 25, 50, 75, 100) else listOf(0, 1, 5, 10, 50, 100)
            put(chip("${words("w_start")} ${thing.value}", "value").opens {
                amounts(thing.value, some) { new -> change { it.copy(value = if (it.kind == Thing.Kind.BAR) new.coerceIn(0, 100) else new) } }
            })
        }
        when (thing.kind) {
            Thing.Kind.NUMBER -> put(chip(if (thing.words.isEmpty()) words("w_name") else read(thing.words), "name", "tag") { openWords(thing.words) { new -> change { it.copy(words = new) } } })
            Thing.Kind.WORDS, Thing.Kind.BUTTON ->
                put(chip(if (thing.words.isEmpty()) words("w_write") else read(thing.words), "words", "words") { openWords(thing.words) { new -> change { it.copy(words = new) } } })
            Thing.Kind.SIGN -> put(chip(words("w_sign_which"), "sign", thing.words).opens {
                Thing.SIGNS.map { sign -> Choice(words("w_sign_$sign"), sign, isOn = sign == thing.words) { change { it.copy(words = sign) } } }
            })
            Thing.Kind.ACTOR -> {
                put(chip(words("w_sign_which"), "actor", picture = portrait(thing)) {
                    pickActor(thing.words) { name ->
                        change { it.copy(words = name) }
                        stage.arrive()
                    }
                })
                put(chip(words("w_mood_${thing.mood.key}"), "mood", "mood", isStrong = thing.mood != Thing.Mood.CALM).opens {
                    moods(thing.mood, thing, { words("w_mood_${it.key}") }) { mood -> change { it.copy(mood = mood) } }
                })
            }
            else -> Unit
        }
        put(chip("", "hidden", if (thing.isHidden) "hidden" else "shown", isStrong = thing.isHidden, said = words("w_hidden")) { change { it.copy(isHidden = !it.isHidden) } }.apply { isSelected = thing.isHidden })
        put(chip("", "twin", "twin", said = words("w_twin")) {
            draft.double(thing)
            refresh()
            stage.arrive()
        }.allow(draft.recipe.things.size < Recipe.MOST_THINGS))
        put(chip("", "remove", "trash", said = words("w_delete")) { remove(draft, id) })
        put(chip(words("w_roam_${thing.roam.key}"), "roam", "wind", isStrong = thing.roam != Thing.Roam.NO).opens {
            Thing.Roam.entries.map { way -> Choice(words("w_roam_${way.key}"), isOn = way == thing.roam) { change { it.copy(roam = way) } } } +
                listOf(100 to "small", 250 to "middle", 500 to "large").mapIndexed { index, (pace, name) ->
                    Choice(words("w_pace_$name"), isOn = pace == thing.pace, isOff = thing.roam == Thing.Roam.NO, isApart = index == 0) { change { it.copy(pace = pace) } }
                }
        })
        // A character has colours of its own
        if (thing.kind != Thing.Kind.ACTOR) put(chip(words("w_colour"), "tint", "colour").opens { tints(thing.tint) { tint -> change { it.copy(tint = tint) } } })
        put(chip("${thing.turn}°", "turn", "turn").opens {
            listOf(0, 15, 30, 45, 90, 135, 180, 270).map { turn -> Choice("$turn°", isOn = turn == thing.turn) { change { it.copy(turn = turn) } } }
        })
        put(chip(words("w_loose_${thing.loose.key}"), "loose", "loose", isStrong = thing.loose != Thing.Loose.NO).opens {
            Thing.Loose.entries.map { way -> Choice(words("w_loose_${way.key}"), isOn = way == thing.loose) { change { it.copy(loose = way) } } }
        })
        put(chip(words("w_mirrored"), "mirrored", if (thing.isMirrored) "check" else "mirror", isStrong = thing.isMirrored) { change { it.copy(isMirrored = !it.isMirrored) } }.apply { isSelected = thing.isMirrored })
    }

    private fun ruleAbout(draft: Draft, thing: Thing): List<Choice> {
        val name = draft.name(thing.id, ::words)
        val isButton = thing.kind == Thing.Kind.BUTTON
        val meets = if (draft.recipe.things.size > 1) listOf(When.Kind.TOUCHING) else emptyList()
        val kinds = (if (thing.counts) listOf(When.Kind.AT_LEAST, When.Kind.AT_MOST) else emptyList()) + (if (isButton) emptyList() else meets) +
            listOf(When.Kind.PRESS, When.Kind.HELD, When.Kind.RELEASE, When.Kind.ELSEWHERE, When.Kind.OVER) + (if (isButton) meets else emptyList())
        return kinds.map { kind ->
            // Its name in full, on the side where the sentence has it
            val words = words("w_when_${kind.key}")
            Choice(if (kind.isTouch) "$words $name" else "$name $words…", "bolt") {
                val other = if (kind.takesOther) draft.recipe.things.firstOrNull { it.id != thing.id }?.id else null
                val on = When(kind, thing.id, other, if (kind != When.Kind.AT_LEAST) 0 else if (thing.kind == Thing.Kind.BAR) 100 else 10)
                draft.change { it.copy(rules = it.rules + Rule(on, then = listOf(draft.usualStep(kind)))) }
                openRules(atEnd = true)
            }
        }
    }

    private fun remove(draft: Draft, id: Int) {
        val name = draft.name(id, ::words)
        val before = draft.recipe.rules.size
        draft.change { it.without(id) }
        refresh()
        val gone = before - draft.recipe.rules.size
        if (gone > 0) ask(words("w_rules_gone", name, gone), Key(words("w_undo"), "undo_remove") { undo() }, Key("OK", "ok"))
    }

    override fun changed() = refresh()

    companion object {
        /** Whether it is an example opened to see how it is made, which has to be told. */
        const val IS_COPY = "isCopy"
        private const val TOOLS = 128

        fun of(context: Context, draft: Draft): Intent {
            Draft.now = draft
            return Intent(context, Editor::class.java).putExtra(ID, draft.item.id)
        }
    }
}

/** The level, still: a finger selects a thing, takes it along, or pulls its corner. */
@SuppressLint("ViewConstructor")
class EditorStage(context: Context, private val draft: Draft, board: Board, inks: Inks, private val changed: () -> Unit, private val writeClue: () -> Unit) : Stage(context, board, inks) {
    override val showsHidden = true

    private sealed class Hold {
        class Moving(val grip: Spot) : Hold()
        class Sizing(val grip: Spot) : Hold()
    }

    private var hold: Hold? = null

    /** As it is under the finger, before it is let go. */
    private var live: Thing? = null
    private var isInMiddle = false
    private val paint = Signs.paint()
    private val box = RectF()
    private val edges = Path().apply { addRoundRect(0f, 0f, board.width.toFloat(), board.height.toFloat(), 14f, 14f, Path.Direction.CW) }
    private val right = Spot(board.width - 34, 33.0)

    init {
        tellAloud { id ->
            draft.selected = id
            changed()
        }
        contentDescription = context.words("w_select")
    }

    fun refresh() {
        val live = live
        show(if (live == null) draft.recipe else draft.recipe.change(live.id) { live })
        changedAloud()
    }

    private fun centre(thing: Thing) = Spot(thing.x / 1000.0 * board.width, thing.y / 1000.0 * board.height)

    /** What goes about by itself does so here too, around its place. */
    override fun drift(thing: Thing, now: Long): Spot {
        if (thing.roam == Thing.Roam.NO || live != null) return HERE
        val far = thing.reach(board.width, board.height)
        val turn = now % ROUND_MS * 2 * PI / ROUND_MS
        return Spot(if (thing.roam == Thing.Roam.UP_AND_DOWN) 0.0 else sin(turn) * far, if (thing.roam == Thing.Roam.ACROSS) 0.0 else (if (thing.roam == Thing.Roam.ROUND) -cos(turn) else sin(turn)) * far)
    }

    private fun drift(thing: Thing) = drift(thing, SystemClock.uptimeMillis())

    /** What was just added comes out of nothing. */
    fun arrive() {
        draft.selected?.let(::pop)
        performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    /** Where the handle of the one selected is. */
    private fun corner(thing: Thing): Spot {
        val x = thing.w / 2.0 + AROUND
        val y = thing.h / 2.0 + AROUND
        val turn = thing.turn * PI / 180
        return centre(thing) + Spot(x * cos(turn) - y * sin(turn), x * sin(turn) + y * cos(turn)) + drift(thing)
    }

    private fun thing(at: Spot): Int? {
        fun has(thing: Thing): Boolean {
            val middle = centre(thing) + drift(thing)
            return Frame(middle.x, middle.y, thing.w.toDouble(), thing.h.toDouble()).holds(at.turned(middle, thing.turn.toDouble()), TOUCHED)
        }
        // The one selected first: it may lie under another
        draft.recipe.thing(draft.selected)?.let { if (has(it)) return it.id }
        return draft.recipe.things.lastOrNull(::has)?.id
    }

    fun begin(p: Spot) {
        val now = draft.recipe.thing(draft.selected)
        // The corner of something small is close to its middle, which moves it
        if (now != null && p.distance(corner(now)) < min(38.0, p.distance(centre(now) + drift(now)))) {
            hold = Hold.Sizing(p - corner(now))
            live = now
            return
        }
        val found = thing(p)
        if (p.distance(right) < 38 && found == null) {
            writeClue()
            return
        }
        draft.selected = found
        val one = draft.recipe.thing(found)
        hold = one?.let { Hold.Moving(p - centre(it) - drift(it)) }
        live = one
        changed()
    }

    fun pull(p: Spot) {
        val thing = live ?: return
        val new = when (val hold = hold ?: return) {
            is Hold.Moving -> {
                val to = p - hold.grip
                val x = (to.x / board.width * 1000).roundToInt().coerceIn(0, 1000)
                // The middle holds it a little
                val wasInMiddle = isInMiddle
                isInMiddle = abs(x - 500) < 12
                // Felt, when it falls into place
                if (isInMiddle && !wasInMiddle && thing.x != 500) performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
                thing.copy(x = if (isInMiddle) 500 else x, y = (to.y / board.height * 1000).roundToInt().coerceIn(0, 1000))
            }
            is Hold.Sizing -> {
                val from = (p - hold.grip).turned(centre(thing), thing.turn.toDouble()) - centre(thing)
                val w = (2 * from.x - 2 * AROUND).roundToInt().coerceIn(16, board.width.toInt())
                val h = (2 * from.y - 2 * AROUND).roundToInt().coerceIn(8, board.height.toInt())
                if (thing.isSquare) max(w, h).coerceIn(16, board.height.toInt()).let { thing.copy(w = it, h = it) } else thing.copy(w = w, h = h)
            }
        }
        if (new == thing) return
        live = new
        refresh()
    }

    fun letGo() {
        isInMiddle = false
        val new = live
        live = null
        hold = null
        if (new != null) draft.change(new.id) { new }
        changed()
    }

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        val p = toBoard(event.x, event.y)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> begin(p)
            MotionEvent.ACTION_MOVE -> pull(p)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> letGo()
        }
        return true
    }

    // For who cannot drag

    override fun actions(): List<Pair<String, (Int) -> Unit>> {
        fun move(x: Int = 0, y: Int = 0, w: Int = 0): (Int) -> Unit = { id ->
            draft.change(id) {
                val wide = (it.w + w).coerceIn(16, board.width.toInt())
                it.copy(x = (it.x + x).coerceIn(0, 1000), y = (it.y + y).coerceIn(0, 1000), w = wide, h = if (it.isSquare) wide else it.h)
            }
            changed()
        }
        return listOf("w_do_left" to move(x = -30), "w_do_right" to move(x = 30), "w_do_up" to move(y = -50), "w_do_down" to move(y = 50), "w_do_widen" to move(w = 20), "w_narrow" to move(w = -20))
            .map { (name, act) -> context.words(name) to act }
    }

    override fun said(thing: Thing, state: Machine.State): String = draft.name(thing.id, context::words)

    // What is around it

    private fun edge(canvas: Canvas, colour: Int, width: Float, corner: Float) = canvas.drawRoundRect(box, corner, corner, paint.apply {
        style = Paint.Style.STROKE
        strokeWidth = width
        color = colour
    })

    /** Drawn once: what goes about before it is drawn again at each frame. */
    private var backdrop: Pair<String, Bitmap>? = null

    override fun drawBackdrop(canvas: Canvas) {
        if (decor.isEmpty()) return
        val size = (board.width * zoom).roundToInt() to (board.height * zoom).roundToInt()
        val picture = backdrop?.takeIf { (name, one) -> name == decor && one.width to one.height == size }?.second ?: createBitmap(size.first, size.second).also { new ->
            Canvas(new).run {
                scale(zoom, zoom)
                clipPath(edges)
                super.drawBackdrop(this)
            }
            backdrop = decor to new
        }
        box.set(0f, 0f, board.width.toFloat(), board.height.toFloat())
        canvas.drawBitmap(picture, null, box, null)
    }

    override fun drawUnder(canvas: Canvas) {
        box.set(1f, 1f, board.width.toFloat() - 1, board.height.toFloat() - 1)
        edge(canvas, inks.line, 2f, 14f)
        // What the game itself puts in the corners
        for ((name, x) in listOf("back" to 28f, "again" to 76f, "clue" to right.x.toFloat())) {
            canvas.withSave {
                translate(x - 11, 22f)
                Signs.draw(this, name, 22f, paint.apply { color = if (name == "clue") inks.line else inks.track })
            }
        }
        if (isInMiddle) canvas.drawLine(board.width.toFloat() / 2, 0f, board.width.toFloat() / 2, board.height.toFloat(), paint.apply {
            strokeWidth = 2f
            color = inks.line
        })
    }

    override fun drawOver(canvas: Canvas, now: Long) {
        val thing = live ?: draft.recipe.thing(draft.selected)
        if (thing != null) {
            val middle = centre(thing) + drift(thing, now)
            canvas.withSave {
                translate(middle.x.toFloat(), middle.y.toFloat())
                rotate(thing.turn.toFloat())
                val x = (thing.w / 2f + AROUND).toFloat()
                val y = (thing.h / 2f + AROUND).toFloat()
                box.set(-x, -y, x, y)
                edge(this, inks.ink, 2f, 6f)
                paint.style = Paint.Style.FILL
                drawCircle(x, y, 11f, paint)
            }
        }
        if (live == null && draft.recipe.things.any { it.roam != Thing.Roam.NO }) postInvalidateOnAnimation()
    }

    private companion object {
        /** Between a thing and the frame that says it is selected. */
        const val AROUND = 6.0
        const val TOUCHED = 60.0
        const val ROUND_MS = 4_000L
    }
}
