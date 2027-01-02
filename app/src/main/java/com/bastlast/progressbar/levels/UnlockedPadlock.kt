package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * A third padlock, larger still, on a gate that stands alone in a meadow. Its code opens nothing: it was never locked, and its shackle comes when pulled.
 * It looks closed, but each digit turned makes the shackle jump, as only a loose one would.
 *
 * HARDCORE: it locks itself again and again. It is only to be pulled while its shackle is up: pulled while it is locked,
 * it is a fall.
 */
class UnlockedPadlock : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene76, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val gate by lazy { Gate(scene, isFenced = isHard) }
    private val digits = IntArray(4)

    /** How far each digit still has to roll, from 1 to 0. */
    private val rolls = FloatArray(4)

    /** How far the finger holds the shackle up, from 0 to 1, and where it took it. */
    private var pulled = 0f
    private var from: Float? = null

    /** How high the shackle is, and how fast it goes up: let go, it falls. */
    private var lift = 0f
    private var speed = 0f
    private var turns = 0
    private var hasRefused = false
    private var open = 0f
    private var isOpen = false

    override val fuse = 40

    /** Whether it is unlocked for now, and for how many seconds more it stays as it is. */
    @VisibleForTesting
    internal var isLoose = false
        private set
    private var stays = 1.6f

    /** Whether it was loose since the hand took it. */
    private var holds = false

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
                    play(touchSound)
                    if (!isHard) jump(LOWEST + turns++)
                    if (!hasRefused && digits.takeLast(2).joinToString("") == number.text.toString()) refuse()
                } else if (abs(finger.x) < LEG + 50 && finger.y < BODY_Y - BODY / 2 + 8 && finger.y > -10) {
                    from = finger.y
                    if (!isHard) jump(LOWEST)
                }
            }
            MotionEvent.ACTION_MOVE -> from?.let {
                pulled = ((it - finger.y) / PULL).coerceIn(0f, 1f)
                // Taken in time, it is held: the hand may end its move
                holds = holds || isLoose
                if (isHard && !holds) {
                    resist()
                } else if (pulled == 1f) {
                    isOpen = true
                    isSettled = true
                    play(Sound.CLICK)
                    scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                    lift = LIFT
                    from = null
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                from = null
                pulled = 0f
                holds = false
            }
        }
    }

    /** The number of the level opened the padlock before: not this one, it says so, once. */
    private fun refuse() {
        hasRefused = true
        ObjectAnimator.ofFloat(number, View.TRANSLATION_X, 0f, -40f, 40f, -26f, 26f, 0f).setDuration(450).start()
        if (!isHard) jump(HIGHEST)
    }

    /** It does not give, then it is too late. */
    private fun resist() {
        if (pulled <= 0.35f) return
        from = null
        pulled = 0f
        play(Sound.KNOCK)
        fall()
    }

    /** Just fast enough to reach this height, even when it is still in the air. */
    private fun jump(height: Float) {
        speed = sqrt(2 * GRAVITY * (height.coerceAtMost(HIGHEST) - lift).coerceAtLeast(0f))
    }

    private fun step(seconds: Float) {
        rolls.indices.forEach { rolls[it] = (rolls[it] - seconds / 0.14f).coerceAtLeast(0f) }
        if (isOpen) {
            open = (open + seconds / OPENING_SECONDS).coerceAtMost(1f)
            if (open == 1f) filled = FULL
            return
        }
        if (isHard) {
            turnTheKey(seconds)
            return
        }
        speed -= GRAVITY * seconds
        lift += speed * seconds
        val rest = pulled * LIFT
        if (lift <= rest) {
            if (lift < 0 && speed < -KNOCKING) play(Sound.KNOCK, 1.6f, 0.4f)
            lift = rest
            speed = 0f
        }
    }

    private fun turnTheKey(seconds: Float) {
        stays -= seconds
        if (stays < 0) {
            isLoose = !isLoose
            stays = if (isLoose) LOOSE_SECONDS else 0.9f + Random.nextFloat() * 0.9f
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            if (isLoose) play(Sound.CLICK) else play(Sound.KNOCK, 1f, 0.5f)
        }
        // Loose, it rattles: daylight shows under it
        lift = lift.towards(if (isLoose) 11 + 3 * abs(sin(scene.time * 16)) + pulled * 12 else 0f, if (isLoose) 18f else 40f, seconds)
    }

    private fun digitX(index: Int) = (index - 1.5f) * SPACING

    private fun Canvas.paint() {
        gate.draw(this, open)
        shackle()
        val top = BODY_Y - BODY / 2
        // Cut out from the gate
        drawRoundRect(-WIDTH / 2 - 5, top - 5, WIDTH / 2 + 5, BODY_Y + BODY / 2 + 5, 30f, 30f, scene.solid(scene.ground))
        drawRoundRect(-WIDTH / 2, top, WIDTH / 2, BODY_Y + BODY / 2, 26f, 26f, scene.solid(scene.fill))
        digits.forEachIndexed { index, digit -> digit(RectF(digitX(index) - 31, BODY_Y - 34, digitX(index) + 31, BODY_Y + 34), digit, rolls[index]) }
    }

    /** Its right leg barely goes into the lock: daylight shows under it as soon as the shackle jumps. */
    private fun Canvas.shackle() {
        withRotation(-lift * TILT + open * OPEN_DEGREES, -LEG, BODY_Y - BODY / 2) {
            val shape = Path().apply {
                moveTo(-LEG, BODY_Y)
                lineTo(-LEG, ARCH_Y - lift)
                arcTo(-LEG, ARCH_Y - LEG - lift, LEG, ARCH_Y + LEG - lift, 180f, 180f, false)
                lineTo(LEG, SHORT_Y - lift)
            }
            drawPath(shape, scene.line(scene.ground, 30f).apply { strokeCap = Paint.Cap.BUTT })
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

        /** Where the right leg stops, just inside the lock. */
        const val SHORT_Y = 143f

        /** The first jump, then the limit of the next ones, a unit higher each time. */
        const val LOWEST = 7f
        const val HIGHEST = 14f
        const val GRAVITY = 460f

        /** Degrees the shackle leans for each unit it goes up. */
        const val TILT = 0.3f

        /** Falling slower than this makes no noise. */
        const val KNOCKING = 30f
        const val PULL = 56f
        const val LOOSE_SECONDS = 0.75f
        const val LIFT = 26f
        const val OPEN_DEGREES = -38f
        const val OPENING_SECONDS = 0.45f
    }
}
