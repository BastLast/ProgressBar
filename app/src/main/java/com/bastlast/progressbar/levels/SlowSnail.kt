package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * A snail crosses the bar, if it is not rushed: pulled too fast, it hides in its shell until left in peace. In the hard
 * version it is slower still, and must never have to hide: a bird comes now and then, and nothing may move then.
 */
class SlowSnail : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene57, step = ::step, draw = { paint() }, touch = ::touch) }

    override val fuse = 50

    /** Seconds before the bird is over it again; less than 0, it is. */
    @VisibleForTesting
    internal val safeFor get() = CYCLE - STAYS - scene.time % CYCLE
    /** Speeds are in lengths of the bar, which goes a little further than the snail. */
    private val bars get() = 2 * scene.reach / length
    private val tooFast get() = hard(TOO_FAST, HARD_TOO_FAST) * bars
    private val fastest get() = hard(FASTEST, HARD_FASTEST) * bars

    /** How far it is, from 0 to 1, as is the finger, whose speed is in bars per second. */
    private var way = 0f
    private var finger: Float? = null
    private var last = 0f
    private var grip = 0f
    private var speed = 0f
    private var measured = 0L

    /** Whether the finger has just taken the snail: its first move is a jump, which counts for nothing. */
    private var isFresh = false

    /** The speed of the finger by its own clock, for the hard version: a phone that hiccups must not cost a fall. */
    private var ownSpeed = 0f
    private var moved = 0f
    private var movedAt = 0L

    /** Seconds before it dares to come out; how far it is out of its shell, and its horns out of its head. */
    private var afraid = 0f
    private var out = 1f
    private var horns = 0.6f
    private var pace = 0f

    private val length get() = 2 * (scene.reach - MARGIN)
    private val x get() = -scene.reach + MARGIN + way * length

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        // Lower than usual: the snail passes under the number
        scene.doOnLayout { bar.translationY = BAR_Y * scene.unit }
    }

    private fun touch(action: Int, finger: PointF) {
        val at = finger.x / length
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.x - x) < 80 && finger.y > BAR_Y - 105 && finger.y < BAR_Y + 45) {
                this.finger = at
                last = at
                grip = at - way
                speed = 0f
                ownSpeed = 0f
                isFresh = true
                moved = at
                movedAt = scene.touchedAt
            }
            MotionEvent.ACTION_MOVE -> if (this.finger != null) {
                this.finger = at
                if (isFresh) {
                    isFresh = false
                    last = at
                    grip = at - way
                    moved = at
                    movedAt = scene.touchedAt
                }
                val lasted = scene.touchedAt - movedAt
                if (lasted >= MEASURED_MS) {
                    ownSpeed = (at - moved) * 1_000 / lasted
                    moved = at
                    movedAt = scene.touchedAt
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> this.finger = null
        }
    }

    private fun step(seconds: Float) {
        val finger = finger
        // By the clock: the steps of the drawing are cut short on a slow phone, which is not the finger's fault
        val now = SystemClock.uptimeMillis()
        val elapsed = ((now - measured) / 1000f).coerceAtLeast(0.001f)
        measured = now
        speed = speed.towards(if (finger == null) 0f else (finger - last) / elapsed, 9f, elapsed)
        last = finger ?: last
        if (isHard) speed = if (finger == null || now - movedAt > 3 * MEASURED_MS) 0f else ownSpeed
        if (speed > tooFast) {
            if (isHard) fall() else if (afraid == 0f) shake()
            afraid = FEAR_SECONDS
        }
        if (isHard && safeFor < 0 && abs(speed) > STILL) {
            afraid = FEAR_SECONDS
            fall()
        }
        afraid = (afraid - seconds).coerceAtLeast(0f)
        out = out.towards(if (afraid > 0) 0f else 1f, if (afraid > 0) 22f else 5f, seconds)
        horns = horns.towards(if (finger == null) 0.6f else 1.15f - abs(speed) / tooFast, 10f, seconds)

        var step = 0f
        if (finger != null) {
            // It catches up at its own pace with a finger gone ahead, and never goes back
            grip = grip.coerceAtMost(finger - way)
            if (afraid > 0 || out < 0.8f) {
                grip = finger - way
            } else {
                step = min(finger - grip - way, fastest * seconds)
            }
        }
        way = (way + step).coerceIn(0f, 1f)
        pace = pace.towards(step / seconds.coerceAtLeast(0.001f) / fastest, 8f, seconds)
        filled = if (way > 0.995f) FULL else (way * FULL).toInt().coerceAtMost(FULL - 1)
    }

    private fun Canvas.paint() {
        if (isHard) bird()
        snail()
    }

    /** It comes from the right, stays over the snail, and goes on. */
    private fun Canvas.bird() {
        val near = (1 - safeFor / COMES).coerceIn(0f, 1f)
        val gone = ((-safeFor - STAYS + LEAVES) / LEAVES).coerceIn(0f, 1f)
        if (near == 0f || gone == 1f) return
        val far = (1 - near) * 420 - gone * 420
        drawOval(x + far - 62, BAR_Y - scene.dp(8) - 4, x + far + 62, BAR_Y - scene.dp(8) + 9, scene.solid(scene.ink.faded(0.3f * (1 - abs(far) / 420))))
        withTranslation(x + far, -22 - abs(far) * 0.16f) {
            val flap = sin(scene.time * if (safeFor < 0) 7f else 13f) * 16
            for (side in listOf(-1, 1)) part(Path().apply {
                moveTo(side * 6f, -4f)
                quadTo(side * 34f, -26f + flap, side * 74f, -6f + flap)
                quadTo(side * 40f, flap * 0.5f, side * 8f, 9f)
                close()
            }, scene.shade(0.4f))
            part(Path().apply { addOval(-13f, -12f, 13f, 20f, Path.Direction.CW) }, scene.shade(0.55f))
            for (side in listOf(-1, 1)) {
                drawCircle(side * 6f, 6f, 5f, scene.solid(scene.ink))
                drawCircle(side * 6f, 8f, 2.4f, scene.solid(scene.ground))
            }
            part(Path().apply { moveTo(-5f, 13f); lineTo(5f, 13f); lineTo(0f, 24f); close() }, scene.fill)
        }
    }

    private fun Canvas.snail() = withTranslation(x, BAR_Y - scene.dp(8) + 1) {
        withScale(SIZE, SIZE) {
            // A wave goes through its foot as it crawls
            val crawl = sin(way * 130) * pace
            if (out > 0.04f) {
                withScale(out * (1 + crawl * 0.05f), 0.5f + out / 2) { body(crawl) }
            }
            withTranslation(-6f - crawl * 1.5f, (1 - out) * 5) {
                val shiver = if (afraid > 0) sin(scene.time * 70) * 0.9f else 0f
                withTranslation(shiver) { withRotation(crawl * 3 + (1 - out) * -9) { shell() } }
            }
            if (afraid > 0 && out < 0.3f) eyesInTheDark()
        }
    }

    /** Every part has a thin blank around it, which tells them apart in one ink. */
    private fun Canvas.part(path: Path, colour: Int) {
        drawPath(path, scene.line(scene.ground, 7f))
        drawPath(path, scene.solid(colour))
    }

    private fun Canvas.body(crawl: Float) {
        val nod = sin(scene.time * 1.6f) * 1.2f + crawl * 1.5f
        // The far horn, behind the head
        horn(39f, -31f + nod, 7f, -21f, 0.6f)
        part(Path().apply {
            moveTo(-50f, 0f)
            cubicTo(-38f, -9f, -26f, -13f, -8f, -13f)
            cubicTo(12f, -13f, 21f, -13f, 25f, -24f + nod)
            cubicTo(28f, -36f + nod, 48f, -38f + nod, 51f, -25f + nod)
            cubicTo(54f, -12f + nod, 44f, -6f, 42f, 0f)
            close()
        }, scene.ink)
        horn(44f, -31f + nod, 13f, -19f, 1f)
        // Feelers, cheek and smile
        drawLine(50f, -20f + nod, 50f + 6 * horns.coerceIn(0f, 1f), -18f + nod, scene.line(scene.ink, 3.5f))
        drawArc(37f, -28f + nod, 49f, -17f + nod, 25f, 90f, false, scene.line(scene.ground, 2.5f))
        drawCircle(35f, -20f + nod, 2.4f, scene.solid(scene.ground.faded(0.45f)))
        // The folds of its foot run backwards
        for (fold in 0..5) {
            val x = -34 + (fold * 12 + 72 - way * 900 % 12) % 72
            if (x < 34) drawLine(x, -3f, x + 3, -6f, scene.line(scene.ground.faded(0.55f), 2f))
        }
    }

    private fun Canvas.horn(x: Float, y: Float, reachX: Float, reachY: Float, shade: Float) {
        val long = horns.coerceIn(0.12f, 1f)
        val sway = sin(scene.time * 2.1f + reachX) * 2.5f * long
        val tipX = x + reachX * long + sway
        val tipY = y + reachY * long
        val colour = scene.shade(shade)
        drawPath(Path().apply {
            moveTo(x, y + 4)
            quadTo(x + reachX * 0.2f, y + reachY * long * 0.6f, tipX, tipY)
        }, scene.line(colour, 4f))
        drawCircle(tipX, tipY, 7.5f, scene.solid(scene.ground))
        drawCircle(tipX, tipY, 6f, scene.solid(colour))
        // It blinks now and then
        if (scene.time % 3.7f > 0.14f) {
            drawCircle(tipX + 1.6f, tipY, 2.6f, scene.solid(scene.ground))
        } else {
            drawLine(tipX - 2.5f, tipY, tipX + 3.5f, tipY, scene.line(scene.ground, 2f))
        }
    }

    private fun Canvas.shell() {
        part(SHELL, scene.fill)
        drawPath(SPIRAL, scene.line(scene.onFill, 4f))
    }

    /** Hidden, it still looks out: two eyes in the mouth of the shell. */
    private fun Canvas.eyesInTheDark() {
        drawOval(-4f, -31f, 27f, -6f, scene.solid(scene.ground))
        for (eye in listOf(6f, 17f)) {
            if (scene.time % 0.9f > 0.12f) {
                drawCircle(eye, -18f, 5f, scene.solid(scene.ink))
                drawCircle(eye + 1.5f, -17.5f, 2.3f, scene.solid(scene.ground))
            } else {
                drawLine(eye - 4, -18f, eye + 4, -18f, scene.line(scene.ink, 2.5f))
            }
        }
    }

    private companion object {
        const val BAR_Y = 92f
        const val MARGIN = 62f
        const val SIZE = 1.15f

        /** Bars per second, for a tablet to be crossed in the same time as a phone. */
        const val FASTEST = 0.29f
        const val TOO_FAST = 0.43f
        const val HARD_FASTEST = 0.16f
        const val HARD_TOO_FAST = 0.235f

        /** The bird: how often, for how long it stays, comes and leaves, and how fast is still not too fast for it. */
        const val CYCLE = 4.6f
        const val STAYS = 1.4f
        const val COMES = 1f
        const val LEAVES = 0.35f
        const val STILL = 0.05f
        const val MEASURED_MS = 70L
        const val FEAR_SECONDS = 0.7f

        val SHELL = Path().apply {
            moveTo(-29f, -7f)
            cubicTo(-46f, -34f, -22f, -65f, 4f, -60f)
            cubicTo(32f, -55f, 40f, -22f, 22f, -7f)
            quadTo(0f, 0f, -29f, -7f)
            close()
        }

        /** From the mouth of the shell to its heart. */
        val SPIRAL = Path().apply {
            for (step in 0..60) {
                val turn = step / 60f
                val angle = (0.3f - turn * 4.2f) * PI.toFloat()
                val radius = 26f * (1 - turn * 0.9f)
                val x = -2 + cos(angle) * radius
                val y = -31 + sin(angle) * radius * 0.92f
                if (step == 0) moveTo(x, y) else lineTo(x, y)
            }
        }
    }
}
