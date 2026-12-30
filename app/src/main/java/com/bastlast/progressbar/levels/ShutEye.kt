package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin
import kotlin.random.Random

/** Push the ball along the bar while the eye is shut. Seen moving, it goes back to the last third it reached. */
class ShutEye : Level() {
    internal enum class Eye { OPEN, SHUT, WAKING, ANGRY }

    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene72, step = ::step, draw = { paint() }, touch = ::touch) }

    @VisibleForTesting
    internal var eye = Eye.OPEN
        private set
    private var remaining = 1.3f
    private var lid = 1f

    private val start get() = -scene.reach + 16
    private val length get() = 2 * (scene.reach - 16)

    /** Where the ball is, from 0 to 1, and the last third it is sure of. */
    @VisibleForTesting
    internal var way = 0f
        private set
    private var kept = 0f

    /** Where the finger wants the ball, and where it wanted it when the eye opened. */
    private var asked = 0f
    private var seenAt = 0f
    private var drawn = 0f
    private var grip: Float? = null
    private var misses = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        number.doOnLayout { it.translationX = bar.left.toFloat() - it.left }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val x = start + way * length
                grip = if (hypot(finger.x - x, finger.y) < GRIP) finger.x - x else null
                asked = way
                seenAt = way
            }
            MotionEvent.ACTION_MOVE -> grip?.let { push((finger.x - it - start) / length) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun push(to: Float) {
        asked = to
        when (eye) {
            Eye.SHUT, Eye.WAKING -> way = to.coerceIn(kept, 1f)
            Eye.OPEN -> if (abs(to - seenAt) * length > SLACK * if (misses > 1) 2 else 1) caught()
            Eye.ANGRY -> Unit
        }
        if (way > 2 / 3f) kept = 2 / 3f else if (way > 1 / 3f) kept = max(kept, 1 / 3f)
        filled = (way * FULL).toInt()
    }

    private fun caught() {
        misses++
        eye = Eye.ANGRY
        remaining = 0.9f
        way = kept
        grip = null
        shake()
    }

    private fun step(seconds: Float) {
        remaining -= seconds
        if (remaining <= 0) {
            when (eye) {
                Eye.OPEN -> next(Eye.SHUT, 1.0f + Random.nextFloat())
                Eye.SHUT -> next(Eye.WAKING, 0.4f)
                Eye.WAKING, Eye.ANGRY -> {
                    next(Eye.OPEN, 0.9f + Random.nextFloat() * 0.7f)
                    seenAt = asked
                }
            }
        }
        val goal = when (eye) {
            Eye.OPEN -> 1f
            Eye.SHUT -> 0f
            Eye.WAKING -> 0.2f + sin(scene.time * 34) * 0.12f
            Eye.ANGRY -> 0.62f
        }
        lid = lid.towards(goal, 16f, seconds)
        drawn = drawn.towards(way, 24f, seconds)
    }

    private fun next(state: Eye, seconds: Float) {
        eye = state
        remaining = seconds
    }

    private fun Canvas.paint() {
        for (third in 1..2) {
            val x = start + length * third / 3
            drawLine(x, 16f, x, 26f, scene.line(scene.shade(0.6f), 4f))
        }
        val x = start + drawn * length
        drawCircle(x, 0f, 25f, scene.solid(scene.ground))
        drawCircle(x, 0f, 21f, scene.solid(scene.ink))
        withTranslation(0f, scene.edges.top / 2 - 4) { eye() }
    }

    private fun Canvas.eye() {
        val top = SHUT_LID + (OPEN_LID - SHUT_LID) * lid
        val shape = Path().apply {
            moveTo(-EYE, 0f)
            quadTo(0f, top, EYE, 0f)
            quadTo(0f, SHUT_LID, -EYE, 0f)
            close()
        }
        drawPath(shape, scene.solid(scene.ink))
        withClip(shape) {
            val look = (drawn - 0.5f) * 56
            drawCircle(look, 4f, 31f, scene.solid(scene.ground))
            drawCircle(look, 4f, 25f, scene.solid(scene.fill))
            drawCircle(look, 4f, 13f, scene.solid(scene.ground))
            drawCircle(look + 7, -3f, 4.5f, scene.solid(scene.fill))
        }
        // The lid, with its lashes standing on it
        val edge = Path().apply {
            moveTo(-EYE, 0f)
            quadTo(0f, top, EYE, 0f)
        }
        drawPath(edge, scene.line(scene.ink, 7f))
        for (lash in -3..3) {
            val along = lash / 7f + 0.5f
            val x = -EYE + 2 * EYE * along
            val y = 2 * along * (1 - along) * top
            val away = if (lid > 0.35f) -15f else 15f
            drawLine(x, y, x + lash * 4, y + away, scene.line(scene.ink, 5f))
        }
        if (eye == Eye.ANGRY) {
            drawLine(-62f, -52f, 62f, -52f, scene.line(scene.ink, 9f))
        }
    }

    private companion object {
        const val GRIP = 72f
        const val SLACK = 10f
        const val EYE = 84f
        const val OPEN_LID = -84f
        const val SHUT_LID = 62f
    }
}
