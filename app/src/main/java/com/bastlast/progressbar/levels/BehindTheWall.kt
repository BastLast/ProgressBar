package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.min

/**
 * The bar fills behind a wall: press when it must be full. It never slows down, and beats the time as it passes
 * the first two of four marks: the last two are for the player to count. Pressed right, the wall falls.
 */
class BehindTheWall : Level(R.layout.one_button) {
    private enum class State { RUNNING, SEEN, WON }

    private val scene: Scene by lazy { Scene(this, R.string.scene92, behind = true, step = ::step, draw = { paint() }) }
    private var state = State.RUNNING

    /** How far the bar is, 1 being its end, which it may pass unseen. */
    @VisibleForTesting
    internal var way = 0f
        private set
    private var seen = 0f
    private var clear = 0f
    private var misses = 0
    private var fingerDown = false

    /** How lit each mark is. */
    private val beats = FloatArray(MARKS)

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        // The instant that counts is when the finger lands, not when it leaves
        findViewById<View>(R.id.button).setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) {
                fingerDown = true
                stop()
            }
            false
        }
    }

    /** Without a finger: a keyboard, or TalkBack. */
    override fun press(view: View) {
        if (!fingerDown) stop()
        fingerDown = false
    }

    private fun stop() {
        if (state != State.RUNNING) {
            return
        }
        seen = 0f
        if (abs(way - 1) <= if (misses == 0) STRICT else LENIENT) {
            state = State.WON
            play(Sound.CLICK)
        } else {
            miss()
        }
    }

    private fun miss() {
        state = State.SEEN
        misses++
        shake()
    }

    private fun step(seconds: Float) {
        beats.indices.forEach { beats[it] = (beats[it] - seconds * 1.6f).coerceAtLeast(0f) }
        clear = clear.towards(if (state == State.SEEN) 1f else 0f, 14f, seconds)
        when (state) {
            State.RUNNING -> run(seconds)
            State.SEEN -> {
                seen += seconds
                if (seen > SEEN_SECONDS) {
                    way = 0f
                    state = State.RUNNING
                }
            }
            State.WON -> {
                seen += seconds
                way = way.towards(1f, 20f, seconds)
                if (seen > FALL_SECONDS) filled = FULL
            }
        }
    }

    private fun run(seconds: Float) {
        val before = (way * MARKS).toInt()
        way += seconds / FILLING_SECONDS
        val mark = (way * MARKS).toInt()
        if (mark > before && mark <= MARKS / 2) {
            beats[mark - 1] = 1f
            play(Sound.STEP, Scale.speed(mark * 25), 0.6f)
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        if (way > 1 + TOO_LATE) {
            miss()
        }
    }

    private fun Canvas.paint() {
        val reach = scene.reach
        drawRoundRect(-reach, -THICK, reach, THICK, THICK, THICK, scene.solid(scene.track))
        val end = -reach + 2 * reach * min(way, 1f)
        if (way > 0.01f) {
            drawRoundRect(-reach, -THICK, maxOf(end, -reach + 2 * THICK), THICK, THICK, THICK, scene.solid(scene.fill))
        }
        marks()
        wall()
        if (state == State.SEEN) {
            // Where it was: short of the end, or run out of it
            val x = (-reach + 2 * reach * way).coerceAtMost(scene.edges.right - 12)
            if (way > 1) {
                drawLine(reach + 6, 0f, x, 0f, scene.line(scene.fill, 5f))
            }
            drawLine(x, -WALL - 10, x, THICK + 8, scene.line(scene.ground, 13f))
            drawLine(x, -WALL - 10, x, THICK + 8, scene.line(scene.ink, 6f))
        }
    }

    /** Four beats: the first two are seen and heard. After a miss, the hidden ones are written too. */
    private fun Canvas.marks() {
        for (mark in 0 until MARKS) {
            val x = -scene.reach + 2 * scene.reach * (mark + 1) / MARKS - if (mark == MARKS - 1) 8 else 0
            val lit = beats[mark]
            if (lit > 0 || misses > 0) {
                withTranslation(x, MARK_Y) {
                    withScale(1 + lit * 0.7f, 1 + lit * 0.7f) { drawText("${mark + 1}", 0f, 9f, scene.lettering(scene.shade(0.6f + 0.4f * lit), 25f)) }
                }
            } else {
                drawCircle(x, MARK_Y, 5f, scene.solid(scene.shade(0.6f)))
            }
        }
    }

    private fun Canvas.wall() {
        val right = scene.reach + 18
        val opacity = 1 - 0.86f * clear
        if (state != State.WON) {
            drawRect(0f, -WALL, right, WALL, scene.solid(scene.ground.faded(opacity)))
        }
        val height = 2 * WALL / ROWS
        val long = right / BRICKS
        for (row in 0 until ROWS) {
            var left = 0f
            var brick = 0
            while (left < right - 1) {
                val end = min(right, left + if (row % 2 == 1 && brick == 0) long / 2 else long)
                // Won, they fall one after the other, from the top
                val falling = if (state == State.WON) (seen - 0.03f * row - (brick * 7 + row * 5) % 6 * 0.02f).coerceAtLeast(0f) else 0f
                val aside = ((brick * 5 + row * 3) % 7 - 3) * 34 * falling
                withTranslation(aside, 1_500 * falling * falling) {
                    withRotation(aside * 1.3f, (left + end) / 2, -WALL + (row + 0.5f) * height) {
                        drawRoundRect(left + 1.5f, -WALL + row * height + 1.5f, end - 1.5f, -WALL + (row + 1) * height - 1.5f, 4f, 4f, scene.solid(scene.shade(0.42f).faded(opacity)))
                    }
                }
                left = end
                brick++
            }
        }
    }

    private companion object {
        const val FILLING_SECONDS = 4f
        const val MARKS = 4
        const val STRICT = 0.08f
        const val LENIENT = 0.12f
        const val TOO_LATE = 0.25f
        const val SEEN_SECONDS = 1.5f
        const val FALL_SECONDS = 0.75f
        const val THICK = 10f
        const val WALL = 32f
        const val ROWS = 4
        const val BRICKS = 7
        const val MARK_Y = 56f
    }
}
