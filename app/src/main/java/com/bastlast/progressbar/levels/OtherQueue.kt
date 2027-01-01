package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/**
 * Two queues, and the other one always moves faster: pushing the grey one makes the good one advance. Past halfway the
 * one who waits in it changes queue, as one does, and so does the right button.
 */
class OtherQueue : Level() {
    private class Queue(val y: Float) {
        var way = START
        var shown = START
        var pushed = 0f
        var bump = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene40, step = ::step, draw = { paint() }, touch = ::touch) }
    private var mine = Queue(0f)
    private var other = Queue(OTHER_Y)

    /** From 0 to 1 once the one who waits jumps into the other queue. */
    private var change = 0f
    private var hasChanged = false

    private val left get() = -scene.reach
    private val right get() = scene.reach - KEY_WIDTH - 24

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        if ((action != MotionEvent.ACTION_DOWN && action != MotionEvent.ACTION_POINTER_DOWN) || other.way >= 1 || mine.way >= 1 || change in CHANGING) {
            return
        }
        val queue = listOf(mine, other).firstOrNull { finger.x > right + 10 && abs(finger.y - it.y) < 46 } ?: return
        play(Sound.PRESS)
        queue.pushed = 1f
        queue.way = (queue.way - STEP).coerceAtLeast(0.08f)
        (if (queue == mine) other else mine).way += STEP
    }

    private fun step(seconds: Float) {
        for (queue in listOf(mine, other)) {
            queue.shown = queue.shown.towards(queue.way.coerceAtMost(1f), 14f, seconds)
            queue.pushed = (queue.pushed - seconds * 6).coerceAtLeast(0f)
            queue.bump = (queue.bump - seconds * 2.5f).coerceAtLeast(0f)
        }
        if (!hasChanged && mine.shown > HALFWAY) {
            // The queues keep their places: what moves is who waits, its colour, and how far it had come
            hasChanged = true
            change = 0.01f
            play(Sound.PRESS)
            val way = mine.way
            mine.way = other.way
            other.way = way
            mine = other.also { other = mine }
        }
        if (change > 0) change = (change + seconds / CHANGING_SECONDS).coerceAtMost(1f)
        if (other.shown > 0.99f) {
            // The other queue got there first: both start again
            shake()
            listOf(mine, other).forEach { it.way = START }
            other.shown = 0.98f
            other.bump = 1f
        }
        // While it changes, it is as far as it was
        val shown = if (change in CHANGING) mine.way else mine.shown
        filled = if (shown > 0.99f) FULL else ((shown - START) / (1 - START) * FULL).toInt().coerceIn(0, FULL - 1)
    }

    private fun Canvas.paint() {
        queue(mine, scene.fill, scene.onFill)
        queue(other, scene.shade(0.5f), scene.ground)
        waiting(other, mine, scene.shade(0.5f), scene.ground)
        waiting(mine, other, scene.fill, scene.onFill)
    }

    private fun Canvas.queue(queue: Queue, colour: Int, sign: Int) = withTranslation(sin(queue.bump * 6 * PI.toFloat()) * queue.bump * 12, queue.y) {
        drawRoundRect(left, -HALF, right, HALF, HALF, HALF, scene.solid(scene.track))
        drawRoundRect(left, -HALF, left + (right - left) * queue.shown, HALF, HALF, HALF, scene.solid(colour))
        withTranslation(scene.reach - KEY_WIDTH / 2) {
            val size = 1 - 0.09f * sin(queue.pushed * PI.toFloat())
            withScale(size, size) {
                drawRoundRect(-KEY_WIDTH / 2, -32f, KEY_WIDTH / 2, 32f, 20f, 20f, scene.solid(colour))
                drawLine(-9f, 0f, 9f, 0f, scene.line(sign, 4f))
                drawLine(0f, -9f, 0f, 9f, scene.line(sign, 4f))
            }
        }
    }

    /** Who waits at the end of a queue, on its way [from] the other one while they change. */
    private fun Canvas.waiting(queue: Queue, from: Queue, colour: Int, eyes: Int) {
        val share = if (change in CHANGING) change * change * (3 - 2 * change) else 1f
        val x = left + (right - left) * (from.shown + (queue.shown - from.shown) * share) - 13
        val y = from.y + (queue.y - from.y) * share - HALF + 1 - sin(change * PI.toFloat()) * (if (queue == mine) 40 else 12)
        val body = Path().apply { addRoundRect(x - 13, y - 30, x + 13, y, floatArrayOf(13f, 13f, 13f, 13f, 0f, 0f, 0f, 0f), Path.Direction.CW) }
        drawPath(body, scene.solid(colour))
        for (eye in listOf(1f, 8f)) drawOval(x + eye - 2, y - 21, x + eye + 2, y - 14, scene.solid(eyes))
    }

    private companion object {
        const val HALFWAY = 0.6f
        const val CHANGING_SECONDS = 0.45f
        val CHANGING = 0.001f..0.999f
        const val START = 0.2f
        const val STEP = 0.14f
        const val OTHER_Y = 112f
        const val HALF = 9f
        const val KEY_WIDTH = 92f
    }
}
