package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tanh
import kotlin.random.Random

/**
 * In a museum, pieces hang at several depths. From a single angle, never the same, they make a bar: find it, and hold it.
 * A visitor leans along, and would like to understand.
 *
 * HARDCORE: the work turns by itself: the right angle goes round, and is to be followed for longer.
 */
class FloatingPieces : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    /** How near each piece is: the nearer, the more it moves. */
    internal class Piece(val depth: Float, var pushed: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene80, step = ::step, draw = { paint() }, touch = ::touch) }
    private val pieces = DEPTHS.map(::Piece)
    private var finger: PointF? = null

    private val gravity = FloatArray(3)
    private var readings = 0
    private var rotation: Int? = null

    /** In degrees, sideways then forwards: how the phone was held at first, how it is now, and how far to tilt it. */
    private var atFirst = PointF()
    private val angle = PointF()
    private val goal = PointF(Random.nextInt(10, 14) * side(), Random.nextInt(7, 11) * side())

    /** How far it has turned, in the hard version, in radians. */
    private var turned = 0f
    private val turns = side()
    private val right get() = if (!isHard) goal else hypot(goal.x, goal.y).let { far -> atan2(goal.y, goal.x).let { PointF(far * cos(it + turned), far * sin(it + turned)) } }

    /** What is left to tilt, for a hand that cannot see. */
    @VisibleForTesting
    internal val left get() = away()

    /** How warm the visitor is, from 0 to 1, and how far they lean. */
    private var hope = 0f
    private var lean = 0f
    override val fuse = 45

    private var searched = 0f
    private var held = 0f
    private var isAligned = false

    /** 1 once the pieces have locked together. */
    private var locked = 0f

    private fun side() = if (Random.nextBoolean()) 1f else -1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        scene.doOnLayout { bar.translationY = MIDDLE * scene.unit }
    }

    /** Picked up again, the phone is held in another way. */
    override fun onResume() {
        super.onResume()
        readings = 0
    }

    override fun onSensorChanged(event: SensorEvent) {
        // The first readings may come before the screen has turned to landscape
        val turn = window.decorView.display?.rotation
        if (turn != rotation) {
            rotation = turn
            readings = 0
        }
        val (x, y) = event.onScreen(this)
        val kept = if (readings++ == 0) 0f else SMOOTHING
        floatArrayOf(x, y, event.values[2]).forEachIndexed { i, pull -> gravity[i] = gravity[i] * kept + pull * (1 - kept) }
        val (right, up, out) = gravity
        val weight = sqrt(right * right + up * up + out * out).coerceAtLeast(0.01f)
        angle.set(degrees(asin(right / weight)), degrees(atan2(up, out)))
        if (readings == SETTLED) {
            atFirst.set(angle)
        } else if (readings > SETTLED) {
            // Taken off a table or turned over, it starts again from there
            val x = angle.x - atFirst.x
            val y = (angle.y - atFirst.y + 540) % 360 - 180
            val far = hypot(x, y)
            if (far > FURTHEST) atFirst.offset(x * (1 - FURTHEST / far), y * (1 - FURTHEST / far))
        }
    }

    private fun degrees(radians: Float) = Math.toDegrees(radians.toDouble()).toFloat()

    /** How far the eye is from the right place, in degrees. */
    private fun away() = right.let { goal ->
        if (readings < SETTLED) PointF(-goal.x, -goal.y) else PointF(angle.x - atFirst.x - goal.x, (angle.y - atFirst.y + 540) % 360 - 180 - goal.y)
    }

    private fun touch(action: Int, finger: PointF) {
        this.finger = if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) null else PointF(finger.x, finger.y)
    }

    private fun step(seconds: Float) {
        searched += seconds
        if (isHard && filled < FULL) turned += turns * TURNING * seconds
        val left = away()
        val away = hypot(left.x, left.y)
        // A hand that shakes ends up being forgiven more
        val enough = if (searched > PATIENCE_SECONDS) 6f else 4f
        isAligned = away < enough + if (isAligned) SLACK else 0f
        locked = locked.towards(if (isAligned) 1f else 0f, 9f, seconds)
        held = if (isAligned) held + seconds else (held - seconds * 3).coerceAtLeast(0f)
        pieces.forEachIndexed { i, piece ->
            val (x, y) = place(i, piece)
            val isPushed = finger?.let { abs(it.x - x) < WIDTH / 2 + 12 && abs(it.y - y) < 44 } == true
            piece.pushed = piece.pushed.towards(if (isPushed) 1f else 0f, 8f, seconds)
        }
        hope = hope.towards((1 - away / 24).coerceIn(0f, 1f), 6f, seconds)
        lean = lean.towards((left.x * 1.1f).coerceIn(-17f, 17f) * (1 - locked), 6f, seconds)
        // Warmer and warmer; the last part is for who holds still
        val warmth = (1 - away / COLD).coerceIn(0f, 1f) * WARM
        val hold = hard(HOLD_SECONDS, HOLD_HARD_SECONDS)
        filled = if (held >= hold) FULL else (warmth + (FULL - 1 - warmth) * (held / hold)).toInt().coerceAtMost(FULL - 1)
    }

    /** Where a piece is seen. However far the phone is tilted, it stays on the screen. */
    private fun place(index: Int, piece: Piece): Pair<Float, Float> {
        val away = away()
        val near = piece.depth * PARALLAX * (1 - locked)
        return (index - 2.5f) * WIDTH + WIDEST * tanh(away.x * near / WIDEST) to MIDDLE + HIGHEST * tanh(away.y * near / HIGHEST)
    }

    private fun Canvas.paint() {
        gallery(scene, hope, away())
        for ((index, piece) in pieces.withIndex()) {
            val (x, y) = place(index, piece)
            // The nearer, the thicker the thread it hangs from
            val thread = scene.line(scene.ink.faded(0.16f + 0.14f * piece.depth), 1.2f + piece.depth)
            drawLine(x + (index - 2.5f) * 4 * (1 - locked), scene.edges.top, x, y - THICKNESS / 2, thread)
        }
        for ((index, piece) in pieces.withIndex().sortedBy { it.value.depth }) {
            val (x, y) = place(index, piece)
            val relief = (1 - locked) * (piece.depth - 0.9f) * 0.7f
            val size = (1 + relief) * (1 - 0.4f * piece.pushed)
            withTranslation(x, y) {
                scale(size, size)
                piece(index, piece)
            }
        }
        withTranslation(-scene.reach * 0.87f, GALLERY_FLOOR + 22) { visitor(scene, lean, hope, filled == FULL) }
    }

    /** What is far is dimmer; the ends of the bar are round, its other pieces are cut straight. */
    private fun Canvas.piece(index: Int, piece: Piece) {
        val dimmed = (0.45f + 0.4f * piece.depth) * (1 - locked) + locked
        val round = THICKNESS / 2
        val left = -WIDTH / 2
        val right = WIDTH / 2 + locked
        // A thin blank tells apart the pieces that overlap
        if (locked < 0.9f) drawRect(left - 3, -round - 3, right + 3, round + 3, scene.solid(scene.ground))
        val paint = scene.solid(ColorUtils.blendARGB(scene.ground, scene.fill, dimmed.coerceAtMost(1f)))
        if (index == 0 || index == pieces.lastIndex) {
            drawRoundRect(left, -round, right, round, round, round, paint)
            if (index == 0) drawRect(0f, -round, right, round, paint) else drawRect(left, -round, 0f, round, paint)
        } else {
            drawRect(left, -round, right, round, paint)
        }
    }

    private companion object {
        val DEPTHS = listOf(1.45f, 0.35f, 1.1f, 0.5f, 1.3f, 0.7f)
        const val WIDTH = 84f
        const val THICKNESS = 24f
        const val MIDDLE = 62f
        const val WIDEST = 190f
        const val HIGHEST = 66f

        /** Units the nearest pieces move by, for each degree. */
        const val PARALLAX = 7f
        const val SMOOTHING = 0.85f
        const val SETTLED = 12

        /** In degrees: from where it is cold, how far the phone may go from how it was first held, and what a hand that trembles is forgiven. */
        const val COLD = 15
        const val FURTHEST = 32f
        const val SLACK = 1f
        const val WARM = 75
        const val PATIENCE_SECONDS = 20
        const val HOLD_SECONDS = 0.8f

        /** In the hard version: how long to hold it, and how fast it turns, in radians per second. */
        const val HOLD_HARD_SECONDS = 1.6f
        const val TURNING = 0.2f
    }
}
