package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Let the game sleep: the bar only fills while nobody is looking at it. It is the quilt of someone in bed, who nods
 * off but keeps an eye on the player. Turning the lamp off is not enough: the screen is still lit.
 *
 * HARDCORE: ten seconds of sleep, no more and no less: the alarm clock asks for them, and tells how many there were.
 */
class GameAsleep : Level() {
    override val whenLeft = WhenLeft.WAITS

    private val scene: Scene by lazy { Scene(this, R.string.scene29, step = ::step, draw = { paint() }, touch = ::touch) }
    private var leftAt = 0L

    /** How many seconds it slept in the HARDCORE mode, once it has. */
    private var slept: Int? = null

    private var isLampOn = true
    private var light = 1f

    /** Seconds left asleep, or wide awake once touched. */
    private var asleep = 0f
    private var startled = 0f

    /** Seconds since it last caught itself nodding off. */
    private var nodding = 0f

    /** How open each eye is, from 0 to 1: the one that watches, and the other. */
    private var watching = 1f
    private var other = 0f

    /** Where it looks, from -1 to 1 both ways. */
    private val gaze = PointF()
    private var finger: PointF? = null

    override val fuse = 60
    private val crayon by lazy { Crayon(scene) }

    private val table get() = -scene.reach + 44
    private val head get() = -scene.reach + 190
    private val quiltStart get() = -scene.reach + 232
    private val quiltEnd get() = scene.reach - 62

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        leftAt = savedInstanceState?.getLong(LEFT_AT) ?: 0
        bar.isInvisible = true
        scene.doOnLayout { bar.translationY = QUILT * scene.unit }
    }

    override fun onStop() {
        super.onStop()
        leftAt = SystemClock.elapsedRealtime()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putLong(LEFT_AT, SystemClock.elapsedRealtime())
    }

    override fun onStart() {
        super.onStart()
        if (leftAt > 0 && slept == null) {
            // Found as it was while nobody looked
            asleep = 1f
            watching = 0f
            other = 0f
            val nap = SystemClock.elapsedRealtime() - leftAt
            leftAt = 0
            if (isHard) {
                val whole = (nap / 1_000).coerceAtMost(99).toInt()
                val isRight = whole in SHORTEST..LONGEST
                slept = if (isRight) 10 else whole
                if (isRight) {
                    // Told once its screen is there again
                    tell(0.2f) { filled = FULL }
                } else {
                    // The time to read how long it was
                    filled = whole.coerceAtMost(9) * FULL / 10
                    tell(1.5f) { fall() }
                }
            } else {
                filled = (nap * FULL / NAP_MS).coerceIn(0, FULL.toLong()).toInt()
            }
        }
    }

    /** What is to be told once it has been looked at for so long: who leaves again before finds it when they come back. */
    private var verdict: (() -> Unit)? = null
    private var untold = 0f

    private fun tell(seconds: Float, verdict: () -> Unit) {
        untold = seconds
        this.verdict = verdict
    }

    private fun touch(action: Int, place: PointF) {
        finger = place.takeIf { action != MotionEvent.ACTION_UP && action != MotionEvent.ACTION_CANCEL }
        if (action != MotionEvent.ACTION_DOWN) return
        if (hypot(place.x - table, place.y - LAMP) < 64) {
            isLampOn = !isLampOn
            play(Sound.PRESS)
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            // For an instant it believes in the night
            asleep = if (isLampOn) 0f else BELIEVING
            if (isLampOn) startled = 0.5f
        } else if (place.y > 20) {
            asleep = 0f
            startled = STARTLED
        }
    }

    private fun step(seconds: Float) {
        untold -= seconds
        if (untold <= 0) verdict?.let { verdict = null; it() }
        light = light.towards(if (isLampOn) 1f else 0f, 14f, seconds)
        asleep = max(0f, asleep - seconds)
        startled = max(0f, startled - seconds)
        nodding = if (asleep > 0 || startled > 0) 0f else (nodding + seconds) % NODDING
        // Heavier and heavier, then it remembers that it is being looked at
        val lid = (1 - nodding / (NODDING - 1.1f)).coerceIn(0f, 1f) * (0.94f + 0.06f * sin(nodding * 5))
        val goal = if (asleep > 0) 0f else if (startled > 0 || nodding > NODDING - 0.9f || nodding < 0.5f) 1f else lid
        watching = watching.towards(goal, if (goal > watching) 16f else 7f, seconds)
        other = other.towards(if (startled > 0) 1f else 0f, 14f, seconds)
        val target = finger
        val (x, y) = if (target == null) 0.1f to -0.1f else (target.x - head) / 200 to (target.y - HEAD) / 120
        gaze.set(gaze.x.towards(x.coerceIn(-1f, 1f), 12f, seconds), gaze.y.towards(y.coerceIn(-1f, 1f), 12f, seconds))
    }

    private val breath get() = sin(scene.time * 2 * PI.toFloat() / 3.6f)

    private fun Canvas.paint() {
        lamp()
        bed()
        sleeper()
        quilt()
        snore()
        if (isHard) crayon.run {
            canvas = this@paint
            tenSeconds(scene.reach * 0.52f, 8f, (slept ?: -1).toFloat())
        }
    }

    private fun Canvas.lamp() = withTranslation(table, 0f) {
        val wood = scene.shade(0.3f)
        if (light > 0.02f) {
            val glow = scene.solid(scene.fill.faded(0.13f * light))
            drawPath(through(-24f, 44f, 24f, 44f, 62f, -30f, -62f, -30f), glow)
            drawPath(through(-34f, 82f, 34f, 82f, 64f, 118f, -64f, 118f), glow)
        }
        // The night table, with its drawer
        drawRoundRect(-44f, 118f, 44f, 126f, 4f, 4f, scene.solid(wood))
        drawRoundRect(-36f, 130f, 36f, 168f, 4f, 4f, scene.solid(wood))
        drawCircle(0f, 149f, 3.5f, scene.solid(scene.ground))
        drawLine(-30f, 166f, -30f, FLOOR - 3, scene.line(wood, 6f))
        drawLine(30f, 166f, 30f, FLOOR - 3, scene.line(wood, 6f))
        drawLine(0f, 84f, 0f, 112f, scene.line(scene.shade(0.6f), 5f))
        drawLine(-13f, 114f, 13f, 114f, scene.line(scene.shade(0.6f), 6f))
        part(scene, through(-22f, 46f, 22f, 46f, 34f, 82f, -34f, 82f), if (light > 0.5f) scene.fill else scene.shade(0.4f))
    }

    private fun Canvas.bed() {
        val wood = scene.shade(0.3f)
        val left = -scene.reach + 118
        val right = scene.reach - 8
        drawRoundRect(left, 20f, left + 16, FLOOR, 8f, 8f, scene.solid(wood))
        drawRoundRect(right - 16, 74f, right, FLOOR, 8f, 8f, scene.solid(wood))
        drawRect(left + 8, 158f, right - 8, 178f, scene.solid(wood))
        drawRoundRect(left + 20, 134f, right - 20, 155f, 8f, 8f, scene.solid(scene.shade(0.6f)))
    }

    private fun Canvas.sleeper() {
        val pillow = from(head - 48, 130f) {
            quadTo(head - 64, 94f, head - 30, 92f)
            quadTo(head + 10, 84f, head + 40, 94f)
            quadTo(head + 64, 102f, head + 54, 130f)
            close()
        }
        part(scene, pillow, scene.shade(0.75f))
        val jump = if (startled > 0) 9 * exp(-5 * (STARTLED - startled)) else 0f
        withRotation(-10 + breath * 1.2f, head, HEAD + 30) {
            withTranslation(head, HEAD - jump) {
                drawCircle(0f, 0f, 41f, scene.solid(scene.ground))
                drawCircle(0f, 0f, 37f, scene.solid(scene.ink))
                eye(-13f, other)
                eye(15f, watching)
                val mouth = 3 + 2.5f * (1 - watching) + max(0f, breath) * 1.5f
                drawOval(1 - mouth, 19 - mouth * 0.7f, 1 + mouth, 19 + mouth * 0.7f, scene.solid(scene.ground))
                cap(jump)
            }
        }
    }

    /** Its lid comes down over it, and leaves a line once shut. */
    private fun Canvas.eye(x: Float, open: Float) {
        if (open < 0.12f) {
            drawPath(from(x - 8, 3f) { quadTo(x, 9f, x + 8, 3f) }, scene.line(scene.ground, 3.2f))
            return
        }
        val top = -7 + 14 * (1 - open)
        withClip(x - 12, top, x + 12, 16f) {
            drawCircle(x, 3f, 9.5f, scene.solid(scene.ground))
            drawCircle(x + gaze.x * 3.5f, 3 + gaze.y * 3.5f, 3.6f, scene.solid(scene.ink))
        }
        drawLine(x - 9, top, x + 9, top, scene.line(scene.ground, 3.2f))
    }

    private fun Canvas.cap(jump: Float) = withTranslation(0f, -jump * 1.4f) {
        val sway = breath * 4
        val cap = from(-34f, -16f) {
            quadTo(-30f, -50f, 6f, -56f)
            quadTo(44f, -66f, 62f + sway, -34f)
            quadTo(42f, -44f, 33f, -18f)
            close()
        }
        part(scene, cap, scene.fill)
        drawLine(-35f, -16f, 35f, -18f, scene.line(scene.ground, 19f))
        drawLine(-35f, -16f, 35f, -18f, scene.line(scene.shade(0.75f), 12f))
        drawCircle(63f + sway, -28f, 13f, scene.solid(scene.ground))
        drawCircle(63f + sway, -28f, 9f, scene.solid(scene.shade(0.75f)))
    }

    /** The bar: it goes up and down with the breath, over a belly and two feet. */
    private fun Canvas.quilt() {
        val (start, end) = quiltStart to quiltEnd
        val wide = end - start
        val swell = breath * 5 * if (startled > 0) 0.2f else 1f
        feet()
        val outline = Path().apply {
            moveTo(start, 152f)
            lineTo(start, 108f)
            cubicTo(start + wide * 0.10f, 84 - swell, start + wide * 0.26f, 78 - swell, start + wide * 0.42f, 96 - swell * 0.5f)
            cubicTo(start + wide * 0.60f, 112f, start + wide * 0.78f, 106f, end - 20, 98f)
            quadTo(end, 98f, end + 2, 118f)
            lineTo(end + 2, 152f)
            quadTo(end - 2, 162f, end - 12, 162f)
            lineTo(start + 10, 162f)
            quadTo(start, 162f, start, 152f)
            close()
        }
        part(scene, outline, scene.track, 0f, 5f)
        withClip(outline) {
            val edge = start + wide * bar.progress / FULL
            if (bar.progress > 0) drawRect(start, 40f, edge, 170f, scene.solid(scene.fill))
            val seam = scene.line(scene.ground.faded(0.55f), 2.4f)
            for (column in 1..PANELS) {
                val x = start + wide * column / PANELS
                drawPath(from(x, 60f) { quadTo(x + 5, 120f, x - 2, 170f) }, seam)
            }
            drawPath(from(start, 134 - swell * 0.3f) { quadTo(start + wide * 0.3f, 120 - swell, end, 134f) }, seam)
        }
        // The sheet, turned down over it
        part(scene, from(start - 8, 100f) {
            quadTo(start + 10, 92 - swell * 0.6f, start + 22, 90 - swell * 0.8f)
            lineTo(start + 20, 160f)
            quadTo(start + 4, 166f, start - 8, 158f)
            close()
        }, scene.ink, 4f, 3f)
    }

    private fun Canvas.feet() {
        for (foot in 0..1) {
            val x = quiltEnd - 26 + foot * 20
            withRotation(sin(scene.time * 2.2f + foot * 1.9f) * 7 + foot * 8, x, 120f) {
                val sole = from(x - 9, 120f) {
                    cubicTo(x - 13, 92f, x - 10, 70f, x + 2, 70f)
                    cubicTo(x + 13, 70f, x + 12, 96f, x + 11, 120f)
                    close()
                }
                part(scene, sole, if (foot == 0) scene.shade(0.75f) else scene.ink)
            }
        }
    }

    /** As soon as its eye shuts. */
    private fun Canvas.snore() {
        val deep = 1 - watching / 0.45f
        if (deep <= 0) return
        for (letter in 0 until 3) {
            val gone = (scene.time / 2.1f + letter / 3f) % 1
            val seen = min(1f, gone * 5) * (1 - gone) * min(1f, deep * 2)
            val writing = scene.lettering(scene.fill.faded(seen), 20 + 20 * gone)
            drawText("z", head + 74 + gone * 46 + sin(gone * 7) * 6, 52 - gone * 74, writing)
        }
    }

    private companion object {
        const val LEFT_AT = "leftAt"

        /**
         * What a nap of ten seconds may last in the HARDCORE mode, counted in one's head: unlocking the phone, which takes
         * a few seconds, is part of it.
         */
        const val SHORTEST = 8
        const val LONGEST = 17
        const val NAP_MS = 5_000L

        /** From the place of a bar, down to the middle of the quilt, the head, the lamp and the floor. */
        const val QUILT = 128f
        const val HEAD = 72f
        const val LAMP = 84f
        const val FLOOR = 200f
        const val PANELS = 10

        const val NODDING = 6.5f
        const val STARTLED = 1.1f
        const val BELIEVING = 2.2f
    }
}
