package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Matrix
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withScale
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/**
 * Bubble wrap: nineteen bubbles for a bar of twenty. The last one is the loop of a digit of the number, and what was
 * wrapped points its nose at it once it is free: see [SausageDog].
 *
 * Its hard version: the bubbles swell up again, one after the other. They have to be all flat at once.
 */
class BubbleWrap : Level() {
    private class Bubble(val x: Float, val y: Float) {
        var isFlat = false
        var flatFor = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene68, step = ::step, draw = { paint() }, touch = { action, _ -> touch(action) }) }
    private val dog by lazy { SausageDog(scene) }
    override val fuse = 25

    /** They pop higher and higher. */
    override val stepSound = Sound.CLICK
    private val bubbles = List(19) { if (it < 10) Bubble((it - 4.5f) * PITCH, FIRST_ROW) else Bubble((it - 14) * PITCH, SECOND_ROW) }

    /** Every one burst once: what they held is free. */
    private var isFree = false

    private val landing = PointF()

    /** Where the finger that slides was. */
    private val before = PointF()

    /** The loops of the number, in the font of this phone, and the largest: where it is, and where it may be pressed. */
    private val loops by lazy { findLoops() }
    private val loop by lazy { loops.maxBy { bounds(it).height() } }

    @VisibleForTesting
    internal val hidden: RectF by lazy {
        bounds(loop).apply {
            val more = max(scene.dp(24) - minOf(width(), height()) / 2, 14f)
            inset(-more, -more)
        }
    }
    private var hiddenJolt = 0f
    private var isHiddenFlat = false

    /** Seconds since the last burst. */
    private var alone = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    /** The scene only tells where the first finger is, and bubbles are burst with all of them. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        landing.set(event.getX(event.actionIndex), event.getY(event.actionIndex))
        return super.dispatchTouchEvent(event)
    }

    private fun touch(action: Int) {
        if (action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_POINTER_DOWN) {
            press(scene.toX(landing.x), scene.toY(landing.y))
        } else if (action == MotionEvent.ACTION_MOVE) {
            slide(scene.toX(landing.x), scene.toY(landing.y))
        }
    }

    /** A finger that slides bursts all those on its way, however far it went since it was last heard of. */
    private fun slide(x: Float, y: Float) {
        val steps = (hypot(x - before.x, y - before.y) / 20).toInt() + 1
        for (step in 1..steps) {
            val way = step / steps.toFloat()
            at(before.x + (x - before.x) * way, before.y + (y - before.y) * way)?.takeIf { !it.isFlat && !isFree }?.let(::burst)
        }
        before.set(x, y)
    }

    private fun at(x: Float, y: Float) = bubbles.minBy { hypot(it.x - x, it.y - y) }.takeIf { hypot(it.x - x, it.y - y) < PITCH * 0.6f }

    private fun press(x: Float, y: Float) {
        before.set(x, y)
        dog.finger = x
        val bubble = at(x, y)
        when {
            bubble != null && !isFree -> if (bubble.isFlat) {
                dog.jolts[bubbles.indexOf(bubble)] = 1f
                play(Sound.PRESS, 0.6f, 0.6f)
            } else {
                burst(bubble)
            }
            !hidden.contains(x, y) || isHiddenFlat -> Unit
            isFree -> {
                isHiddenFlat = true
                hiddenJolt = 1f
                dog.isHappy = true
                burst()
            }
            // Something there is soft
            else -> number.animate().scaleX(1.06f).scaleY(0.93f).setDuration(80).withEndAction { number.animate().scaleX(1f).scaleY(1f).duration = 120 }
        }
    }

    private fun burst(bubble: Bubble) {
        bubble.isFlat = true
        bubble.flatFor = 0f
        dog.finger = bubble.x
        dog.burst(bubbles.indexOf(bubble))
        isFree = bubbles.all { it.isFlat }
        dog.isFree = isFree
        burst()
    }

    private fun burst() {
        alone = 0f
        scene.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
        filled = (bubbles.count { it.isFlat } + if (isHiddenFlat) 1 else 0) * 5
    }

    /** It is seen to swell before it is whole again. */
    private fun swell(seconds: Float) = bubbles.filter { it.isFlat }.forEach {
        it.flatFor += seconds
        dog.air[bubbles.indexOf(it)] = ((it.flatFor - FLAT_SECONDS) / SWELLING_SECONDS).coerceIn(0f, 1f) * 0.94f
        if (it.flatFor > FLAT_SECONDS + SWELLING_SECONDS) {
            it.isFlat = false
            dog.air[bubbles.indexOf(it)] = 1f
            filled = bubbles.count { one -> one.isFlat } * 5
        }
    }

    private fun step(seconds: Float) {
        alone += seconds
        if (isHard && !isFree) swell(seconds)
        dog.step(seconds)
        hiddenJolt = (hiddenJolt - seconds * 4).coerceAtLeast(0f)
    }

    private fun bounds(path: Path) = RectF().also {
        @Suppress("DEPRECATION")
        path.computeBounds(it, true)
    }

    /** The closed holes of the digits that have a round one, as the font draws them. */
    private fun findLoops(): List<Path> {
        val text = number.text.toString()
        val toScene = Matrix().apply {
            setScale(1 / scene.unit, 1 / scene.unit)
            postTranslate(scene.toX(0f), scene.toY(0f))
        }
        return text.indices.filter { text[it] in "0689" }.flatMap { index ->
            val x = number.left + number.totalPaddingLeft + number.layout.getPrimaryHorizontal(index)
            val digit = Path().also { number.paint.getTextPath(text, index, index + 1, x, (number.top + number.baseline).toFloat(), it) }
            digit.transform(toScene)
            val contours = mutableListOf<Path>()
            val measure = PathMeasure(digit, true)
            do {
                contours += Path().also { measure.getSegment(0f, measure.length, it, true); it.close() }
            } while (measure.nextContour())
            contours.filter { hole -> contours.any { it !== hole && bounds(it).contains(bounds(hole)) } }
        }
    }

    private fun Canvas.paint() {
        dog.draw(this)
        number()
    }

    /** Its loops shine a little from the start; once it is the only one left, the largest swells. */
    private fun Canvas.number() {
        if (isHiddenFlat || isFree) {
            val ready = (alone / READY_SECONDS).coerceIn(0f, 1f)
            val beat = max(0f, sin(alone * 4.5f)) * ready
            bubble(loop, if (isHiddenFlat) 0.84f else 0.55f + ready * 0.5f + beat * 0.22f, isHiddenFlat, hiddenJolt)
        } else {
            loops.forEach { shine(bounds(it), 0.75f) }
        }
    }

    private fun Canvas.bubble(shape: Path, size: Float, isFlat: Boolean, jolt: Float) {
        val box = bounds(shape)
        withScale(size, size, box.centerX(), box.centerY()) {
            if (isFlat) {
                drawPath(shape, scene.line(scene.shade(0.5f), 2.5f).apply { pathEffect = DashPathEffect(floatArrayOf(5f, 6f), 0f) })
                scene.line(scene.ink, 1f).pathEffect = null
                // What is left of the plastic
                drawLine(box.centerX() - 6, box.centerY() + 3, box.centerX() + 5, box.centerY() - 3, scene.line(scene.shade(0.5f), 2f))
            } else {
                drawPath(shape, scene.solid(scene.ground))
                drawPath(shape, scene.solid(scene.fill.faded(0.24f)))
                drawPath(shape, scene.line(scene.fill, 3f))
                shine(box, 1f)
            }
        }
        if (isFlat && jolt > 0) {
            drawCircle(box.centerX(), box.centerY(), box.width() / 2 * (1.35f - jolt * 0.4f), scene.line(scene.ink.faded(jolt * 0.8f), 3f))
        }
    }

    /** The light of a window on something round. */
    private fun Canvas.shine(box: RectF, opacity: Float) {
        val inside = RectF(box).apply { inset(box.width() * 0.22f, box.height() * 0.22f) }
        val thick = (box.width() * 0.09f).coerceIn(2.2f, 5f)
        drawArc(inside, 185f, 70f, false, scene.line(scene.ink.faded(opacity), thick))
        drawCircle(inside.right - thick / 2, inside.bottom - thick / 2, thick * 0.55f, scene.solid(scene.ink.faded(opacity * 0.7f)))
    }

    internal companion object {
        @VisibleForTesting
        const val PITCH = SausageDog.PITCH

        @VisibleForTesting
        const val FIRST_ROW = SausageDog.FIRST_ROW

        @VisibleForTesting
        const val SECOND_ROW = SausageDog.SECOND_ROW

        /** How long a bubble stays flat in the hard version, then takes to swell. */
        private const val FLAT_SECONDS = 1.8f
        private const val SWELLING_SECONDS = 1f

        /** How long before the hidden one is as swollen as the others. */
        private const val READY_SECONDS = 5f
    }
}
