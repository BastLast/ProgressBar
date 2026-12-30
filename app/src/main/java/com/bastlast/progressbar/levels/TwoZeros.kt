package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** The bar obeys what is written under it: 1 %. Two zeros lie next to it, and they only count on the right of the 1. */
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

    private var held: Zero? = null
    private val grip = PointF()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        obey()
    }

    private fun touch(action: Int, finger: PointF) {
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

    private fun drop(zero: Zero) {
        if (abs(zero.y - ROW) > 62 || abs(zero.x - one) > NEAR) {
            return
        }
        if (zero.x < one) {
            before.add(before.count { it.x < zero.x }, zero)
            zero.trembling = 1f
        } else {
            behind.add(behind.count { it.x < zero.x }, zero)
        }
        obey()
    }

    private fun obey() {
        filled = when (behind.size) {
            0 -> 1
            1 -> 10
            else -> FULL
        }
    }

    private fun step(seconds: Float) {
        val left = -(before.size + behind.size) * CELL / 2
        one = one.towards(left + before.size * CELL, 14f, seconds)
        percent = percent.towards(left + (before.size + 1 + behind.size) * CELL + PERCENT_GAP, 14f, seconds)
        zeros.filter { it != held }.forEach { zero ->
            val place = when (zero) {
                in before -> left + before.indexOf(zero) * CELL
                in behind -> left + (before.size + 1 + behind.indexOf(zero)) * CELL
                else -> null
            }
            zero.x = zero.x.towards(place ?: zero.home, 14f, seconds)
            zero.y = zero.y.towards(if (place == null) HOME_Y else ROW, 14f, seconds)
            zero.trembling = (zero.trembling - seconds * 1.4f).coerceAtLeast(0f)
        }
    }

    private fun Canvas.paint() {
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
        const val HOME_Y = 112f

        /** How far from the 1 a zero can be dropped and still join the number. */
        const val NEAR = 205f
    }
}
