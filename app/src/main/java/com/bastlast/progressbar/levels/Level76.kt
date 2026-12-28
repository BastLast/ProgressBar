package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin

/** A third padlock, larger still. Its code opens nothing: it was never locked, and its shackle comes when pulled. */
class Level76 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene76, step = ::step, draw = { paint() }, touch = ::touch) }
    private val digits = IntArray(4)

    /** How far each digit still has to roll, from 1 to 0. */
    private val rolls = FloatArray(4)

    /** How far the shackle is pulled: 1 is out, below 0 it is pushed in. */
    private var pulled = 0f
    private var from: Float? = null
    private var open = 0f
    private var isOpen = false
    private var jolt = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Higher than usual, for a padlock this large
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> { verticalBias = 0.25f }
        number.textSize = 64f
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        if (isOpen) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val digit = digits.indices.firstOrNull { abs(finger.x - digitX(it)) < SPACING / 2 && abs(finger.y - BODY_Y) < BODY / 2 }
                if (digit != null) {
                    digits[digit] = (digits[digit] + 1) % 10
                    rolls[digit] = 1f
                    jolt = 1f
                    play(touchSound)
                } else if (abs(finger.x) < LEG + 50 && finger.y < BODY_Y - BODY / 2 + 8 && finger.y > -10) {
                    from = finger.y
                }
            }
            MotionEvent.ACTION_MOVE -> from?.let {
                pulled = ((it - finger.y) / PULL).coerceIn(-0.5f, 1f)
                if (pulled == 1f) {
                    isOpen = true
                    from = null
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> from = null
        }
    }

    private fun step(seconds: Float) {
        jolt *= exp(-seconds * 4)
        rolls.indices.forEach { rolls[it] = (rolls[it] - seconds / 0.14f).coerceAtLeast(0f) }
        if (isOpen) {
            open += seconds / OPENING_SECONDS
            if (open >= 1) filled = FULL
        } else if (from == null) {
            pulled = pulled.towards(0f, 18f, seconds)
        }
    }

    private fun digitX(index: Int) = (index - 1.5f) * SPACING

    private fun Canvas.paint() {
        shackle()
        val top = BODY_Y - BODY / 2
        drawRoundRect(-WIDTH / 2, top, WIDTH / 2, BODY_Y + BODY / 2, 26f, 26f, scene.solid(scene.fill))
        // The hole its loose leg should be in
        drawRoundRect(LEG - 15, top - 12, LEG + 15, top + 9, 7f, 7f, scene.solid(scene.ground))
        digits.forEachIndexed { index, digit -> digit(RectF(digitX(index) - 31, BODY_Y - 34, digitX(index) + 31, BODY_Y + 34), digit, rolls[index]) }
    }

    /** It hangs by its left leg. The other is cut short: daylight shows between it and the lock. */
    private fun Canvas.shackle() {
        val isIdle = from == null && !isOpen
        val sway = if (isIdle) sin(scene.time * 1.8f).coerceAtLeast(0f) * 1.6f + sin(scene.time * 26) * jolt * 3 else 0f
        val lift = pulled * LIFT + if (isIdle) abs(sin(scene.time * 24)) * jolt * 5 else 0f
        withRotation(-sway + open * OPEN_DEGREES, -LEG, BODY_Y - BODY / 2) {
            val shape = Path().apply {
                moveTo(-LEG, BODY_Y - lift.coerceAtMost(0f))
                lineTo(-LEG, ARCH_Y - lift)
                arcTo(-LEG, ARCH_Y - LEG - lift, LEG, ARCH_Y + LEG - lift, 180f, 180f, false)
                lineTo(LEG, SHORT_Y - lift)
            }
            drawPath(shape, scene.line(scene.ink, 20f).apply { strokeCap = Paint.Cap.BUTT })
            scene.line(scene.ink, 1f).strokeCap = Paint.Cap.ROUND
        }
    }

    private fun Canvas.digit(box: RectF, digit: Int, roll: Float) {
        drawRoundRect(box, 14f, 14f, scene.solid(scene.ground))
        drawRoundRect(box, 14f, 14f, scene.line(scene.ink, 3f))
        withClip(box) {
            val writing = scene.lettering(scene.ink, 40f)
            drawText(digit.toString(), box.centerX(), box.centerY() + 14 + roll * 64, writing)
            if (roll > 0) drawText(((digit + 9) % 10).toString(), box.centerX(), box.centerY() + 14 - (1 - roll) * 64, writing)
        }
    }

    private companion object {
        const val WIDTH = 330f
        const val BODY = 98f
        const val BODY_Y = 186f
        const val SPACING = 76f
        const val LEG = 58f
        const val ARCH_Y = 98f

        /** Where the loose leg stops, well above the lock. */
        const val SHORT_Y = 116f
        const val PULL = 56f
        const val LIFT = 26f
        const val OPEN_DEGREES = -38f
        const val OPENING_SECONDS = 0.45f
    }
}
