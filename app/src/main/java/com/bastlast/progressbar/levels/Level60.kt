package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/** The zero of the number is a basket: flick the ball through it, three times. Each miss makes the next throw easier. */
class Level60 : Level() {
    private enum class Ball { ROLLING, HELD, FLYING, IN_THE_NET }

    private class Sample(val at: Long, val x: Float, val y: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene60, step = ::step, draw = { paint() }, touch = ::touch) }
    private val zero by lazy { scene.digit(number.text.lastIndexOf('0').coerceAtLeast(0)) }
    private val digits by lazy { RectF(zero).apply { union(scene.digit(0)) } }
    private val home get() = -scene.reach * 0.64f

    private var ball = Ball.ROLLING
    private var x = Float.NaN
    private var y = FLOOR - RADIUS
    private var speedX = 0f
    private var speedY = 0f
    private var turned = 0f
    private var thrown = false
    private var bounced = false
    private var pull = PULL
    private var sway = 0f
    private val trail = ArrayDeque<Sample>()

    override val stepSound = Sound.NET

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> when {
                ball == Ball.ROLLING && hypot(finger.x - x, finger.y - y) < GRIP -> {
                    ball = Ball.HELD
                    trail.clear()
                    follow(finger)
                }
                zero.contains(finger.x, finger.y) -> sway = 1f
            }
            MotionEvent.ACTION_MOVE -> if (ball == Ball.HELD) follow(finger)
            MotionEvent.ACTION_UP -> if (ball == Ball.HELD) letGo(finger)
            MotionEvent.ACTION_CANCEL -> if (ball == Ball.HELD) fly(0f, 0f)
        }
    }

    private fun follow(finger: PointF) {
        x = finger.x.coerceIn(home - LEASH, home + LEASH)
        y = finger.y.coerceIn(FLOOR - RADIUS - LEASH, FLOOR - RADIUS)
        remember(finger)
    }

    private fun remember(finger: PointF) {
        val now = SystemClock.uptimeMillis()
        trail.addLast(Sample(now, finger.x, finger.y))
        while (now - trail.first().at > FLICK_MS) {
            trail.removeFirst()
        }
    }

    private fun letGo(finger: PointF) {
        remember(finger)
        val start = trail.first()
        val seconds = (trail.last().at - start.at).coerceAtLeast(12) / 1000f
        fly(
            ((finger.x - start.x) / seconds * STRENGTH).coerceIn(-FASTEST_X, FASTEST_X),
            ((finger.y - start.y) / seconds * STRENGTH).coerceIn(-FASTEST_Y, FASTEST_Y)
        )
    }

    private fun fly(sideways: Float, downwards: Float) {
        ball = Ball.FLYING
        speedX = sideways
        speedY = downwards
        bounced = false
        thrown = hypot(sideways, downwards) > A_THROW
    }

    private fun step(seconds: Float) {
        sway *= exp(-seconds * 2.5f)
        if (x.isNaN()) {
            x = home
        }
        val before = x
        when (ball) {
            Ball.HELD -> Unit
            Ball.ROLLING -> x = if (abs(home - x) < ROLL * seconds) home else x + (if (home > x) ROLL else -ROLL) * seconds
            Ball.FLYING -> repeat(SLICES) { if (ball == Ball.FLYING) fall(seconds / SLICES) }
            Ball.IN_THE_NET -> {
                speedY += GRAVITY * seconds
                y += speedY * seconds
                if (y > FLOOR - RADIUS) {
                    y = FLOOR - RADIUS
                    ball = Ball.ROLLING
                }
            }
        }
        turned += (x - before) / RADIUS * DEGREES
    }

    private fun fall(seconds: Float) {
        val feet = y + RADIUS
        speedY += GRAVITY * seconds
        x += speedX * seconds
        y += speedY * seconds
        if (thrown && hypot(x - zero.centerX(), y - zero.centerY()) < pull) {
            score()
            return
        }
        if (speedY > 0 && feet <= digits.top && y + RADIUS > digits.top && x > digits.left - RADIUS && x < digits.right + RADIUS) {
            speedY *= -BOUNCE
            speedX = -abs(speedX) * BOUNCE - 60
        }
        if (abs(x) > scene.reach - RADIUS) {
            x = x.coerceIn(RADIUS - scene.reach, scene.reach - RADIUS)
            speedX *= -BOUNCE
        }
        if (y > FLOOR - RADIUS) {
            y = FLOOR - RADIUS
            speedY *= -BOUNCE
            // It bounces once, then comes back without making anyone wait
            if (abs(speedY) < STILL || bounced) {
                ball = Ball.ROLLING
                if (thrown) pull += HELP
            }
            bounced = true
        }
    }

    private fun score() {
        ball = Ball.IN_THE_NET
        x = zero.centerX()
        y = zero.centerY()
        speedY = 60f
        sway = 1f
        filled += 34
    }

    private fun Canvas.paint() {
        if (x.isNaN()) return
        net()
        // Thrown away from the player, it looks smaller and smaller, down to the hole of the zero
        val far = if (ball == Ball.FLYING && thrown || ball == Ball.IN_THE_NET) {
            1 - ((hypot(x - zero.centerX(), y - zero.centerY()) - 20) / 170).coerceIn(0f, 1f)
        } else {
            0f
        }
        val size = RADIUS - far * (RADIUS - zero.width() * 0.17f)
        withTranslation(x, y + (RADIUS - size) * (1 - far)) {
            drawCircle(0f, 0f, size + 3, scene.solid(scene.ground))
            drawCircle(0f, 0f, size, scene.solid(scene.fill))
            withRotation(turned) {
                val seam = scene.line(scene.onFill, size / 9)
                drawLine(-size, 0f, size, 0f, seam)
                drawLine(0f, -size, 0f, size, seam)
                drawArc(-size * 2.1f, -size, -size * 0.45f, size, -52f, 104f, false, seam)
                drawArc(size * 0.45f, -size, size * 2.1f, size, 128f, 104f, false, seam)
            }
        }
    }

    /** Between the zero and the bar, it swings when it is touched. */
    private fun Canvas.net() {
        val top = zero.bottom + 3
        val bottom = min(FLOOR - 5, top + LONGEST_NET)
        val middle = zero.centerX()
        val half = zero.width() * 0.36f
        val swing = sin(scene.time * 16) * sway * 9
        val thread = Path()
        for (knot in -2..2) {
            for (lean in listOf(-0.5f, 0.5f)) {
                val below = (knot + lean).coerceIn(-2f, 2f)
                thread.moveTo(middle + knot * half / 2, top)
                thread.lineTo(middle + below * half / 2 * 0.86f + swing / 2, (top + bottom) / 2)
                thread.lineTo(middle + knot * half / 2 * 0.7f + swing, bottom)
            }
        }
        drawPath(thread, scene.line(scene.shade(0.7f), 2f))
        drawLine(middle - half, top, middle + half, top, scene.line(scene.ink, 4f))
    }

    private companion object {
        /** The top of the bar, the ball rolls on it. */
        const val FLOOR = -8f
        const val RADIUS = 19f
        const val LONGEST_NET = 44f
        const val GRIP = 56f
        const val LEASH = 80f
        const val FLICK_MS = 90
        const val STRENGTH = 0.75f
        const val FASTEST_X = 800f
        const val FASTEST_Y = 720f
        const val A_THROW = 180f
        const val GRAVITY = 900f
        const val BOUNCE = 0.5f
        const val STILL = 70f
        const val SLICES = 4
        const val ROLL = 640f
        const val DEGREES = 57.3f

        /** How near the middle of the zero the ball is caught, and what a miss adds to it. */
        const val PULL = 40f
        const val HELP = 14f
    }
}
