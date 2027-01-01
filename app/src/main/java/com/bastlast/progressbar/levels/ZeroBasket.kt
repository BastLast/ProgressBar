package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The zero of the number is a basket: throw the ball into it, three times. The level is to think of it, not to aim: a
 * throw that goes roughly that way goes in, however a hand throws, straight at the hoop or over it. Each miss makes the
 * next throw easier. As on iPhone.
 */
class ZeroBasket : Level() {
    private enum class Ball { WAITING, HELD, FLYING, IN_THE_NET }

    private class Sample(val at: Long, val x: Float, val y: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene60, step = ::step, draw = { paint() }, touch = ::touch) }
    private val zero by lazy { scene.digit(number.text.lastIndexOf('0').coerceAtLeast(0)) }

    /** Under the bar and a little to the left, for the throw to go up rather than along. */
    private val home get() = PointF(-scene.edges.width() * 0.2f, scene.edges.bottom * 0.5f + 40)

    private var ball = Ball.WAITING
    private var x = Float.NaN
    private var y = 0f
    private var speedX = 0f
    private var speedY = 0f
    private var turned = 0f
    private var thrown = false
    private var misses = 0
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
                ball == Ball.WAITING && hypot(finger.x - x, finger.y - y) < GRIP -> {
                    ball = Ball.HELD
                    trail.clear()
                    follow(finger)
                }
                zero.contains(finger.x, finger.y) -> sway = 1f
            }
            MotionEvent.ACTION_MOVE -> if (ball == Ball.HELD) follow(finger)
            MotionEvent.ACTION_UP -> if (ball == Ball.HELD) letGo(finger)
            MotionEvent.ACTION_CANCEL -> if (ball == Ball.HELD) ball = Ball.WAITING
        }
    }

    private fun follow(finger: PointF) {
        x = finger.x.coerceIn(home.x - LEASH, home.x + LEASH)
        y = finger.y.coerceIn(home.y - LEASH, scene.edges.bottom - RADIUS - 5)
        remember(finger)
    }

    private fun remember(finger: PointF) {
        val now = scene.touchedAt
        trail.addLast(Sample(now, finger.x, finger.y))
        while (now - trail.first().at > FLICK_MS) {
            trail.removeFirst()
        }
    }

    private fun letGo(finger: PointF) {
        remember(finger)
        val start = trail.first()
        val seconds = (trail.last().at - start.at).coerceAtLeast(12) / 1000f
        val upwards = (start.y - finger.y) / seconds
        if (upwards < A_THROW) ball = Ball.WAITING else fly((finger.x - start.x) / seconds, upwards)
    }

    /** Thrown towards the hoop, the ball goes through it, although it curves on its way; elsewhere, it goes as it is thrown. */
    private fun fly(sideways: Float, upwards: Float) {
        val rise = y - zero.centerY()
        val across = zero.centerX() - x
        val needed = sqrt(2 * GRAVITY * (rise + ABOVE))
        val up = (upwards * STRENGTH).coerceIn(needed, needed * 1.2f)
        val flight = (up + sqrt(up * up - 2 * GRAVITY * rise)) / GRAVITY
        val askew = abs(atan2(sideways, upwards) - atan2(across, rise)) * DEGREES
        val aim = if (askew < FORGIVEN + misses * FORGIVEN_MORE) across else sideways / upwards * rise
        speedX = aim.coerceIn(-3 * abs(across), 3 * abs(across)) / flight
        speedY = -up
        ball = Ball.FLYING
        thrown = true
    }

    private fun step(seconds: Float) {
        sway *= exp(-seconds * 2.5f)
        if (x.isNaN()) {
            x = home.x
            y = home.y
        }
        val before = x
        when (ball) {
            Ball.HELD -> Unit
            Ball.WAITING -> {
                x = x.towards(home.x, 18f, seconds)
                y = y.towards(home.y, 18f, seconds)
            }
            Ball.FLYING -> repeat(SLICES) { if (ball == Ball.FLYING) fall(seconds / SLICES) }
            Ball.IN_THE_NET -> {
                speedY += GRAVITY * seconds
                y += speedY * seconds
                if (y > zero.bottom + LONGEST_NET) comeBack()
            }
        }
        turned += (x - before) / RADIUS * DEGREES
    }

    private fun fall(seconds: Float) {
        speedY += GRAVITY * seconds
        x += speedX * seconds
        y += speedY * seconds
        if (hypot(x - zero.centerX(), y - zero.centerY()) < PULL) {
            score()
            return
        }
        val wall = scene.edges.right - RADIUS
        if (abs(x) > wall) {
            x = x.coerceIn(-wall, wall)
            speedX *= -BOUNCE
        }
        if (y > scene.edges.bottom + 2 * RADIUS) {
            misses++
            x = home.x
            comeBack()
        }
    }

    private fun comeBack() {
        ball = Ball.WAITING
        thrown = false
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
        val bottom = min(-13f, top + LONGEST_NET)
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
        const val RADIUS = 19f
        const val LONGEST_NET = 44f
        const val GRIP = 56f
        const val LEASH = 80f
        const val FLICK_MS = 90
        const val STRENGTH = 0.8f
        const val A_THROW = 200f
        const val GRAVITY = 900f

        /** How high over the hoop the weakest throw still goes. */
        const val ABOVE = 46f
        const val BOUNCE = 0.7f
        const val SLICES = 4
        const val DEGREES = 57.3f

        /** How near the middle of the zero the ball is caught. */
        const val PULL = 32f

        /** How many degrees beside the hoop a throw may go and still be meant for it, and what a miss adds to them. */
        const val FORGIVEN = 32f
        const val FORGIVEN_MORE = 14f
    }
}
