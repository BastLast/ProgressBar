package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * A sign at night, whose tube is the bar: it shines as much as it says, 1 %. Its two zeros have fallen on the pavement,
 * and only count, and light up, on the right of the 1.
 *
 * HARDCORE: the sign goes to and fro on its tube. A zero put back on the left of the 1 is a fall.
 */
class TwoZeros : Level() {
    private class Zero(val side: Float) {
        var x = Float.NaN
        var y = 0f
        var trembling = 0f
        var lit = 0f
        var turn = side * 9
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene85, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private val zeros = listOf(Zero(-1f), Zero(1f))
    private val before = mutableListOf<Zero>()
    private val behind = mutableListOf<Zero>()

    /** Where the 1 is, the middle of the board, and how wide it is. */
    private var one = -28f
    private var middle = 0f
    private var wide = BOARD
    private var all = 0f
    private val moth = PointF(-60f, 60f)
    override val fuse = 30

    private var held: Zero? = null
    private val grip = PointF()

    /** Where a zero lies, and where it is to be put back. */
    private fun home(zero: Zero) = zero.side * scene.reach * 0.76f to scene.edges.bottom - 24 - 29

    internal val zerosAt get() = zeros.map { it.x to it.y }
    internal val oneAt get() = one to ROW

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        obey()
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (all == 0f) zeros.firstOrNull { abs(finger.x - it.x) < 46 && abs(finger.y - it.y) < 52 }?.let {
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
        if (abs(zero.y - ROW) > 66 || abs(zero.x - one) > NEAR) {
            return
        }
        if (zero.x < one) {
            before.add(before.count { it.x < zero.x }, zero)
            zero.trembling = 1f
            fall()
        } else {
            behind.add(behind.count { it.x < zero.x }, zero)
        }
        obey()
    }

    /** All of it lights up first, when it is a hundred. */
    private fun obey() {
        if (behind.size < 2) filled = if (behind.isEmpty()) 1 else 10 else all = 0.01f
    }

    private fun step(seconds: Float) {
        // It starts on the right, and takes its time
        middle = if (isHard) 190 * cos(scene.time * 2 * PI.toFloat() / 7.5f) else 0f
        val cells = 2 + before.size + behind.size
        val left = -(cells - 1) * CELL / 2
        wide = wide.towards(cells * CELL + 64, 12f, seconds)
        one = if (isHard) middle + left + before.size * CELL else one.towards(left + before.size * CELL, 14f, seconds)
        for (zero in zeros) {
            val place = if (zero in before) left + before.indexOf(zero) * CELL else if (zero in behind) left + (before.size + 1 + behind.indexOf(zero)) * CELL else null
            val (homeX, homeY) = home(zero)
            if (zero.x.isNaN()) {
                zero.x = homeX
                zero.y = homeY
            }
            zero.trembling = (zero.trembling - seconds * 1.4f).coerceAtLeast(0f)
            // On the wrong side the current hardly gets through, and not for long
            zero.lit = zero.lit.towards(if (zero in behind) 1f else if (zero.trembling > 0.6f) 0.5f else 0f, 7f, seconds)
            zero.turn = zero.turn.towards(if (place == null && zero != held) zero.side * (9 + 3 * sin(scene.time * 1.6f + zero.side)) else 0f, 9f, seconds)
            if (zero == held) continue
            zero.x = zero.x.towards(if (place == null) homeX else middle + place, if (place == null) 9f else 16f, seconds)
            zero.y = zero.y.towards(if (place == null) homeY else ROW, if (place == null) 9f else 16f, seconds)
        }
        if (all > 0) {
            all += seconds
            if (all > LIGHTING_SECONDS && filled < FULL) filled = FULL
        }
        // From one light to the other
        val light = zeros.lastOrNull { it.lit > 0.3f }?.let { it.x } ?: one
        moth.x = moth.x.towards(light + 54 * sin(scene.time * 1.9f) + 9 * sin(scene.time * 7), 3f, seconds)
        moth.y = moth.y.towards(ROW - 62 + 16 * sin(scene.time * 3.8f), 3f, seconds)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val low = scene.edges.bottom
        nightWall(scene.edges.right + 4, low)
        signBoard(scene.reach, middle, wide, if (all > 0) flickering(min(1f, all * 4)) else filled / 100f, isHard)
        neon("1", one, ROW, 1f, ink)
        neon("%", middle + (1 + before.size + behind.size) * CELL / 2 + 8, ROW, 0.55f, ink)
        for (zero in zeros) {
            val isFree = zero !in before && zero !in behind
            if (isFree) looseCable(zero.x, zero.y, low, -zero.side)
            at(zero.x + sin(zero.trembling * 8 * PI.toFloat()) * zero.trembling * 8, zero.y, turn = zero.turn) { neon("0", 0f, 0f, flickering(zero.lit), fill) }
            if (zero.trembling > 0) fizz(zero.x, zero.y, zero.trembling)
        }
        moth(moth.x, moth.y, 24 * sin(scene.time * 1.9f + 1.2f))
    }

    private companion object {
        const val CELL = 58f
        const val BOARD = 180f
        const val ROW = 90f

        /** How far from the 1 a zero can be dropped and still join the number. */
        const val NEAR = 205f
        const val LIGHTING_SECONDS = 0.25f
    }
}
