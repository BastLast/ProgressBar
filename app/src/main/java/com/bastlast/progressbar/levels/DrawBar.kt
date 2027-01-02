package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.min

/**
 * Somebody wiped the bar off the board: only the ink of its two ends is left, and an old felt pen, empty. It drinks at
 * either of them, and only there; but what it drinks never takes it to the other end: it goes pale, squeaks and stops on
 * the way. What is drawn stays, and there is as much ink at the other end: the two halves are to meet.
 *
 * The ink is for a length: a doodle goes nowhere. Starting again from an end draws its half again, and a tap on the
 * eraser wipes both.
 *
 * HARDCORE: magnets stick out from above and from below, and the stroke must not touch them. It has to wind between
 * them, and close by: who goes too wide runs dry before the halves can meet. See DrawBarHard.
 */
class DrawBar : Level() {
    /** A point of a stroke, and how much ink it took to get there. */
    private class Mark(val x: Float, val y: Float, val used: Float)

    /** The board, and the pen before all the rest, the number too. */
    private val background by lazy { Scene(this, R.string.scene51, behind = true, draw = { paint() }).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO } }
    private val scene: Scene by lazy { Scene(this, R.string.scene51, step = ::step, draw = { pen.draw(this) }, touch = ::touch) }
    private val board by lazy { Board(background, end, isBare = isHard) }
    private val pen by lazy { FeltPen(scene) }
    private val halves = listOf(mutableListOf<Mark>(), mutableListOf<Mark>())

    private val magnets by lazy { if (isHard) Magnets(scene, end) else null }
    override val fuse = 30

    /** How much ink each end shows: it takes some time to gather again. */
    private val blots = floatArrayOf(1f, 1f)

    /** The half being drawn, and where the finger is as long as it is down. */
    private var half: Int? = null
    private var finger: PointF? = null

    /** What a dry pen leaves, which does not last, and how far it went since it last squeaked. */
    private val scratch = mutableListOf<PointF>()
    private var scratched = 0f
    private var sinceSqueak = 0f

    /** Seconds since the eraser was touched, and since the two halves met. */
    private var wiped = LONG_AGO
    private var joined = -1f
    private val straight get() = (joined / STRAIGHTENING_SECONDS).coerceIn(0f, 1f).let { it * it * (3 - 2 * it) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        background
        scene
        bar.isInvisible = true
    }

    private val end get() = scene.reach - scene.dp(8)

    /** What the pen drinks at once: always less than the way, always more than its half. */
    @VisibleForTesting
    internal val length get() = INK * 2 * end

    private fun touch(action: Int, finger: PointF) {
        if (joined >= 0) return
        when (action) {
            MotionEvent.ACTION_DOWN -> start(finger)
            MotionEvent.ACTION_MOVE -> this.finger?.let {
                if (half == null) scrape(finger) else draw(finger)
                it.set(finger.x, finger.y)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                half = null
                this.finger = null
                pen.ink = 0f
            }
        }
    }

    private fun start(finger: PointF) {
        if (finger.y > TRAY - 50 && abs(finger.x - ERASER) < 46) {
            wiped = 0f
            return
        }
        this.finger = PointF(finger.x, finger.y)
        scratch.clear()
        val side = (0..1).firstOrNull { hypot(finger.x - (it * 2 - 1) * end, finger.y) < scene.dp(48) }
        if (side == null) {
            sinceSqueak = SQUEAK
            return
        }
        half = side
        halves[side].clear()
        halves[side] += Mark((side * 2 - 1) * end, 0f, 0f)
        blots[side] = 0.25f
        pen.ink = 1f
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        count()
    }

    /** Towards the finger, by small steps: the ink may run out between two of its places, or the halves meet. */
    private fun draw(finger: PointF) {
        val side = half ?: return
        val mine = halves[side]
        while (true) {
            val last = mine.last()
            val far = hypot(finger.x - last.x, finger.y - last.y)
            if (far < STEP) break
            mine += Mark(last.x + (finger.x - last.x) / far * STEP, last.y + (finger.y - last.y) / far * STEP, last.used + STEP)
            pen.ink = 1 - mine.last().used / length
            if (magnets?.stops(mine.last().x, mine.last().y) == true) {
                half = null
                fall()
                break
            }
            if (meets(mine.last(), halves[1 - side])) {
                half = null
                joined = 0f
                pen.isGlad = true
                scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                break
            }
            if (pen.ink <= 0) {
                half = null
                sinceSqueak = SQUEAK
                scrape(finger)
                break
            }
        }
        count()
    }

    private fun meets(tip: Mark, other: List<Mark>) = other.size > 1 && other.any { hypot(it.x - tip.x, it.y - tip.y) < MEETING }

    /** How much of the way is covered, from both ends; the rest is for when they meet. */
    private fun count() {
        val covered = halves.sumOf { half -> if (half.isEmpty()) 0.0 else half.maxOf { abs(it.x - half[0].x) }.toDouble() }
        filled = (covered / (2 * end) * FULL).toInt().coerceAtMost(FULL - 5)
    }

    private fun scrape(finger: PointF) {
        val last = scratch.lastOrNull() ?: finger
        sinceSqueak += hypot(finger.x - last.x, finger.y - last.y)
        scratch += PointF(finger.x, finger.y)
        scratched = 0f
        if (sinceSqueak > SQUEAK && scratch.size > 1) {
            sinceSqueak = 0f
            play(Sound.PEEL, 1.9f, 0.5f)
            pen.squeak()
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
    }

    private fun step(seconds: Float) {
        for (side in 0..1) if (half != side) blots[side] = min(1f, blots[side] + seconds * 1.2f)
        scratched += seconds
        wiped += seconds
        if (wiped > WIPING_SECONDS && wiped - seconds <= WIPING_SECONDS) {
            halves.forEach { it.clear() }
            count()
        }
        pen.live(seconds, finger, half, end)
        if (joined >= 0) {
            joined += seconds
            if (straight == 1f) filled = FULL
        }
    }

    private fun Canvas.paint() {
        board.draw(this, if (wiped < WIPING_SECONDS) wiped / WIPING_SECONDS else 0f)
        for (side in 0..1) blot(scene, (side * 2 - 1) * end, blots[side], side, 1 - straight)
        halves.forEach { stroke(it) }
        magnets?.draw(this)
        if (scratch.size > 1 && scratched < SCRATCH_SECONDS) {
            path.rewind()
            scratch.forEachIndexed { index, it -> if (index == 0) path.moveTo(it.x, it.y) else path.lineTo(it.x, it.y) }
            drawPath(path, scene.line(scene.shade(0.3f).faded(1 - scratched / SCRATCH_SECONDS), 3f))
        }
    }

    private val path = Path()

    /** Thick and bright, then thinner and paler as the pen runs dry; straight and whole once it is the bar. */
    private fun Canvas.stroke(marks: List<Mark>) {
        if (marks.size < 2) return
        val thick = scene.dp(16)
        val left = if (wiped < WIPING_SECONDS) 1 - wiped / WIPING_SECONDS else 1f
        fun y(mark: Mark) = mark.y * (1 - straight)
        fun x(mark: Mark) = mark.x + (mark.x.coerceIn(-end, end) - mark.x) * straight
        // The pale end first, so that the rest is over it
        for (index in marks.lastIndex downTo 1) {
            if (marks[index].used <= length * DRYING) break
            val dry = ((marks[index].used / length - DRYING) / (1 - DRYING)).coerceIn(0f, 1f) * (1 - straight)
            val colour = ColorUtils.blendARGB(scene.fill, scene.shade(0.06f), dry * 0.72f).faded(left)
            drawLine(x(marks[index - 1]), y(marks[index - 1]), x(marks[index]), y(marks[index]), scene.line(colour, thick * (1 - 0.6f * dry)))
        }
        path.rewind()
        path.moveTo(x(marks[0]), y(marks[0]))
        for (mark in marks) if (mark.used <= length * DRYING) path.lineTo(x(mark), y(mark))
        drawPath(path, scene.line(scene.fill.faded(left), thick))
    }

    private companion object {
        /** The share of the way that the pen can draw at once. */
        const val INK = 0.6f

        /** From where on its stroke goes pale. */
        const val DRYING = 0.6f
        const val STEP = 4f

        /** How near the other half the pen has to come. */
        const val MEETING = 22f

        /** How far a dry pen goes without a squeak. */
        const val SQUEAK = 110f
        const val SCRATCH_SECONDS = 0.7f
        const val WIPING_SECONDS = 0.35f
        const val STRAIGHTENING_SECONDS = 0.3f
        const val LONG_AGO = 99f
    }
}
