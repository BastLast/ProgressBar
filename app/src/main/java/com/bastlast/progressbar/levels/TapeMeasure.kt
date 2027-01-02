package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.random.Random

/**
 * The bar is a measuring tape, which winds back as soon as it is let go. Its case has a brake; see [TapeSnake] for what
 * is measured.
 *
 * In the hard version there are three lengths to read, one after the other, and a tape that winds back is a fall.
 */
class TapeMeasure : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene39, step = ::step, draw = { snake.draw(this) }, touch = ::touch) }
    private val snake by lazy { TapeSnake(scene) }
    override val fuse = 30

    /** How much of the tape is out. */
    private var out = 0f
    private var grip: Float? = null
    private var braked = false

    /** Where it was let go, to clack the harder. */
    private var winding = 0f

    private val mouth get() = snake.mouth

    @VisibleForTesting
    internal val length get() = scene.reach - mouth

    /** Where the tape has to stop, as parts of the whole; the last one alone in the game itself. */
    @VisibleForTesting
    internal val marks by lazy { hard(floatArrayOf(1f), floatArrayOf(0.26f + 0.16f * Random.nextFloat(), 0.56f + 0.18f * Random.nextFloat(), 1f)) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        scene.isVisible = true
        scene.outlives = true
        if (isHard) snake.marks = marks
    }

    /** The tape is not the bar yet: it says nothing until it holds. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (isHard || sound != Sound.STEP) super.play(sound, speed, share)
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (isOnTheBrake(finger)) brake() else if (abs(finger.x - mouth - out) < REACH && abs(finger.y) < REACH) {
                grip = finger.x - out
            }
            MotionEvent.ACTION_MOVE -> grip?.let { out = (finger.x - it).coerceIn(0f, length) }
            // The other hand may push it
            MotionEvent.ACTION_POINTER_DOWN -> if (isOnTheBrake(scene.another)) brake()
            MotionEvent.ACTION_POINTER_UP -> if (scene.lifted == 0) letGo()
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> letGo()
        }
    }

    private fun isOnTheBrake(finger: PointF) = finger.x < mouth - 12 && finger.y < CASE_TOP + 30 && finger.y > CASE_TOP - 65

    private fun brake() {
        braked = !braked
        play(Sound.CLICK)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        if (!braked) winding = out / length
    }

    private fun letGo() {
        if (grip == null) return
        grip = null
        winding = out / length
        if (isHard && braked) read()
    }

    /** Let go on the mark that is asked for: it is read, and the next one is lit. */
    private fun read() {
        val mark = marks.getOrNull(snake.stopped) ?: return
        if (abs(out - mark * length) > CLOSE) return
        out = mark * length
        snake.stopped++
        play(Sound.CLICK)
        filled = if (snake.stopped == marks.size) FULL else snake.stopped * FULL / marks.size
    }

    private fun step(seconds: Float) {
        if (grip == null && !isHard && braked && out > length * LONG_ENOUGH) {
            out = length
            filled = FULL
        } else if (grip == null && !braked && out > 0) {
            out = (out - REWIND * seconds).coerceAtLeast(0f)
            if (isHard && winding > SLIP) fall()
            if (out == 0f && winding > 0.15f) {
                snake.slap(winding)
                play(Sound.CLICK)
                if (!isHard) shake()
            }
        }
        if (!isHard) filled = (out / length * FULL).toInt().coerceAtMost(FULL - 1)
        snake.out = out / length
        snake.pushed = snake.pushed.towards(if (braked) 1f else 0f, 22f, seconds)
        snake.isDone = filled == FULL
        snake.step(seconds)
    }

    private companion object {
        const val CASE_TOP = -58f
        const val REACH = 56f
        const val LONG_ENOUGH = 0.96f

        /** How near a mark is near enough, and how much of the tape may slip back before that is one. */
        const val CLOSE = 16f
        const val SLIP = 0.06f

        /** Units per second: nobody is as fast. */
        const val REWIND = 1500f
    }
}
