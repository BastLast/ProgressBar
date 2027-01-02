package com.bastlast.progressbar.workshop

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Bundle
import android.os.SystemClock
import android.text.TextPaint
import android.view.ContextThemeWrapper
import android.view.MotionEvent
import android.view.View
import android.widget.TextView
import androidx.core.graphics.createBitmap
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withSave
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.customview.widget.ExploreByTouchHelper
import com.bastlast.progressbar.Look
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.Crayon
import com.bastlast.progressbar.levels.LooseEasel
import com.bastlast.progressbar.paint
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/** What a made level is drawn on, in points: as on the iPhone, for a level to be the same on both. */
data class Board(val width: Double, val height: Double) {
    companion object {
        /** At least 760 by 400, in the shape of the screen. */
        fun of(width: Int, height: Int): Board {
            val scale = min(width / 760.0, height / 400.0)
            return if (scale <= 0) Board(840.0, 400.0) else Board(min(920.0, width / scale), min(570.0, height / scale))
        }
    }
}

/** The colours and the letters a made level is drawn with. Always those of its own colour: in the other looks two of its tints are the same, and a level may play with them. */
class Inks private constructor(context: Context) {
    val ground = context.paint(R.attr.ground)
    val ink = context.paint(R.attr.ink)
    val fill = context.paint(R.attr.fill)
    val onFill = context.paint(R.attr.on_fill)
    val track = context.paint(R.attr.track_color)
    val line = context.paint(R.attr.line_color)
    val mid = ColorUtils.blendARGB(ground, ink, 0.55f)
    val heavy: Typeface = TextView(ContextThemeWrapper(context, R.style.FontOfTitles)).typeface
    val medium: Typeface = TextView(context).typeface

    fun of(tint: Thing.Tint): Int = when (tint) {
        Thing.Tint.FILL -> fill
        Thing.Tint.INK -> ink
        Thing.Tint.MID -> mid
        Thing.Tint.LINE -> line
        Thing.Tint.GROUND -> ground
    }

    companion object {
        fun of(context: Context, colour: Int): Inks = Inks(ContextThemeWrapper(context, R.style.Game).also { Look.COLOUR.dress(it.theme, colour) })
    }
}

/** Draws the things of a level as they are at this instant, in the points of its board. */
class Painter(val inks: Inks, private val context: Context) {
    private val paint = Signs.paint()
    private val letters = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER }
    private val box = RectF()
    private val easel = LooseEasel(inks.ground, inks.ink, inks.fill, inks.onFill, inks.track, inks.heavy)
    private val crayon = Crayon(easel)

    /** What is behind everything, as large as that, around where the canvas is. */
    fun backdrop(canvas: Canvas, name: String, width: Float, height: Float) {
        if (name.isEmpty()) return
        easel.time = AWAKE
        crayon.canvas = canvas
        crayon.decor(name, width, height)
    }

    /** A character of this size, which has been there for so many seconds. */
    fun actor(canvas: Canvas, name: String, mood: Thing.Mood, size: Float, gait: Gait, time: Float = AWAKE) = canvas.withScale(size / 100 * gait.facing.toFloat(), size / 100) {
        easel.time = time
        crayon.canvas = this
        crayon.actor(name, mood.key, gait.since.toFloat(), gait.walk.toFloat(), gait.gaze.x.toFloat(), gait.gaze.y.toFloat())
    }

    /** In small, for a menu or a key: on the black it is made for. */
    fun portrait(name: String, mood: Thing.Mood, size: Int): Bitmap = createBitmap(size, size).also {
        Canvas(it).run {
            translate(size / 2f, size / 2f)
            round(size.toFloat(), size.toFloat(), size / 4f, inks.ground)
            actor(this, name, mood, size * 0.94f, Gait())
        }
    }

    private fun Canvas.round(width: Float, height: Float, corner: Float, colour: Int) {
        box.set(-width / 2, -height / 2, width / 2, height / 2)
        drawRoundRect(box, corner, corner, paint.apply { color = colour })
    }

    /** What is written on a thing. */
    fun text(thing: Thing, state: Machine.State): String = if (thing.kind == Thing.Kind.NUMBER) state.value.roundToInt().toString() else context.read(state.words)

    /** From the middle of the thing, which is where the canvas is; [value] is how full a bar is shown, and [gait] how a character carries itself, at this [time]. */
    fun draw(canvas: Canvas, thing: Thing, state: Machine.State, value: Double, opacity: Float = 1f, gait: Gait = Gait(), time: Float = AWAKE): Unit = canvas.run {
        val w = state.w.toFloat()
        val h = state.h.toFloat()
        val least = min(w, h)
        val colour = inks.of(state.tint).faded(opacity)
        when (thing.kind) {
            Thing.Kind.BAR -> {
                round(w, h, min(24f, h / 2), inks.track.faded(opacity))
                val full = (w * value / 100).toFloat()
                if (full > 0) {
                    box.set(-w / 2, -h / 2, -w / 2 + full, h / 2)
                    val corner = min(min(24f, h / 2), full / 2)
                    drawRoundRect(box, corner, corner, paint.apply { color = colour })
                }
            }
            Thing.Kind.NUMBER, Thing.Kind.WORDS -> write(text(thing, state), w, h * 0.86f, colour, if (thing.kind == Thing.Kind.WORDS) inks.medium else inks.heavy)
            Thing.Kind.BUTTON -> {
                round(w, h, min(20f, least / 2), colour)
                write(text(thing, state), w - 20, h * 0.36f, (if (state.tint == Thing.Tint.FILL) inks.onFill else inks.ground).faded(opacity), inks.heavy)
            }
            Thing.Kind.BOX -> round(w, h, min(8f, least / 2), colour)
            Thing.Kind.DISC -> round(w, h, least / 2, colour)
            Thing.Kind.SIGN -> {
                translate(-least / 2, -least / 2)
                Signs.draw(this, thing.words, least, paint.apply { color = colour })
            }
            Thing.Kind.ACTOR -> {
                // All of it at once: its parts lie one over another
                val layer = if (opacity < 1) saveLayerAlpha(-least, -least, least, least, (255 * opacity).toInt()) else save()
                actor(this, thing.words, state.mood, least, gait, time)
                restoreToCount(layer)
            }
        }
    }

    /** On one line, smaller when it is too long. */
    private fun Canvas.write(text: String, width: Float, size: Float, colour: Int, font: Typeface) {
        letters.typeface = font
        letters.color = colour
        letters.textSize = size
        val long = letters.measureText(text)
        if (long > width) letters.textSize = size * max(0.2f, width.coerceAtLeast(1f) / long)
        drawText(text, 0f, -(letters.ascent() + letters.descent()) / 2, letters)
    }

    companion object {
        /** An instant for what is drawn still: nobody blinks then. */
        const val AWAKE = 1.3f
    }
}

private fun Int.faded(opacity: Float) = if (opacity >= 1) this else ColorUtils.setAlphaComponent(this, (255 * opacity).toInt())

/** A made level on the screen: still, or as its [states] go. Fingers and who cannot see are told where its things are. */
@SuppressLint("ViewConstructor")
open class Stage(context: Context, val board: Board, val inks: Inks) : View(context) {
    /** Its things, drawn back to front, and what they have become. */
    protected var things: List<Thing> = emptyList()
        private set
    private var states: Map<Int, Machine.State> = emptyMap()

    /** What is behind them. */
    protected var decor = ""
    protected val painter = Painter(inks, context)

    /** Whether what is hidden is shown all the same, paler: to who makes it. */
    protected open val showsHidden = false

    /** Pixels in a point, and where the board begins. */
    protected var zoom = 1f
        private set
    private var left = 0f
    private var top = 0f

    private class Pulse(val start: Long, val milliseconds: Long, val sizes: FloatArray)

    private val pulses = mutableMapOf<Int, Pulse>()
    private var shakenAt = -SHAKE_MS

    /** What bars show, which follows what they are. */
    private val shown = mutableMapOf<Int, Double>()
    private var last = 0L

    private val gaits = mutableMapOf<Int, Gait>()
    private var age = Painter.AWAKE

    /** What makes the characters breathe, walk and look around; they stand still without it. */
    protected open val life: Machine? = null

    private fun gait(thing: Thing, state: Machine.State, seconds: Double): Gait {
        val gait = gaits.getOrPut(thing.id) { Gait() }
        val machine = life ?: return gait
        val target = machine.world.finger ?: state.goal?.let { machine.frame(it).middle }
        gait.follow(state, machine.frame(thing.id).middle, thing.isMirrored, target, machine.time, seconds)
        return gait
    }

    fun show(things: List<Thing>, states: Map<Int, Machine.State>) {
        this.things = things
        this.states = states
        invalidate()
    }

    /** As it is when it opens. What goes about is shown in its place. */
    fun show(recipe: Recipe) {
        val still = Machine(recipe.copy(things = recipe.things.map { it.copy(roam = Thing.Roam.NO) }), board.width, board.height)
        shown.clear()
        decor = recipe.decor
        show(recipe.things, still.states)
    }

    fun state(id: Int): Machine.State? = states[id]

    override fun onSizeChanged(w: Int, h: Int, oldW: Int, oldH: Int) {
        zoom = min(w / board.width, h / board.height).toFloat()
        left = (w - board.width.toFloat() * zoom) / 2
        top = (h - board.height.toFloat() * zoom) / 2
    }

    fun toBoard(x: Float, y: Float) = Spot(((x - left) / zoom).toDouble(), ((y - top) / zoom).toDouble())

    /** Where a point of the board is in this view. */
    fun toView(p: Spot): Pair<Float, Float> = (left + p.x * zoom).toFloat() to (top + p.y * zoom).toFloat()

    // What moves without being moved

    /** Grows, or gives way, for an instant. */
    fun beat(id: Int, size: Float, milliseconds: Long) = pulse(id, milliseconds, 1f, size, 1f)

    /** Comes out of nothing, a little too large at first. */
    fun pop(id: Int) = pulse(id, POP_MS, 0.01f, 1.12f, 1f)

    private fun pulse(id: Int, milliseconds: Long, vararg sizes: Float) {
        pulses[id] = Pulse(SystemClock.uptimeMillis(), milliseconds, sizes)
        invalidate()
    }

    /** From side to side, as a mistake is. */
    fun shake() {
        shakenAt = SystemClock.uptimeMillis()
        invalidate()
    }

    private fun size(id: Int, now: Long): Float {
        val pulse = pulses[id] ?: return 1f
        val place = (now - pulse.start).toFloat() / pulse.milliseconds * (pulse.sizes.size - 1)
        if (place >= pulse.sizes.size - 1) {
            pulses -= id
            return 1f
        }
        val step = place.toInt().coerceAtLeast(0)
        return pulse.sizes[step] + (pulse.sizes[step + 1] - pulse.sizes[step]) * (place - step)
    }

    private fun full(id: Int, value: Double, seconds: Double): Double {
        val before = shown[id] ?: value
        // Small steps are a movement already
        return (if (abs(value - before) <= 2.5) value else before + (value - before) * min(1.0, seconds * 18)).also { shown[id] = it }
    }

    /** How far from its place something is seen just now. */
    protected open fun drift(thing: Thing, now: Long): Spot = HERE

    override fun onDraw(canvas: Canvas) {
        val now = SystemClock.uptimeMillis()
        val seconds = (now - last).coerceIn(0, 50) / 1000.0
        last = now
        val shaken = (now - shakenAt).toFloat() / SHAKE_MS
        val aside = if (shaken < 1) SHAKE_WIDE * sin(shaken * 6 * PI).toFloat() * (1 - shaken / 2) else 0f
        canvas.withSave {
            translate(left, top)
            scale(zoom, zoom)
            if (life != null) age += seconds.toFloat()
            drawBackdrop(this)
            drawUnder(this)
            for (thing in things) {
                val state = states[thing.id] ?: continue
                if (state.isHidden && !showsHidden) continue
                withSave {
                    val away = drift(thing, now)
                    translate((state.x / 1000 * board.width + away.x).toFloat() + aside, (state.y / 1000 * board.height + away.y).toFloat())
                    rotate(state.turn.toFloat())
                    val size = size(thing.id, now)
                    scale(if (thing.isMirrored) -size else size, size)
                    painter.draw(this, thing, state, if (thing.kind == Thing.Kind.BAR) full(thing.id, state.value, seconds) else 0.0, if (state.isHidden) HIDDEN else 1f,
                        if (thing.kind == Thing.Kind.ACTOR) gait(thing, state, seconds) else STANDING, age)
                }
            }
            drawOver(this, now)
        }
        if (pulses.isNotEmpty() || shaken < 1) postInvalidateOnAnimation()
    }

    /** As large as the board, or as the view around it. */
    protected open fun drawBackdrop(canvas: Canvas) = drawBackdrop(canvas, board.width.toFloat(), board.height.toFloat())

    protected fun drawBackdrop(canvas: Canvas, width: Float, height: Float) = canvas.withTranslation(board.width.toFloat() / 2, board.height.toFloat() / 2) { painter.backdrop(this, decor, width, height) }

    protected open fun drawUnder(canvas: Canvas) = Unit

    protected open fun drawOver(canvas: Canvas, now: Long) = Unit

    // For who cannot see it

    private var reader: Reader? = null

    /** What is done to a thing by who cannot touch it, and under which name. */
    protected open fun actions(): List<Pair<String, (Int) -> Unit>> = emptyList()

    protected open fun said(thing: Thing, state: Machine.State): String = when (thing.kind) {
        Thing.Kind.BAR -> "${context.words("w_bar")} ${state.value.toInt()} %"
        Thing.Kind.SIGN -> context.words("w_sign_${thing.words}")
        Thing.Kind.ACTOR -> context.words("w_actor_${thing.words}") + ", " + context.words("w_mood_${state.mood.key}").lowercase()
        Thing.Kind.BOX, Thing.Kind.DISC -> context.words("w_${thing.kind.key}")
        else -> painter.text(thing, state)
    }

    /** [activate] is what pressing a thing does. */
    fun tellAloud(activate: (Int) -> Unit) {
        reader = Reader(activate).also { ViewCompat.setAccessibilityDelegate(this, it) }
    }

    fun changedAloud() {
        reader?.invalidateRoot()
    }

    override fun dispatchHoverEvent(event: MotionEvent): Boolean = reader?.dispatchHoverEvent(event) == true || super.dispatchHoverEvent(event)

    private fun place(id: Int): Rect {
        val state = states.getValue(id)
        val turn = state.turn * PI / 180
        // Large enough to be found
        val w = max(MIN_TOLD, abs(state.w * cos(turn)) + abs(state.h * sin(turn)))
        val h = max(MIN_TOLD, abs(state.w * sin(turn)) + abs(state.h * cos(turn)))
        val x = state.x / 1000 * board.width
        val y = state.y / 1000 * board.height
        val (left, top) = toView(Spot(x - w / 2, y - h / 2))
        val (right, bottom) = toView(Spot(x + w / 2, y + h / 2))
        return Rect(left.toInt(), top.toInt(), right.toInt(), bottom.toInt())
    }

    private inner class Reader(private val activate: (Int) -> Unit) : ExploreByTouchHelper(this) {
        private fun seen() = things.filter { states[it.id]?.let { state -> showsHidden || !state.isHidden } == true }

        override fun getVirtualViewAt(x: Float, y: Float): Int = seen().lastOrNull { place(it.id).contains(x.toInt(), y.toInt()) }?.id ?: HOST_ID

        override fun getVisibleVirtualViews(ids: MutableList<Int>) {
            seen().mapTo(ids) { it.id }
        }

        override fun onPopulateNodeForVirtualView(id: Int, node: AccessibilityNodeInfoCompat) {
            val thing = things.firstOrNull { it.id == id }
            val state = states[id]
            @Suppress("DEPRECATION")
            node.setBoundsInParent(if (state == null) Rect(0, 0, 1, 1) else place(id))
            node.contentDescription = if (thing == null || state == null) "" else said(thing, state)
            if (thing?.kind == Thing.Kind.BUTTON) node.className = "android.widget.Button"
            node.addAction(AccessibilityNodeInfoCompat.AccessibilityActionCompat.ACTION_CLICK)
            actions().forEachIndexed { index, (name, _) -> node.addAction(AccessibilityNodeInfoCompat.AccessibilityActionCompat(ACTIONS[index], name)) }
        }

        override fun onPerformActionForVirtualView(id: Int, action: Int, arguments: Bundle?): Boolean {
            if (action == AccessibilityNodeInfoCompat.ACTION_CLICK) activate(id) else actions().getOrNull(ACTIONS.indexOf(action))?.second?.invoke(id) ?: return false
            invalidateVirtualView(id)
            return true
        }
    }

    protected companion object {
        val HERE = Spot(0.0, 0.0)
        private val STANDING = Gait()
        const val HIDDEN = 0.3f
        private const val SHAKE_MS = 280L
        private const val SHAKE_WIDE = 14f
        private const val POP_MS = 240L
        private const val MIN_TOLD = 44.0

        /** Any will do, as long as Android knows them for its own. */
        private val ACTIONS = intArrayOf(R.id.move_left, R.id.move_right, R.id.move_up, R.id.move_down, R.id.make_wider, R.id.make_narrower)
    }
}

/** The colour of a win: it comes out of the bar, or of what won, covers the screen, then closes on what follows. */
@SuppressLint("ViewConstructor")
class Curtain(context: Context, private val colour: Int) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = colour }
    private val box = RectF()
    private var start = 0L
    private var shape: (Canvas.(Float) -> Unit) = { drawColor(colour) }
    private var milliseconds = 0L
    private var end: () -> Unit = {}

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        // Over whatever is asked meanwhile
        elevation = 100f
        outlineProvider = null
    }

    private fun move(milliseconds: Long, end: () -> Unit, shape: Canvas.(Float) -> Unit) {
        this.milliseconds = milliseconds
        this.shape = shape
        this.end = end
        start = 0
        invalidate()
    }

    /** From a bar. */
    fun burst(from: RectF) = move(BURST_MS, {}) { share ->
        val part = share * share
        fun between(a: Float, b: Float) = a + (b - a) * part
        box.set(between(from.left, 0f), between(from.top, 0f), between(from.right, width.toFloat()), between(from.bottom, height.toFloat()))
        val corner = min(from.height() / 2, width / 100f) * (1 - part)
        drawRoundRect(box, corner, corner, paint)
    }

    /** From a point, as a disc wide enough for the furthest corner. */
    fun burst(x: Float, y: Float) = move(BURST_MS, {}) { share ->
        drawCircle(x, y, share * share * kotlin.math.hypot(max(x, width - x), max(y, height - y)), paint)
    }

    /** Closes into a line at this height, a part of the screen. */
    fun close(at: Float, end: () -> Unit) = move(CLOSE_MS, end) { share ->
        val part = 1 - (1 - share) * (1 - share)
        val side = width * 0.07f * part
        drawRect(side, height * at * part, width - side, height * (1 - (1 - at) * part), paint)
    }

    override fun onDraw(canvas: Canvas) {
        val now = SystemClock.uptimeMillis()
        // Counted from the first time it is drawn, which a screen that opens may delay
        if (start == 0L) start = now
        val share = if (milliseconds == 0L) 1f else min(1f, (now - start).toFloat() / milliseconds)
        canvas.shape(share)
        if (share < 1) {
            postInvalidateOnAnimation()
        } else {
            post(end)
            end = {}
        }
    }

    companion object {
        const val BURST_MS = 280L
        private const val CLOSE_MS = 320L
    }
}
