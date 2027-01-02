package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Two queues at the tills of a shop, and the other one always moves faster: calling the next one at the grey till makes
 * the good one advance. Past halfway the one who waits in it changes queue, as one does, and so does the right button.
 *
 * HARDCORE: they change their mind three times, each time after having looked at the other queue with envy. If the other
 * one gets there first, it is a fall.
 */
class OtherQueue : Level() {
    private class Queue(val y: Float) {
        var way = START
        var shown = START
        var pushed = 0f
        var bump = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene40, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private val rows = listOf(Queue(FIRST_Y), Queue(FIRST_Y + 112))
    private var mine = rows[0]
    private var other = rows[1]

    /** From 0 to 1 once the one who waits jumps into the other queue, and how many times it did. */
    private var change = 0f
    private var changes = 0
    private val halfways by lazy { hard(listOf(HALFWAY), listOf(0.4f, HALFWAY, 0.8f)) }

    /** How much they want to change, before they do. */
    private var itch = 0f
    override val fuse = 40

    private val left get() = -scene.reach
    private val right get() = scene.reach - KEY_WIDTH - 24

    /** Which row is theirs. */
    internal val row get() = rows.indexOf(mine)
    internal val isChanging get() = itch > 0 || change in CHANGING

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        findViewById<View>(R.id.level).doOnLayout { bar.translationY = FIRST_Y * scene.unit }
    }

    private fun touch(action: Int, finger: PointF) {
        if ((action != MotionEvent.ACTION_DOWN && action != MotionEvent.ACTION_POINTER_DOWN) || other.way >= 1 || mine.way >= 1 || isChanging) {
            return
        }
        val queue = rows.firstOrNull { finger.x > right + 10 && abs(finger.y - it.y) < 46 } ?: return
        play(Sound.PRESS)
        queue.pushed = 1f
        queue.way = (queue.way - STEP).coerceAtLeast(0.08f)
        (if (queue == mine) other else mine).way += STEP
    }

    private fun step(seconds: Float) {
        for (queue in rows) {
            queue.shown = queue.shown.towards(queue.way.coerceAtMost(1f), 14f, seconds)
            queue.pushed = (queue.pushed - seconds * 6).coerceAtLeast(0f)
            queue.bump = (queue.bump - seconds * 2.5f).coerceAtLeast(0f)
        }
        if (changes < halfways.size && mine.shown > halfways[changes] && !(change in CHANGING)) {
            itch += seconds / hard(ITCHING_SECONDS / 2, ITCHING_SECONDS)
            if (itch >= 1) changeQueue()
        }
        if (change > 0) change = (change + seconds / CHANGING_SECONDS).coerceAtMost(1f)
        if (other.shown > 0.99f) {
            // The other queue got there first: both start again
            if (isHard) fall() else shake()
            rows.forEach { it.way = START }
            other.shown = 0.98f
            other.bump = 1f
        }
        // While it changes, it is as far as it was
        val shown = if (change in CHANGING) mine.way else mine.shown
        filled = if (shown > 0.99f) FULL else ((shown - START) / (1 - START) * FULL).toInt().coerceIn(0, FULL - 1)
    }

    /** The queues keep their places: what moves is who waits, its colour, and how far it had come. */
    private fun changeQueue() {
        changes++
        itch = 0f
        change = 0.01f
        play(Sound.PRESS)
        val way = mine.way
        mine.way = other.way
        other.way = way
        mine = other.also { other = mine }
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        for ((rank, queue) in rows.withIndex()) {
            val colour = if (queue == mine) fill else shade(0.5f)
            at(sin(queue.bump * 6 * PI.toFloat()) * queue.bump * 12, 0f) {
                checkout(left, right, queue.y, queue.shown, colour, max(queue.pushed, abs(queue.shown - queue.way) * 4), rank)
                ahead(queue, rank)
            }
            val size = 1 - 0.09f * sin(queue.pushed * PI.toFloat())
            at(scene.reach - KEY_WIDTH / 2, queue.y, wide = size, high = size) {
                box(-KEY_WIDTH / 2, -32f, KEY_WIDTH / 2, 32f, 20f, colour)
                val sign = if (queue == mine) onFill else ground
                line(-9f, 0f, 9f, 0f, sign, 4f)
                line(0f, -9f, 0f, 9f, sign, 4f)
            }
        }
        waiting(other, mine, false)
        waiting(mine, other, true)
    }

    private fun place(shown: Float) = left + (right - left) * shown - 15

    /** Those before them, who go one after the other. */
    private fun Crayon.ahead(queue: Queue, rank: Int) = each(AHEAD) { one ->
        val x = place(queue.shown) + APART * (one + 1)
        val served = ((right - 34 - x) / 24).coerceIn(0f, 1f)
        if (served > 0) {
            val kind = mod(one * (rank + 1) + rank, 4f)
            at(x, queue.y - 12, wide = served, high = served) {
                customer(0f, 0f, kind, shade(0.3f + 0.05f * mod(one + rank, 3f)), ground, 0.8f, 0f, 0f)
                basket(22f, 0f, shade(0.5f), one + rank)
            }
        }
    }

    /** Who waits at the end of a queue, on its way [from] the other one while they change. */
    private fun Crayon.waiting(queue: Queue, from: Queue, isMine: Boolean) {
        val share = if (change in CHANGING) change * change * (3 - 2 * change) else 1f
        val x = place(from.shown + (queue.shown - from.shown) * share)
        val jump = if (change in CHANGING) sin(change * PI.toFloat()) * (if (isMine) 40 else 14) else abs(sin(time * 12)) * 5 * min(1f, abs(queue.way - queue.shown) * 8)
        val y = from.y + (queue.y - from.y) * share - 12 - jump
        customer(x, y, if (isMine) 0f else 1f, if (isMine) fill else shade(0.5f), if (isMine) onFill else ground, if (isMine && itch > 0) (if (other.y > mine.y) 1f else -1f) else 0.6f, if (isMine) min(1f, itch * 2) else 0f, if (isMine && filled == FULL) 1f else 0f)
        basket(x + 24, y, if (isMine) fill else shade(0.5f), if (isMine) 0f else 1f)
        if (isMine && itch > 0) hadEnough(x, y - 54, min(1f, itch * 3))
    }

    private companion object {
        const val HALFWAY = 0.6f
        const val ITCHING_SECONDS = 0.5f
        const val CHANGING_SECONDS = 0.45f
        val CHANGING = 0.001f..0.999f
        const val START = 0.2f
        const val STEP = 0.14f

        /** Lower than a bar usually is, for the heads not to touch the number. */
        const val FIRST_Y = 44f
        const val KEY_WIDTH = 92f

        /** How many are before them, and how far from one another. */
        const val AHEAD = 7
        const val APART = 76f
    }
}
