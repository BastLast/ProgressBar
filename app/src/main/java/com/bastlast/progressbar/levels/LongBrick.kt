package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * The bar is the long piece everyone waits for. Stood up and dropped in the only empty column, it completes four
 * rows at once, and their bricks fly off one row after the other to fill it.
 */
class LongBrick : Level() {
    private enum class State { WAITING, FALLING, STUCK, CLEARING }

    private val scene: Scene by lazy { Scene(this, R.string.scene70, step = ::step, draw = { paint() }, touch = ::touch) }
    private var state = State.WAITING
    private var since = 0f

    private var isUp = false
    private var x = 0f
    private var y = HOVER
    private var speed = 0f

    /** What is drawn runs after what is asked: how much it is stood up, and where. */
    private var drawnUp = 0f
    private var drawnX = 0f

    /** From the piece to the finger that holds it, and whether that finger has moved. */
    private var grip: PointF? = null
    private var hasMoved = false

    /** The column under the middle of the piece, or on the right of it when it lies. */
    private val column get() = ((x - LEFT) / SIDE - if (isUp) 0.5f else 0f).roundToInt()
    private val isOverTheGap get() = isUp && column == GAP
    private val halfHeight get() = if (isUp) 2 * SIDE else SIDE / 2

    /** Where the piece comes to rest. */
    private val rest get() = if (isOverTheGap) FLOOR - 2 * SIDE else TOP - halfHeight

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        // The piece is the bar: that of every level only comes back to be filled
        bar.alpha = 0f
        number.doOnLayout { it.translationX = bar.left.toFloat() - it.left }
    }

    private fun touch(action: Int, finger: PointF) {
        if (state != State.WAITING) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val halfWidth = if (isUp) SIDE / 2 else 2 * SIDE
                grip = PointF(finger.x - x, finger.y - y).takeIf { abs(it.x) < halfWidth + AROUND && abs(it.y) < halfHeight + AROUND }
                hasMoved = false
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                hasMoved = hasMoved || abs(finger.x - it.x - x) > SLACK || abs(finger.y - it.y - y) > SLACK
                if (hasMoved) moveTo(finger.x - it.x, finger.y - it.y)
            }
            MotionEvent.ACTION_UP -> if (grip != null) {
                grip = null
                if (hasMoved) next(State.FALLING) else turn()
            }
            MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    /** From column to column, never into the bricks. */
    private fun moveTo(wantedX: Float, wantedY: Float) {
        val half = if (isUp) 0.5f else 2f
        val before = column
        x = LEFT + (((wantedX - LEFT) / SIDE - half).roundToInt().coerceIn(0, if (isUp) COLUMNS - 1 else COLUMNS - 4) + half) * SIDE
        y = wantedY.coerceIn(HOVER, TOP - halfHeight - 2)
        if (column != before) scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
    }

    private fun turn() {
        isUp = !isUp
        play(touchSound)
        moveTo(x, HOVER)
    }

    private fun next(state: State) {
        this.state = state
        since = 0f
        speed = 0f
    }

    private fun step(seconds: Float) {
        since += seconds
        drawnUp = drawnUp.towards(if (isUp) 1f else 0f, 18f, seconds)
        drawnX = drawnX.towards(x, 30f, seconds)
        when (state) {
            State.WAITING -> if (grip == null) y = y.towards(HOVER, 10f, seconds)
            State.FALLING -> {
                speed += GRAVITY * seconds
                y = min(rest, y + speed * seconds)
                if (y == rest) land()
            }
            State.STUCK -> if (since > STUCK_SECONDS) next(State.WAITING)
            State.CLEARING -> filled = (0 until ROWS).count { since > arrival(it) } * FULL / ROWS
        }
    }

    private fun land() {
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        if (isOverTheGap) {
            next(State.CLEARING)
            bar.animate().alpha(1f).duration = 200
        } else {
            next(State.STUCK)
            shake()
        }
    }

    /** When the bricks of a row, counted from the top, have all reached the bar. */
    private fun arrival(row: Int) = FLASH_SECONDS + row * BETWEEN_ROWS + FLIGHT_SECONDS + COLUMNS * BETWEEN_BRICKS

    private fun Canvas.paint() {
        val walls = scene.line(scene.shade(0.45f), 4f)
        drawLine(LEFT - 5, TOP - 34, LEFT - 5, FLOOR + 5, walls)
        drawLine(-LEFT + 5, TOP - 34, -LEFT + 5, FLOOR + 5, walls)
        drawLine(LEFT - 5, FLOOR + 5, -LEFT + 5, FLOOR + 5, walls)
        for (row in 0 until ROWS) {
            for (column in 0 until COLUMNS) {
                if (state == State.CLEARING) flying(row, column) else if (column != GAP) brick(centre(column), TOP + (row + 0.5f) * SIDE, 1f, scene.shade(0.38f))
            }
        }
        if (state != State.CLEARING) {
            if (grip != null) landing()
            piece()
        }
    }

    private fun centre(column: Int) = LEFT + (column + 0.5f) * SIDE

    private fun Canvas.brick(x: Float, y: Float, size: Float, colour: Int) {
        val half = (SIDE / 2 - 1.5f) * size
        drawRoundRect(x - half, y - half, x + half, y + half, 5f * size, 5f * size, scene.solid(colour))
    }

    /** The full rows light up together, then leave from the top, the nearest to the bar first. */
    private fun Canvas.flying(row: Int, column: Int) {
        val flight = ((since - FLASH_SECONDS - row * BETWEEN_ROWS - column * BETWEEN_BRICKS) / FLIGHT_SECONDS).coerceAtLeast(0f)
        if (flight >= 1) {
            return
        }
        val way = flight * flight
        val part = -scene.reach + 2 * scene.reach * (row + (column + 0.5f) / COLUMNS) / ROWS
        val fromY = TOP + (row + 0.5f) * SIDE
        val beat = sin((since / FLASH_SECONDS).coerceAtMost(1f) * PI.toFloat()) * 0.14f
        brick(centre(column) + (part - centre(column)) * way, fromY * (1 - way), (1 - way * 0.55f) * (1 + beat), scene.fill)
    }

    /** Where the piece would stop if it was let go. */
    private fun Canvas.landing() {
        val halfWidth = if (isUp) SIDE / 2 else 2 * SIDE
        val dashes = scene.line(scene.shade(0.8f), 2.5f).apply { pathEffect = DashPathEffect(floatArrayOf(7f, 7f), scene.time * 20) }
        drawRoundRect(RectF(x - halfWidth, rest - halfHeight, x + halfWidth, rest + halfHeight).apply { inset(3f, 3f) }, 8f, 8f, dashes)
        dashes.pathEffect = null
    }

    /** Left alone, it tries to stand up by itself, and falls back. */
    private fun Canvas.piece() {
        val effort = if (state == State.WAITING && grip == null && !isUp) sin((scene.time * 0.9f % PI.toFloat() * 2 - PI.toFloat()).coerceAtLeast(0f)) else 0f
        val squash = if (state == State.STUCK) sin((since / 0.18f).coerceAtMost(1f) * PI.toFloat()) * 0.18f else 0f
        withScale(1 + squash * 0.3f, 1 - squash, drawnX, y + halfHeight) {
            withRotation(-90 * drawnUp - 11 * effort, drawnX, y) {
                val box = RectF(drawnX - 2 * SIDE + 1.5f, y - SIDE / 2 + 1.5f, drawnX + 2 * SIDE - 1.5f, y + SIDE / 2 - 1.5f)
                drawRoundRect(box, 15f, 15f, scene.line(scene.ground, 6f))
                drawRoundRect(box, 15f, 15f, scene.solid(scene.fill))
            }
        }
    }

    internal companion object {
        const val SIDE = 32f
        const val COLUMNS = 10
        const val ROWS = 4
        const val GAP = 7
        const val LEFT = -COLUMNS / 2 * SIDE

        /** The ground of the well, and the top of its bricks. */
        const val FLOOR = 178f
        const val TOP = FLOOR - ROWS * SIDE

        /** Where the piece waits. */
        const val HOVER = -44f
        private const val AROUND = 34f
        private const val SLACK = 12f
        private const val GRAVITY = 2600f
        private const val STUCK_SECONDS = 0.55f
        private const val FLASH_SECONDS = 0.22f
        private const val BETWEEN_ROWS = 0.17f
        private const val BETWEEN_BRICKS = 0.012f
        private const val FLIGHT_SECONDS = 0.28f
    }
}
