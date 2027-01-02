package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.graphics.RadialGradient
import android.graphics.Shader
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.acos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * Someone unlocked this level with greasy fingers: draw the pattern again, along the mark they left. As on a real
 * screen, it is only seen when the light catches it: the phone has to be tilted a little, any way, from how it was
 * held when the level opened. Where nothing can be felt, the light passes by itself. Their fries are still there.
 *
 * HARDCORE: the mark is wiped off for good once it has been well lit for four seconds. A wrong pattern is a fall.
 */
class GreasyPattern : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene93, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    override val fuse = 50

    /** How long the mark has been well lit. */
    private var seen = 0f
    private var pattern = 0

    /** The dots gone through, and the finger that draws. */
    private val drawn = mutableListOf<Int>()
    private var finger: PointF? = null
    private var trembling = 0f

    /** Where the sky is for the phone, without what the hand adds, then where it was when the level opened. */
    private var up: FloatArray? = null
    private var rest: FloatArray? = null

    /** Seconds since the level is on screen. */
    private var awake = 0f

    /** How far the phone is tilted from there, in degrees. */
    private var tilt = 0f

    /** How much of the light a whole mark sends back, from 0 to 1, and what is left of this one. */
    private val light get() = smooth((tilt - DARK) / (BRIGHT - DARK)) * smooth((TOO_FAR - tilt) / (TOO_FAR - DAZZLED))

    @VisibleForTesting
    internal val gleam get() = hard(1f, ((MEMORY - seen) * 1.5f).coerceIn(0f, 1f)) * light

    @VisibleForTesting
    internal val path get() = PATTERNS[pattern].map(Char::digitToInt)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pattern = savedInstanceState?.getInt(PATTERN) ?: Random.nextInt(PATTERNS.size)
        scene.doOnLayout {
            bar.translationY = BAR_Y * scene.unit
            number.translationX = bar.left.toFloat() - number.left
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(PATTERN, pattern)
    }

    /** Held another way, perhaps, after a pause. */
    override fun onResume() {
        super.onResume()
        forget()
    }

    @VisibleForTesting
    internal fun forget() {
        up = null
        rest = null
        awake = 0f
    }

    override fun onSensorChanged(event: SensorEvent) = feel(event.values.clone())

    @VisibleForTesting
    internal fun feel(now: FloatArray) {
        up = up?.also { for (axis in 0..2) it[axis] += (now[axis] - it[axis]) * CALM } ?: now
    }

    private fun touch(action: Int, at: PointF) {
        if (opened > 0) return
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                drawn.clear()
                finger = PointF(at.x, at.y)
                goThrough(at.x, at.y)
            }
            MotionEvent.ACTION_MOVE -> finger?.let {
                // A fast finger is only seen here and there
                val steps = (hypot(at.x - it.x, at.y - it.y) / 10).toInt() + 1
                for (step in 1..steps) {
                    goThrough(it.x + (at.x - it.x) * step / steps, it.y + (at.y - it.y) * step / steps)
                }
                it.set(at)
            }
            MotionEvent.ACTION_UP -> letGo()
            MotionEvent.ACTION_CANCEL -> {
                finger = null
                drawn.clear()
            }
        }
    }

    private fun goThrough(x: Float, y: Float) {
        val dot = (0..8).firstOrNull { hypot(dotX(it) - x, dotY(it) - y) < REACH } ?: return
        if (dot !in drawn) {
            drawn += dot
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
    }

    /** Seconds since the right pattern was drawn, which is seen for an instant. */
    private var opened = 0f

    private fun letGo() {
        finger = null
        if (drawn == path || drawn == path.reversed()) {
            play(Sound.CLICK)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            isSettled = true
            opened = 0.001f
            return
        }
        if (drawn.size > 1) {
            trembling = 1f
            if (isHard) fall() else shake()
        }
        drawn.clear()
    }

    private fun step(seconds: Float) {
        trembling = (trembling - seconds * 2.5f).coerceAtLeast(0f)
        awake += seconds
        if (opened > 0) opened += seconds
        if (opened > OPENS_SECONDS) filled = FULL
        if (light > 0.5f) seen += seconds
        val up = up
        if (up == null) {
            tilt = (awake % SWEEP_SECONDS - SWEEP_AFTER) * SWEEP_SPEED
            return
        }
        val held = rest.takeIf { awake > SETTLED_SECONDS } ?: up.clone().also { rest = it }
        tilt = tilt.towards(angle(up, held), 12f, seconds)
    }

    private fun angle(a: FloatArray, b: FloatArray): Float {
        fun dot(a: FloatArray, b: FloatArray) = a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
        val length = sqrt(dot(a, a) * dot(b, b))
        // Falling, a phone has no up
        return if (length < 1f) 0f else Math.toDegrees(acos((dot(a, b) / length).coerceIn(-1f, 1f)).toDouble()).toFloat()
    }

    private fun Canvas.paint() {
        crayon.run {
            canvas = this@paint
            val isOpen = if (opened > 0) 1f else 0f
            crumbs(FRIES, TABLE)
            fries(FRIES, TABLE, trembling, isOpen)
            lockedPhone(dotX(4), dotY(4), 150f, 150f, isOpen)
        }
        smear()
        val shaken = sin(trembling * 40) * trembling * 7
        for (dot in 0..8) {
            drawCircle(dotX(dot) + shaken, dotY(dot), if (dot in drawn) 13f + 5 * sin((opened / OPENS_SECONDS).coerceAtMost(1f) * PI.toFloat()) else 9f, scene.solid(if (dot in drawn) scene.fill else scene.ink))
        }
        if (drawn.isNotEmpty()) {
            val line = Path().apply {
                drawn.forEachIndexed { index, dot -> if (index == 0) moveTo(dotX(dot), dotY(dot)) else lineTo(dotX(dot), dotY(dot)) }
                finger?.let { lineTo(it.x, it.y) }
            }
            drawPath(line, scene.line(scene.fill, 8f))
        }
    }

    private fun Canvas.smear() {
        if (gleam <= 0) {
            return
        }
        val trail = Path().apply {
            path.forEachIndexed { index, dot -> if (index == 0) moveTo(dotX(dot), dotY(dot)) else lineTo(dotX(dot), dotY(dot)) }
        }
        // The reflection slides along the mark with the tilt, and is halfway when the light is at its best
        val at = FloatArray(2)
        PathMeasure(trail, false).run { getPosTan(length * ((tilt - DARK) / (TOO_FAR - DARK)).coerceIn(0f, 1f), at, null) }
        fun light(share: Float) = RadialGradient(
            at[0], at[1], SHINE, scene.ink.faded(gleam * share), scene.ink.faded(gleam * share * 0.45f), Shader.TileMode.CLAMP
        )
        // Fading towards its edges, as grease does
        val grease = light(0.16f)
        for (width in listOf(46f, 41f, 36f, 31f, 26f, 21f)) {
            drawPath(trail, scene.line(scene.ink, width).apply { shader = grease })
        }
        val ridges = light(0.9f)
        for ((end, turn) in listOf(path.first() to -18f, path.last() to 14f)) {
            print(dotX(end), dotY(end), turn, ridges)
        }
    }

    /** A fingerprint, with its ridges. */
    private fun Canvas.print(x: Float, y: Float, turn: Float, light: Shader) = withRotation(turn, x, y) {
        for (ridge in 1..4) {
            val wide = ridge * 6.5f
            val high = ridge * 8.5f
            val paint = scene.line(scene.ink, 2.5f).apply { shader = light }
            drawArc(x - wide, y - high, x + wide, y + high, 150f, 240f, false, paint)
            if (ridge > 1) drawArc(x - wide, y - high, x + wide, y + high, 50f, 70f, false, paint)
        }
    }

    internal companion object {
        const val OPENS_SECONDS = 0.35f

        /** Six dots each, every one next to the one before. */
        val PATTERNS = listOf("012467", "210345", "048763", "630148", "134576", "254367", "852146", "034125", "741036", "678540")

        /** How long the mark lasts under the light in the HARDCORE mode, in seconds. */
        private const val MEMORY = 4f
        private const val PATTERN = "pattern"

        /** Where the fries are, and the table they are on. */
        private const val FRIES = 242f
        private const val TABLE = 160f
        private const val BAR_Y = 178f

        /** In degrees: from where the light catches the mark, where it is at its best, and where it is lost again. */
        private const val DARK = 6f
        private const val BRIGHT = 20f
        private const val DAZZLED = 32f
        private const val TOO_FAR = 46f
        private const val SHINE = 150f

        /** The share of each new measure, and how long the phone is given to be held still. */
        private const val CALM = 0.15f
        private const val SETTLED_SECONDS = 0.4f

        /** Without a sensor, the light passes this often, after a while, by so many degrees a second. */
        private const val SWEEP_SECONDS = 5f
        private const val SWEEP_AFTER = 2f
        private const val SWEEP_SPEED = 18f
        private const val REACH = 34f
        private const val APART = 104f

        private fun smooth(share: Float) = share.coerceIn(0f, 1f).let { it * it * (3 - 2 * it) }

        fun dotX(dot: Int) = -40 + (dot % 3 - 1) * APART

        fun dotY(dot: Int) = 4 + (dot / 3 - 1) * APART
    }
}
