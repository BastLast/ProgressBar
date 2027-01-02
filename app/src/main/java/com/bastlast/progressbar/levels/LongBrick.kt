package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.random.Random

/**
 * The long piece everyone waits for. Stood up and dropped in the only empty column, it completes four rows at once. It is
 * the lift of a house, and hangs from a crane that is the bar: see [CraneSite].
 *
 * In the hard version it turns by itself, and there are two of them. Put down anywhere else, it breaks.
 */
class LongBrick : Level() {
    private enum class State { WAITING, FALLING, STUCK, CLEARING }

    private val scene: Scene by lazy { Scene(this, R.string.scene70, step = ::step, behind = true, draw = { site.draw(this) }, touch = ::touch) }
    private val site by lazy { CraneSite(scene) }
    override val fuse = 25
    private var state = State.WAITING
    private var since = 0f

    private var isUp = false
    @VisibleForTesting
    internal var x = 0f
        private set
    private var y = HOVER
    private var speed = 0f

    /** The empty column, and in the hard version how many were filled and seconds before the piece turns. */
    @VisibleForTesting
    internal var gap = GAP
        private set
    private var houses = 0
    private var turning = TURNS_SECONDS

    @VisibleForTesting
    internal val isReady get() = state == State.WAITING && isUp && turning > TURNS_SECONDS * 0.8f

    /** What is drawn runs after what is asked: how much it is stood up, and where. */
    private var drawnUp = 0f
    private var drawnX = 0f

    /** From the piece to the finger that holds it, and whether that finger has moved. */
    private var grip: PointF? = null
    private var hasMoved = false
    private val hand = PointF()

    /** The column under the middle of the piece, or on the right of it when it lies. */
    private val column get() = ((x - LEFT) / SIDE - if (isUp) 0.5f else 0f).roundToInt()
    private val isOverTheGap get() = isUp && column == gap
    private val halfHeight get() = if (isUp) 2 * SIDE else SIDE / 2

    /** Where the piece comes to rest. */
    private val rest get() = if (isOverTheGap) FLOOR - 2 * SIDE else TOP - halfHeight

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        if (isHard) gap = 1 + Random.nextInt(COLUMNS - 2)
        number.doOnLayout {
            it.translationX = bar.left.toFloat() - it.left
            bar.translationY = ARM * scene.unit
        }
    }

    private fun touch(action: Int, finger: PointF) {
        if (state != State.WAITING) {
            return
        }
        hand.set(finger)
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
                if (hasMoved) next(State.FALLING) else if (!isHard) turn()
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
        // Held, it stays under the finger, and not on the column beside it
        val held = grip
        if (held == null || !hasMoved) moveTo(x, if (held == null) HOVER else y) else moveTo(hand.x - held.x, hand.y - held.y)
    }

    private fun next(state: State) {
        this.state = state
        since = 0f
        speed = THROWN
    }

    private fun step(seconds: Float) {
        since += seconds
        drawnUp = drawnUp.towards(if (isUp) 1f else 0f, 18f, seconds)
        drawnX = drawnX.towards(x, 30f, seconds)
        when (state) {
            State.WAITING -> {
                if (grip == null) y = y.towards(HOVER, 10f, seconds)
                if (isHard) {
                    turning -= seconds
                    if (turning < 0) {
                        turning = TURNS_SECONDS
                        turn()
                    }
                }
            }
            State.FALLING -> {
                speed += GRAVITY * seconds
                y = min(rest, y + speed * seconds)
                if (y == rest) land()
            }
            State.STUCK -> if (since > STUCK_SECONDS) next(State.WAITING)
            State.CLEARING -> {
                val lit = (0 until ROWS).count { since > arrival(it) } * FULL / ROWS
                filled = if (isHard) (houses * FULL + lit) / HOUSES else lit
                if (lit == FULL && isHard && since > arrival(ROWS) && filled < FULL) build()
            }
        }
        show(seconds)
    }

    /** Another house, with its empty column elsewhere. */
    private fun build() {
        houses++
        gap = (gap + 2 + Random.nextInt(COLUMNS - 5)) % (COLUMNS - 2) + 1
        isUp = false
        drawnUp = 0f
        y = HOVER
        turning = TURNS_SECONDS
        moveTo(0f, HOVER)
        next(State.WAITING)
    }

    private fun show(seconds: Float) {
        site.gap = gap
        site.left = LEFT
        site.floor = FLOOR
        site.side = SIDE
        site.arm = ARM
        site.x = drawnX
        site.y = y
        site.up = drawnUp
        site.squash = if (state == State.STUCK) sin((since / 0.18f).coerceAtMost(1f) * PI.toFloat()) * 0.18f else 0f
        site.isHung = state == State.WAITING
        site.landing = if (state == State.WAITING && grip != null) rest else -1f
        site.isLandingUp = isUp
        site.lit = if (state == State.CLEARING) (since / BETWEEN_FLOORS).coerceAtMost(ROWS.toFloat() + 0.4f) else 0f
        site.haste = if (isHard) 1 - turning / TURNS_SECONDS else 0f
        site.step(seconds)
    }

    private fun land() {
        play(Sound.KNOCK)
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        if (isOverTheGap) {
            next(State.CLEARING)
        } else {
            next(State.STUCK)
            if (isHard) return fall()
            shake()
        }
    }

    /** When the lift is at a floor, from the ground. */
    private fun arrival(floor: Int) = (floor + 0.5f) * BETWEEN_FLOORS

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

        /** Let go of, it is already on its way. */
        private const val GRAVITY = 5200f
        private const val THROWN = 300f
        private const val STUCK_SECONDS = 0.55f
        private const val BETWEEN_FLOORS = 0.28f

        /** Where the arm of the crane is. */
        private const val ARM = -138f

        /** In the hard version: how many houses, and how often the piece turns. */
        private const val HOUSES = 2
        private const val TURNS_SECONDS = 1.1f
    }
}
