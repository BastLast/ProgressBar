package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin

/**
 * The bar is a zip, to be closed. It bites a thread on the way, twice: pulling harder does nothing, it has to go
 * back a little first, as on a coat.
 */
class ZipFastener : Level() {
    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene78, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the slider is, from 0 on the left to 1. */
    @VisibleForTesting
    internal var place = START
        private set

    /** How many threads are behind, and whether the next one is bitten. */
    private var freed = 0

    @VisibleForTesting
    internal var isStuck = false
        private set

    /** Where the finger took it, or null. */
    private var held: Float? = null

    /** How hard it is pulled while stuck, from 0 to 1, and whether that was already felt as a mistake. */
    private var strain = 0f
    private var isHurt = false

    /** How far its tab leans behind the movement, and the last tooth heard. */
    private var lean = 0f
    private var last = START
    private var tooth = 0

    /** Seconds since the thread sprang out. */
    private var sprung = 9f

    private val x get() = (place * 2 - 1) * scene.reach

    @VisibleForTesting
    internal val sliderX get() = x

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        // Lower than usual, for the open zip not to touch the number
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> { verticalBias = 0.54f }
        scene
    }

    /** The zip has a noise of its own. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.STEP) super.play(sound, speed, share)
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> held = (finger.x - x).takeIf { abs(it) < GRIP && finger.y > -GRIP && finger.y < TAB + GRIP }
            MotionEvent.ACTION_MOVE -> held?.let { drag(((finger.x - it) / scene.reach + 1) / 2) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                held = null
                strain = 0f
                isHurt = false
            }
        }
    }

    private fun drag(goal: Float) {
        if (filled == FULL) {
            return
        }
        val thread = THREADS.getOrNull(freed)
        if (isStuck && thread != null && goal < thread - BACK) {
            // Far enough: the thread springs out
            isStuck = false
            freed++
            sprung = 0f
            strain = 0f
            isHurt = false
            play(Sound.PEEL, 1.8f)
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        }
        val limit = THREADS.getOrNull(freed) ?: 1f
        if (goal > limit && freed < THREADS.size) {
            if (!isStuck) {
                isStuck = true
                play(Sound.KNOCK, 1.5f)
                scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            }
            strain = ((goal - limit) / FORCED).coerceIn(0f, 1f)
            if (strain == 1f && !isHurt) {
                isHurt = true
                shake()
            }
        } else {
            strain = 0f
            if (goal < limit - 0.02f) isHurt = false
        }
        place = goal.coerceIn(START, limit)
        val teeth = (place * scene.reach * 2 / TOOTH).toInt()
        if (teeth / 3 != tooth / 3) play(Sound.CLICK, if (place > last) 1.7f else 1.4f, 0.35f)
        tooth = teeth
        filled = if (place > 0.985f) FULL else (place * FULL).toInt()
    }

    private fun step(seconds: Float) {
        sprung += seconds
        val speed = (place - last) / seconds.coerceAtLeast(0.001f)
        last = place
        lean = lean.towards((speed * 60).coerceIn(-50f, 50f) - strain * 24, 10f, seconds)
    }

    /** How far each side is from the middle, there. */
    private fun gap(there: Float) = if (there <= x) 0f else OPEN * (1 - exp(-(there - x) / 110)) * (1 - 0.25f * strain)

    private fun Canvas.paint() {
        val reach = scene.reach
        // What is closed is the bar
        if (x > -reach) {
            drawLine(-reach + WIDE / 2, 0f, x.coerceAtLeast(-reach + WIDE / 2), 0f, scene.line(scene.fill, WIDE))
        }
        if (filled < FULL) {
            sides()
            teeth()
            thread()
            slider()
        }
    }

    private fun Canvas.sides() {
        for (side in listOf(-1, 1)) {
            val tape = Path().apply {
                moveTo(x, side * WIDE / 4)
                var there = x
                while (there < reach()) {
                    there = (there + 12).coerceAtMost(reach())
                    lineTo(there, side * (gap(there) + WIDE / 4))
                }
            }
            drawPath(tape, scene.line(scene.shade(0.28f), WIDE / 2 + 3))
        }
    }

    private fun reach() = scene.reach - 6

    /** One side then the other, as they bite. */
    private fun Canvas.teeth() {
        var there = -scene.reach + 12
        var side = 1
        while (there < reach()) {
            if (there < x) {
                drawLine(there, side * 5f, there, side * -2f, scene.line(scene.ground.faded(0.55f), 3.5f))
            } else {
                val y = side * gap(there)
                drawLine(there, y, there, y - side * 6, scene.line(scene.shade(0.85f), 4.5f))
            }
            there += TOOTH
            side = -side
        }
    }

    /** Seen once it is bitten; then it flies off. */
    private fun Canvas.thread() {
        val seen = if (isStuck) 1f else 1 - sprung / 0.5f
        if (seen <= 0) {
            return
        }
        val at = (THREADS[if (isStuck) freed else freed - 1] * 2 - 1) * scene.reach
        val fly = if (isStuck) 0f else (1 - seen) * 60
        val curl = Path().apply {
            moveTo(at + 6, -4f)
            cubicTo(at + 22 + strain * 10, -30f, at + 44, -4f, at + 40, -34f)
            cubicTo(at + 38, -52f, at + 58, -52f, at + 62, -40f)
        }
        withTranslation(fly * 0.5f, -fly) { drawPath(curl, scene.line(scene.ink.faded(seen), 3f)) }
    }

    private fun Canvas.slider() = withTranslation(x + sin(scene.time * 60) * strain * 2.5f, 0f) {
        val body = Path().apply {
            moveTo(-20f, -10f)
            lineTo(8f, -19f)
            quadTo(20f, -20f, 20f, -10f)
            lineTo(20f, 10f)
            quadTo(20f, 20f, 8f, 19f)
            lineTo(-20f, 10f)
            close()
        }
        withRotation(lean + sin(scene.time * 2.2f) * 2, 2f, 4f) {
            drawRoundRect(-9f, 0f, 13f, TAB, 11f, 11f, scene.line(scene.ground, 12f))
            drawRoundRect(-9f, 0f, 13f, TAB, 11f, 11f, scene.line(scene.ink, 6f))
        }
        drawPath(body, scene.line(scene.ground, 10f))
        drawPath(body, scene.solid(scene.ink))
        drawPath(body, scene.line(scene.ink, 4f))
        drawLine(-6f, 0f, 8f, 0f, scene.line(scene.ground, 4f))
    }

    internal companion object {
        private const val START = 0.03f

        @VisibleForTesting
        val THREADS = listOf(0.47f, 0.8f)

        /** How far to go back for the thread to come out, and how much further to pull for nothing. */
        @VisibleForTesting
        const val BACK = 0.08f
        private const val FORCED = 0.12f

        private const val WIDE = 16f
        private const val OPEN = 46f
        private const val TOOTH = 13f
        private const val TAB = 58f
        private const val GRIP = 44f
    }
}
