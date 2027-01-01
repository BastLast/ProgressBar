package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import java.text.DecimalFormatSymbols
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin

/**
 * The bar obeys what is written under it: 1 %. Two zeros lie next to it, and they only count on the right of the 1. Or
 * would, without the comma that then falls between them: it is to be thrown out.
 */
class TwoZeros : Level() {
    private class Zero(val home: Float) {
        var x = home
        var y = HOME_Y
        var trembling = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene85, step = ::step, draw = { paint() }, touch = ::touch) }
    private val zeros = listOf(Zero(-285f), Zero(285f))
    private val before = mutableListOf<Zero>()
    private val behind = mutableListOf<Zero>()
    private var one = 0f
    private var percent = CELL + PERCENT_GAP

    /** As it is written here: 1,00 or 1.00. */
    private val sign = DecimalFormatSymbols.getInstance().decimalSeparator.toString()

    /** Where the comma is, once it has come, and how fast it leaves once thrown. */
    private val comma = PointF(0f, -400f)
    private var falling = -1f
    private var isHeld = false
    private var thrown: PointF? = null
    private var leaving = 0f

    private val isPlanted get() = falling >= FALL_SECONDS

    private var held: Zero? = null
    private val grip = PointF()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        obey()
    }

    private fun touch(action: Int, finger: PointF) {
        if (behind.size == 2) {
            touchComma(action, finger)
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> zeros.firstOrNull { abs(finger.x - it.x) < 44 && abs(finger.y - it.y) < 58 }?.let {
                held = it
                grip.set(finger.x - it.x, finger.y - it.y)
                if (before.remove(it) || behind.remove(it)) obey()
            }
            MotionEvent.ACTION_MOVE -> held?.run {
                x = finger.x - grip.x
                y = finger.y - grip.y
            }
            MotionEvent.ACTION_UP -> held?.let {
                held = null
                drop(it)
            }
            MotionEvent.ACTION_CANCEL -> held = null
        }
    }

    /** Wherever it is thrown, or only touched, it goes. */
    private fun touchComma(action: Int, finger: PointF) {
        if (!isPlanted || thrown != null) return
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                isHeld = abs(finger.x - comma.x) < 36 && abs(finger.y - comma.y) < 62
                grip.set(finger.x - comma.x, finger.y - comma.y)
                if (!isHeld) behind.firstOrNull { abs(finger.x - it.x) < 44 && abs(finger.y - it.y) < 58 }?.trembling = 1f
            }
            MotionEvent.ACTION_MOVE -> if (isHeld) comma.set(finger.x - grip.x, finger.y - grip.y)
            MotionEvent.ACTION_UP -> if (isHeld) {
                isHeld = false
                val x = comma.x - commaPlace
                val y = comma.y - ROW
                val far = hypot(x, y)
                thrown = if (far < 30) PointF(0.3f, 1f) else PointF(x / far, y / far)
                play(Sound.PRESS)
            }
            MotionEvent.ACTION_CANCEL -> isHeld = false
        }
    }

    /** Between the 1 and the zeros, which make room for it. */
    private val commaPlace get() = one + CELL / 2 + ROOM

    private fun drop(zero: Zero) {
        if (abs(zero.y - ROW) > 62 || abs(zero.x - one) > NEAR) {
            return
        }
        if (zero.x < one) {
            before.add(before.count { it.x < zero.x }, zero)
            zero.trembling = 1f
        } else {
            behind.add(behind.count { it.x < zero.x }, zero)
            if (behind.size == 2) falling = -WAIT_SECONDS
        }
        obey()
    }

    private fun obey() {
        // 1,00 is still only 1
        filled = if (behind.size == 1) 10 else 1
    }

    private fun step(seconds: Float) {
        val left = -(before.size + behind.size) * CELL / 2
        val room = if (behind.size == 2 && falling > 0 && thrown == null) ROOM else 0f
        one = one.towards(left + before.size * CELL - room, 14f, seconds)
        percent = percent.towards(left + (before.size + 1 + behind.size) * CELL + PERCENT_GAP + room, 14f, seconds)
        if (behind.size == 2) moveComma(seconds)
        zeros.filter { it != held }.forEach { zero ->
            val place = when (zero) {
                in before -> left + before.indexOf(zero) * CELL
                in behind -> left + (before.size + 1 + behind.indexOf(zero)) * CELL + room
                else -> null
            }
            zero.x = zero.x.towards(place ?: zero.home, 14f, seconds)
            zero.y = zero.y.towards(if (place == null) HOME_Y else ROW, 14f, seconds)
            zero.trembling = (zero.trembling - seconds * 1.4f).coerceAtLeast(0f)
        }
    }

    private fun moveComma(seconds: Float) {
        val way = thrown
        if (way != null) {
            leaving += seconds
            comma.offset(way.x * seconds * LEAVING, way.y * seconds * LEAVING)
            if (leaving > LEAVING_SECONDS) filled = FULL
            return
        }
        val before = isPlanted
        falling += seconds
        if (isPlanted && !before) {
            play(Sound.KNOCK)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            zeros.forEach { it.trembling = 0.7f }
        }
        if (isHeld) return
        val share = (falling / FALL_SECONDS).coerceIn(0f, 1f)
        comma.set(commaPlace, if (isPlanted) comma.y.towards(ROW, 14f, seconds) else ROW - (1 - share * share) * 420)
    }

    private fun Canvas.paint() {
        if (falling > 0) {
            val wobble = if (isPlanted) sin(scene.time * 7) * sin(scene.time * 1.6f).coerceAtLeast(0f) * 9 else 0f
            withRotation(wobble + leaving * 320, comma.x, comma.y) { write(sign, comma.x, comma.y, scene.ink) }
        }
        write("1", one, ROW, scene.ink)
        write("%", percent, ROW, scene.shade(0.55f))
        for (zero in zeros) {
            val isFree = zero !in before && zero !in behind
            val breath = if (isFree && zero != held) sin(scene.time * 2.4f + zero.home) * 3 else 0f
            write("0", zero.x + sin(zero.trembling * 8 * PI.toFloat()) * zero.trembling * 9, zero.y + breath, scene.fill)
        }
    }

    /** Written around its middle. */
    private fun Canvas.write(text: String, x: Float, y: Float, colour: Int) = drawText(text, x, y + SIZE * 0.364f, scene.lettering(colour, SIZE))

    private companion object {
        const val SIZE = 88f
        const val CELL = 60f
        const val PERCENT_GAP = 16f
        const val ROW = 78f
        const val ROOM = 13f
        const val WAIT_SECONDS = 0.35f
        const val FALL_SECONDS = 0.3f
        const val LEAVING = 1_300f
        const val LEAVING_SECONDS = 0.4f
        const val HOME_Y = 112f

        /** How far from the 1 a zero can be dropped and still join the number. */
        const val NEAR = 205f
    }
}
