package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.exp

/** The way to the hole is walled up on the right: swiped to the left, the ball leaves the screen and comes back on the other side. */
class AroundTheScreen : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene90, step = ::step, draw = { paint() }, touch = ::touch) }
    private var from: PointF? = null
    private var x = HOME
    private var speed = 0f

    /** Whether it goes round, rather than coming back from the wall. */
    private var goesRound = false
    private var rested = 0f
    private var jolt = 0f

    /** How far it has fallen into the hole. */
    private var fallen = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> from = PointF(finger.x, finger.y)
            MotionEvent.ACTION_UP -> from?.let {
                val way = finger.x - it.x
                if (abs(way) > SWIPED && abs(way) > abs(finger.y - it.y)) push(way > 0)
            }
            MotionEvent.ACTION_CANCEL -> from = null
        }
    }

    private fun push(toTheRight: Boolean) {
        if (speed == 0f && fallen == 0f) {
            speed = if (toTheRight) PUSH else -PUSH
            goesRound = !toTheRight
        }
    }

    private fun step(seconds: Float) {
        jolt = (jolt - seconds * 4).coerceAtLeast(0f)
        if (fallen > 0) {
            fallen += seconds * 3
            if (fallen >= 1) filled = FULL
            return
        }
        x += speed * seconds
        speed *= exp(-seconds * if (goesRound) 0f else SLOWING)
        if (speed > 0 && x > WALL - BALL) {
            x = WALL - BALL
            // Just enough to stop halfway out of the screen, and to show on the other side
            speed = (scene.edges.left - 16 - x) * SLOWING
            jolt = 1f
            shake()
        }
        if (abs(speed) < STILL) {
            speed = 0f
            rested += seconds
            if (rested > 0.35f) x = x.towards(HOME, 4f, seconds)
        } else {
            rested = 0f
        }
        if (goesRound && speed != 0f) {
            val end = HOLE - scene.edges.width()
            filled = ((HOME - x) / (HOME - end) * FULL).toInt().coerceIn(0, FULL - 1)
            if (x <= end) {
                x = end
                fallen = 0.01f
            }
        }
    }

    private fun Canvas.paint() {
        val edges = scene.edges
        for (side in listOf(-1, 1)) {
            drawLine(edges.left - 5, Y + side * SLIDE, edges.right + 5, Y + side * SLIDE, scene.line(scene.ink, 4f))
        }
        drawCircle(HOLE, Y, BALL + 3, scene.solid(scene.track))
        drawCircle(HOLE, Y, BALL + 3, scene.line(scene.ink, 4f))
        val hit = jolt * 6
        drawRect(WALL + hit, Y - SLIDE, WALL + 28 + hit, Y + SLIDE, scene.solid(scene.ink))
        for (row in 0..2) {
            val seam = Y - SLIDE + (row + 1) * SLIDE / 2
            if (row < 3) drawLine(WALL + hit, seam, WALL + 28 + hit, seam, scene.line(scene.ground, 2.5f))
        }
        ball(x)
        ball(x + edges.width())
    }

    private fun Canvas.ball(at: Float) {
        val size = BALL * (1 - fallen.coerceAtMost(1f) * 0.6f)
        drawCircle(at, Y, size, scene.solid(scene.fill))
        // A shine that turns with it
        withRotation(Math.toDegrees((at / BALL).toDouble()).toFloat(), at, Y) {
            drawArc(at - size * 0.6f, Y - size * 0.6f, at + size * 0.6f, Y + size * 0.6f, 200f, 70f, false, scene.line(scene.onFill, 4f))
        }
    }

    private companion object {
        const val Y = 118f
        const val SLIDE = 38f
        const val BALL = 24f
        const val HOME = -90f
        const val WALL = 80f
        const val HOLE = 260f
        const val SWIPED = 40f
        const val PUSH = 900f
        const val SLOWING = 1.4f
        const val STILL = 25f
    }
}
