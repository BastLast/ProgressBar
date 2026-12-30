package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.min

/** The bar is a rubber band: pull it far, and let go. Not far enough, it fills a little and empties at once. */
class RubberBand : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene79, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the band is held along the bar, how far it is pulled, and how fast it comes back. */
    private var along = 0f
    private var pulled = 0f
    private var speed = 0f
    private var grip: Float? = null
    private var wasFar = false

    private var amount = 0f
    private var untilTwang = 0.5f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    /** How far to pull, downwards or upwards: the edges of the screen belong to Android. */
    private fun farEnough() = min(scene.dp(FAR_DP), (if (pulled > 0) scene.edges.bottom else -scene.edges.top) - scene.dp(EDGE_DP))

    private fun strength() = (abs(pulled) / farEnough()).coerceAtMost(1f)

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.y) < scene.dp(GRIP_DP)) {
                // Caught while it still swings, it starts again from its rest: small pulls must not add up
                grip = finger.y
                pulled = 0f
                speed = 0f
                hold(finger)
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                pulled = (finger.y - it).coerceIn(scene.edges.top, scene.edges.bottom)
                hold(finger)
            }
            MotionEvent.ACTION_UP -> if (grip != null) letGo()
            MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun hold(finger: PointF) {
        along = finger.x.coerceIn(-scene.reach + 60, scene.reach - 60)
        val isFar = strength() == 1f
        if (isFar && !wasFar) bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        wasFar = isFar
    }

    private fun letGo() {
        grip = null
        untilTwang = TWANG_EVERY
        val strength = strength()
        if (strength == 1f) {
            amount = FULL.toFloat()
            filled = FULL
        } else if (strength > TOUCHED) {
            amount = strength * HIGHEST
            filled = amount.toInt()
        }
    }

    private fun step(seconds: Float) {
        if (grip != null) {
            return
        }
        // In small steps, or a slow phone would make it swing wider and wider
        repeat(STEPS) {
            speed += (-pulled * STIFFNESS - speed * DAMPING) * seconds / STEPS
            pulled += speed * seconds / STEPS
        }
        along = along.towards(0f, 3f, seconds)
        untilTwang -= seconds
        if (untilTwang <= 0) {
            untilTwang = TWANG_EVERY
            speed += TWANG
        }
        if (amount > 0 && amount < FULL) {
            amount = (amount - EMPTYING * seconds).coerceAtLeast(0f)
            filled = amount.toInt()
        }
    }

    private fun Canvas.paint() {
        val end = scene.reach - 8
        val band = Path().apply {
            moveTo(-end, 0f)
            cubicTo((along - end) / 2, pulled * 0.5f, along - (along + end) * 0.3f, pulled, along, pulled)
            cubicTo(along + (end - along) * 0.3f, pulled, (along + end) / 2, pulled * 0.5f, end, 0f)
        }
        // Thinner as it is stretched
        val thickness = scene.dp(16) * (1 - 0.35f * strength())
        drawPath(band, scene.line(scene.ground, thickness + 10))
        drawPath(band, scene.line(scene.track, thickness))
        if (amount > 0) {
            val measure = PathMeasure(band, false)
            val part = Path().also { measure.getSegment(0f, measure.length * amount / FULL, it, true) }
            drawPath(part, scene.line(scene.fill, thickness))
        }
        // What it is tied to
        for (side in listOf(-1, 1)) {
            drawCircle(side * end, 0f, scene.dp(6), scene.solid(scene.ink))
        }
    }

    private companion object {
        const val FAR_DP = 120
        const val EDGE_DP = 48
        const val GRIP_DP = 52
        const val TOUCHED = 0.12f
        const val HIGHEST = 70
        const val EMPTYING = 60
        const val STEPS = 4
        const val STIFFNESS = 1_600f
        const val DAMPING = 5f
        const val TWANG = 420f
        const val TWANG_EVERY = 3f
    }
}
