package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Build
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.view.doOnLayout
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Send the ball from one end to the other: right, then left, and so on. The skittles of RollingBall have learnt: they play
 * table tennis on the bar, and the ball bounces on the bat of the one who has it until it is sent back.
 *
 * HARDCORE: it does not wait any more: it is sent back as it gets there, a little faster each time. Missed, it is a fall.
 */
class PingPong : SwipeLevel() {
    private val scene: Scene by lazy { Scene(this, R.string.scene10, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    override val fuse = 30
    private var onTheLeft = true

    /** How far the ball is on its way, from 0 to 1, and a little more when it is late. */
    @VisibleForTesting
    internal var way = 1f
        private set
    private var returns = 0

    /** The swing of each bat, and how long before one can be swung again after too early a one. */
    private val swing = floatArrayOf(0f, 0f)
    private var tired = 0f

    /** Seconds the ball has been bouncing on a bat. */
    private var held = 0f

    /** Whether the ball may be sent. */
    @VisibleForTesting
    internal val isThere get() = way >= hard(0f, if (returns == 0) 0f else SOON)
    /** How far a camera in the screen comes in from a side, on both: the phone may be turned round. */
    private val camera: Float get() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return 0f
        return window.decorView.rootWindowInsets?.displayCutout?.let { max(it.safeInsetLeft, it.safeInsetRight) / scene.unit } ?: 0f
    }

    /** Where the players stand, clear of it. */
    private val table get() = min(scene.reach + 50, scene.edges.right - max(37f, camera + 26))
    private val bat get() = table - 44

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        findViewById<View>(R.id.level).doOnLayout { level ->
            bar.translationY = TABLE * scene.unit
            // The table is shorter where they would stand behind it
            val room = (level.width - 2 * (max(37f, camera + 26) + 37) * scene.unit) / level.width
            if (room < BAR_SHARE) level.post { bar.updateLayoutParams<ConstraintLayout.LayoutParams> { matchConstraintPercentWidth = room } }
        }
    }

    override fun swiped(toTheRight: Boolean) {
        if (isHard && (tired > 0 || toTheRight != onTheLeft || !isThere)) {
            tired = 0.4f
            return
        }
        if (toTheRight != onTheLeft) {
            fail()
            return
        }
        swing[if (onTheLeft) 0 else 1] = 1f
        onTheLeft = !onTheLeft
        way = 0f
        held = 0f
        returns++
        play(Sound.CLICK)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        filled += if (isHard && returns == 1) 0 else hard(17, 13)
    }

    private fun step(seconds: Float) {
        tired -= seconds
        for (one in swing.indices) swing[one] = (swing[one] - seconds * 5).coerceAtLeast(0f)
        if (isHard && returns > 0 && filled < FULL) {
            way += seconds / (1.35f - 0.04f * returns)
            if (way > LATE) fall()
        } else {
            way = min(1f, way + seconds / FLIGHT)
            if (way == 1f) held += seconds
        }
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        tennisTable(scene.reach, TABLE, FLOOR)
        val glad = if (filled == FULL) 1f else 0f
        // It rises and falls on the bat of who has it
        val hop = if (way >= 1 && !(isHard && returns > 0)) abs(sin(held * PI.toFloat() / 0.5f)) * 24 else 0f
        val (from, goal) = if (onTheLeft) bat to -bat else -bat to bat
        val ballX = from + (goal - from) * way
        for (side in floatArrayOf(-1f, 1f)) {
            val has = side < 0 == onTheLeft
            val waits = if (isHard && returns > 0 && has && isThere) 1f else 0f
            player(side, side * table, FLOOR, side * bat, HIGH + 14 + (if (has) hop * 0.15f else 0f), swing[if (side < 0) 0 else 1], if (ballX > side * table) 1f else -1f, waits, glad)
        }
        if (way < 1) {
            tennisBall(from, goal, HIGH - 10, TABLE, way)
        } else {
            // Late, it goes by
            disc(ballX, HIGH - 10 - hop + (way - 1) * 120, 8.5f, ink)
        }
    }

    private companion object {
        /** How far under its usual place the bar is, then the floor; and where the bats are. */
        /** As in the layout. */
        const val BAR_SHARE = 0.86f
        const val TABLE = 62f
        const val FLOOR = 166f
        const val HIGH = 22f
        const val FLIGHT = 0.34f

        /** From when to when a ball is sent back in the HARDCORE mode, in parts of its way. */
        const val SOON = 0.68f
        const val LATE = 1.14f
    }
}
