package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max

/**
 * The bar is full already, but ill in bed, with a plaster on. Pulled slowly it stretches and sticks again, and the bar
 * suffers for nothing: it has to be torn off.
 *
 * HARDCORE: there are three of them, which do not come off from the same side; faster, and one that hurts is a fall.
 */
class Plaster : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene67, step = ::step, draw = { paint() }, touch = ::touch) }
    private val ward by lazy { Ward(scene) }
    private val strips by lazy { if (isHard) List(3) { Strip(scene, (it - 1) * 170f, 66f, it % 2 == 1) } else listOf(Strip(scene, 0f, HALF, false)) }
    override val fuse = 15

    /** The one the finger took, and from where. */
    private var held: Strip? = null
    private val from = PointF()

    /** Where the finger was lately, and when: it is the last moments that are fast or slow. */
    private val trail = ArrayDeque<Pair<PointF, Long>>()
    private var needed = SPEED_DP
    private var now = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        needed = hard(SPEED_DP, 1_100f)
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            height = resources.displayMetrics.density.times(THICKNESS_DP).toInt()
            // Lower than usual, for the plaster not to touch the number
            verticalBias = 0.54f
        }
        bar.progress = FULL
        // Under the bar, which lies in it
        ward.show(this)
        scene
    }

    /** When the finger moved, not when it is known: on a phone out of breath, a slow finger would seem to leap. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        now = event.eventTime
        return super.dispatchTouchEvent(event)
    }

    private fun touch(action: Int, finger: PointF) {
        ward.fears = finger
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                held = strips.filter { !it.isTorn && it.isTaken(finger) }.minByOrNull { abs(it.corner - finger.x) }
                from.set(finger)
                trail.clear()
                remember(finger)
            }
            MotionEvent.ACTION_MOVE -> held?.let { drag(it, finger) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                ward.fears = null
                // The end of a quick gesture may only be known here
                if (action == MotionEvent.ACTION_UP) held?.let { drag(it, finger) }
                if (held?.isHurting == true) hurt()
                held = null
            }
        }
    }

    private fun remember(finger: PointF) {
        trail.addLast(PointF(finger.x, finger.y) to now)
        while (now - trail.first().second > LATELY_MS && trail.size > 2) trail.removeFirst()
    }

    private fun drag(strip: Strip, finger: PointF) {
        remember(finger)
        val x = (finger.x - from.x) * strip.side
        val y = finger.y - from.y
        val (before, then) = trail.first()
        val seconds = (now - then).coerceAtLeast(MOVE_MS) / 1000f
        val speed = hypot(finger.x - before.x, finger.y - before.y) / scene.dp(1) / seconds
        strip.stretch(x.coerceAtMost(-1f), y)
        if (x < 0 && hypot(x, y) > scene.dp(hard(FAR_DP, 90)) && speed > needed) {
            strip.isTorn = true
            held = null
            ward.surprise()
            play(Sound.PEEL, 1.6f)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        }
    }

    /** It sticks again, and the bar winces. Every try makes the next one easier. */
    private fun hurt() {
        if (isHard) {
            fall()
            return
        }
        needed = max(needed * 0.8f, SLOWEST_DP)
        ward.hurt()
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
    }

    private fun step(seconds: Float) {
        strips.forEach { it.live(seconds, it === held) }
        ward.live(seconds, strain = held?.strain ?: 0f, isCured = strips.all { it.isTorn })
        if (strips.all { it.isGone }) filled = FULL
    }

    private fun Canvas.paint() {
        ward.face(this)
        strips.forEach { it.draw(this) }
    }

    private companion object {
        const val HALF = 240f
        const val THICKNESS_DP = 30
        const val SPEED_DP = 900f
        const val SLOWEST_DP = 350f
        const val FAR_DP = 130
        const val LATELY_MS = 120L
        const val MOVE_MS = 16L
    }
}
