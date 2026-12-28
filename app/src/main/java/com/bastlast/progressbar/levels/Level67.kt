package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.animation.CycleInterpolator
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withClip
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/** A plaster on a bar already full. Pulled slowly it stretches and sticks again: it has to be torn off. */
class Level67 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene67, step = ::step, draw = { paint() }, touch = ::touch) }
    private val whole = Path().apply { addRoundRect(-HALF, -HIGH, HALF, HIGH, 34f, 34f, Path.Direction.CW) }

    /** How far its corner, at the top right, was pulled from its place. */
    private val pull = PointF(-LOOSE, LOOSE * 0.7f)
    private val from = PointF()
    private var isHeld = false
    private var isTorn = false

    /** Where the finger was lately, and when: it is the last moments that are fast or slow. */
    private val trail = ArrayDeque<Pair<PointF, Long>>()
    private var needed = SPEED_DP
    private var now = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            height = resources.displayMetrics.density.times(THICKNESS_DP).toInt()
            // Lower than usual, for the plaster not to touch the number
            verticalBias = 0.54f
        }
        bar.progress = FULL
        scene
    }

    /** When the finger moved, not when it is known: on a phone out of breath, a slow finger would seem to leap. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        now = event.eventTime
        return super.dispatchTouchEvent(event)
    }

    private fun touch(action: Int, finger: PointF) {
        if (isTorn) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                isHeld = finger.x > HALF - GRIP && finger.x < HALF + GRIP / 2 && finger.y > -HIGH - GRIP / 2 && finger.y < HIGH + GRIP / 4
                from.set(finger)
                trail.clear()
                remember(finger)
            }
            MotionEvent.ACTION_MOVE -> if (isHeld) drag(finger)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (isHeld) {
                // The end of a quick gesture may only be known here
                if (action == MotionEvent.ACTION_UP) drag(finger)
                if (isTorn) return
                isHeld = false
                if (hypot(pull.x, pull.y) > HURTING) hurt()
            }
        }
    }

    private fun remember(finger: PointF) {
        trail.addLast(PointF(finger.x, finger.y) to now)
        while (now - trail.first().second > LATELY_MS && trail.size > 2) trail.removeFirst()
    }

    private fun drag(finger: PointF) {
        remember(finger)
        val x = (finger.x - from.x).coerceAtMost(-1f)
        val y = finger.y - from.y
        val (before, then) = trail.first()
        val seconds = (now - then).coerceAtLeast(MOVE_MS) / 1000f
        val speed = hypot(finger.x - before.x, finger.y - before.y) / scene.dp(1) / seconds
        if (hypot(x, y) > scene.dp(FAR_DP) && speed > needed) {
            isTorn = true
            isHeld = false
            play(Sound.PEEL, 1.6f)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        }
        // The further, the harder: it never comes off this way
        val length = hypot(x, y).coerceAtLeast(1f)
        val given = LOOSE + STRETCH * (1 - exp(-length / STRETCH))
        pull.set(x / length * given, y / length * given * 0.7f)
    }

    /** It sticks again, and the number winces. Every try makes the next one easier. */
    private fun hurt() {
        needed = max(needed * 0.8f, SLOWEST_DP)
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        number.animate().translationX(number.width * 0.05f).setInterpolator(CycleInterpolator(3f)).setDuration(WINCE_MS).withEndAction { number.translationX = 0f }
    }

    private fun step(seconds: Float) {
        if (isTorn) {
            val length = hypot(pull.x, pull.y)
            val further = 1 + TEARING * seconds / length
            pull.set(pull.x * further, pull.y * exp(-seconds * 4))
            if (pull.x < -6 * HALF) filled = FULL
        } else if (!isHeld) {
            val loose = LOOSE + sin(scene.time * 2.4f).coerceAtLeast(0f) * 14
            pull.set(pull.x.towards(-loose, 9f, seconds), pull.y.towards(loose * 0.7f, 9f, seconds))
        }
    }

    private fun Canvas.paint() {
        val length = hypot(pull.x, pull.y)
        val x = pull.x / length
        val y = pull.y / length
        val middleX = HALF + pull.x / 2
        val middleY = -HIGH + pull.y / 2
        // What is on the side of the corner is folded over the rest
        val beyond = Path().apply {
            addRect(-FARTHEST, -FARTHEST, 0f, FARTHEST, Path.Direction.CW)
            transform(Matrix().apply {
                setRotate(Math.toDegrees(atan2(y, x).toDouble()).toFloat())
                postTranslate(middleX, middleY)
            })
        }
        val stuck = Path(whole).apply { op(beyond, Path.Op.DIFFERENCE) }
        val flap = Path(whole).apply {
            op(beyond, Path.Op.INTERSECT)
            val shift = 2 * (middleX * x + middleY * y)
            transform(Matrix().apply {
                setValues(floatArrayOf(1 - 2 * x * x, -2 * x * y, shift * x, -2 * x * y, 1 - 2 * y * y, shift * y, 0f, 0f, 1f))
            })
        }
        drawPath(stuck, scene.line(scene.ground, 10f))
        withClip(stuck) { cloth() }
        drawPath(stuck, scene.line(scene.ink, 3f))
        drawPath(flap, scene.line(scene.ground, 8f))
        drawPath(flap, scene.solid(scene.shade(0.74f)))
        drawPath(flap, scene.line(scene.ink, 3f))
    }

    private fun Canvas.cloth() {
        drawRect(-HALF, -HIGH, HALF, HIGH, scene.solid(scene.shade(0.26f)))
        for (side in listOf(-1, 1)) {
            for (column in 0..4) {
                for (row in -1..1) {
                    drawCircle(side * (HALF - 40 - column * 26f), row * 24f, 3.6f, scene.solid(scene.ground))
                }
            }
        }
        // The pad, which nothing sticks to
        drawRoundRect(-PAD, -HIGH + 9, PAD, HIGH - 9, 12f, 12f, scene.solid(scene.shade(0.42f)))
    }

    private companion object {
        const val HALF = 240f
        const val HIGH = 48f
        const val PAD = 76f
        const val THICKNESS_DP = 30
        const val GRIP = 100f

        /** How much of the corner is loose from the start. */
        const val LOOSE = 34f
        const val STRETCH = 170f
        const val HURTING = 60f
        const val SPEED_DP = 900f
        const val SLOWEST_DP = 380f
        const val FAR_DP = 130
        const val LATELY_MS = 120L
        const val MOVE_MS = 16L
        const val WINCE_MS = 380L
        const val TEARING = 3600f
        const val FARTHEST = 3000f
    }
}
