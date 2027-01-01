package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * A tube of toothpaste, its cap still on: nothing comes out until it is pulled away, or unscrewed with two taps. Then
 * the tube is to be squeezed from its very bottom up to the neck in one stroke: what is left behind the finger never
 * comes out, and all goes back in when the finger leaves. A tooth waits for it, and holds out its brush.
 *
 * HARDCORE: once the tube is empty, its cap has to be put back before all goes back in. Squeezed from its middle, or
 * taken back, it is a fall.
 */
class Toothpaste : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene95, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the finger landed and how far it went, from 0, the bottom, to 1, the neck. */
    private var from: Float? = null
    private var at = 0f
    private var out = 0f

    /** How swollen each slice of the tube is. */
    private val slices = FloatArray(SLICES) { 1f }

    /** On the neck, then in the hand or falling, then on the floor. */
    private enum class Cap { ON, OFF, DOWN }

    private var cap = Cap.ON

    /** Where the middle of its open side is, seen from its place on the neck, and how it leans, in degrees. */
    private val away = PointF()
    private var lean = 0f

    /** How far it is unscrewed: one tap does half of it. */
    private var turn = 0f
    private var isLoose = false

    /** Where the finger took it, or null, and how fast it falls. */
    private var grip: PointF? = null
    private var fall = 0f

    /** How hard the paste pushes on it, from 0 to 1. */
    private var push = 0f
    private val crayon by lazy { Crayon(scene) }
    override val fuse = 35

    /** In the HARDCORE mode, whether all is out, and only the cap is missing. */
    @VisibleForTesting
    internal var isEmpty = false
        private set
    private var sulk = 0f

    /** Where the cap is, which is to be put back on the neck. */
    @VisibleForTesting
    internal val capAt get() = PointF(END + away.x, Y + away.y - if (cap == Cap.DOWN) CAP / 2 else 0f)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        if (isEmpty) {
            close(action, finger)
            return
        }
        val place = (finger.x - LEFT) / LENGTH
        when (action) {
            MotionEvent.ACTION_DOWN -> if (cap == Cap.ON && finger.x in END - 4..END + CAP + 40 && abs(finger.y - Y) < 72) {
                grip = PointF(finger.x, finger.y)
            } else if (abs(finger.y - Y) < 88 && place in -0.12f..1.05f) {
                at = place.coerceIn(0f, 1f)
                from = if (at < BOTTOM) 0f else at
            }
            MotionEvent.ACTION_MOVE -> {
                if (from != null) at = max(at, place.coerceIn(0f, 1f))
                grip?.let { pull(finger.x - it.x, finger.y - it.y) }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (isHard && cap != Cap.ON && out > 0.05f && from != 0f && from != null) fall()
                if (from != null && max(out, push) > 0.05f) {
                    sulk = 1f
                    shake()
                }
                from = null
                if (grip != null && cap == Cap.ON) release()
                grip = null
            }
        }
    }

    /** The cap is taken from wherever it is, and goes back on once it is near enough. */
    private fun close(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (hypot(finger.x - capAt.x, finger.y - capAt.y) < 80) grip = PointF(finger.x, finger.y)
            MotionEvent.ACTION_MOVE -> if (grip != null) {
                cap = Cap.OFF
                fall = 0f
                away.set(finger.x - END - CAP / 2, finger.y - Y)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (grip != null && hypot(away.x, away.y) < 52) {
                    cap = Cap.ON
                    away.set(0f, 0f)
                    lean = 0f
                    play(Sound.CLICK, 1.4f)
                    filled = FULL
                }
                grip = null
            }
        }
    }

    /** The cap holds a little, then comes with the finger. */
    private fun pull(x: Float, y: Float) {
        val far = max(x, abs(y))
        if (cap == Cap.ON && far > HOLDS) uncap()
        if (cap == Cap.ON) away.set(max(0f, x) * 0.3f, y * 0.1f) else away.set(max(x, 12f), y)
    }

    /** Let go before it came off: a mere tap turns it, and the second one is enough. */
    private fun release() {
        if (away.length() > 3) return
        if (isLoose) uncap() else play(Sound.CLICK)
        isLoose = true
    }

    private fun uncap() {
        cap = Cap.OFF
        play(Sound.CLICK, 1.4f)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    private fun step(seconds: Float) {
        val start = from
        val pressed = if (start != null) at - start else 0f
        push = push.towards(if (cap == Cap.ON) pressed else 0f, 14f, seconds)
        moveCap(seconds)
        sulk = (sulk - seconds * 0.7f).coerceAtLeast(0f)
        out = if (filled == FULL) out else if (isEmpty) out - seconds / BACK_SECONDS else if (cap == Cap.ON) 0f else if (start != null) out.towards(at - start, 26f, seconds) else (out - seconds * 1.8f).coerceAtLeast(0f)
        // Now and then the bottom swells: that is where to press
        val nudges = start == null && scene.time % 4 > 3.4f
        for (slice in slices.indices) {
            val place = (slice + 0.5f) / SLICES
            val goal = when {
                isEmpty -> 1 - 0.86f * out
                start == null -> if (nudges && place < 0.2f) 1.35f else 1f
                // Under the cap, the paste comes back behind the finger, and swells what is ahead
                cap == Cap.ON -> if (abs(place - at) < 0.07f) 0.45f else 1 + 0.4f * push
                place < start -> if (at > start) 1.3f else 1.1f
                place < at -> 0.14f
                else -> 1f
            }
            slices[slice] = slices[slice].towards(goal, 16f, seconds)
        }
        if (isEmpty) {
            // All goes back in
            if (out <= 0.02f) fall()
            filled = (out * FULL).toInt().coerceAtMost(FULL - 1)
            return
        }
        if (isHard && start == 0f && out >= SQUEEZED) {
            isEmpty = true
            from = null
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            return
        }
        filled = if (start == 0f && out >= SQUEEZED) FULL else (out * FULL).toInt().coerceAtMost(FULL - 1)
    }

    /** Once off, it falls beside the tube and stands there on its open side. */
    private fun moveCap(seconds: Float) {
        turn = turn.towards(if (isLoose || cap != Cap.ON) 1f else 0f, 10f, seconds)
        if (isEmpty && grip != null) lean = lean.towards(0f, 12f, seconds)
        if (grip != null || cap == Cap.DOWN) {
            return
        }
        if (cap == Cap.ON) {
            away.set(away.x.towards(0f, 12f, seconds), away.y.towards(0f, 12f, seconds))
            return
        }
        val floor = scene.edges.bottom - 7 - Y
        fall += 1_500 * seconds
        away.set(away.x.towards(away.x.coerceIn(70f, scene.reach - END - 40), 9f, seconds), min(floor, away.y + fall * seconds))
        lean = lean.towards(-90f, 11f, seconds)
        if (away.y == floor && lean < -89) {
            cap = Cap.DOWN
            lean = -90f
        }
    }

    /** Thin where it is welded, round at the cap. */
    private fun thickness(slice: Int): Float {
        val place = (slice + 0.5f) / SLICES
        return slices[slice] * (15 + 39 * min(1f, place * 2.6f) * if (place > 0.95f) 0.78f else 1f)
    }

    private fun tube(size: Float, inset: Float) = Path().apply {
        moveTo(LEFT, Y - 13 * size)
        for (slice in 0 until SLICES) lineTo(sliceX(slice), Y - thickness(slice) * size + inset)
        lineTo(END - inset, Y - 22 * size)
        lineTo(END - inset, Y + 22 * size)
        for (slice in SLICES - 1 downTo 0) lineTo(sliceX(slice), Y + thickness(slice) * size - inset)
        lineTo(LEFT, Y + 13 * size)
        close()
    }

    private fun sliceX(slice: Int) = LEFT + (slice + 0.5f) / SLICES * LENGTH

    private fun Canvas.paint() {
        crayon.run {
            canvas = this@paint
            bathroom(scene.reach)
            brush(END + 78, scene.reach, Y + 12)
            tooth(scene.reach - 24, Y - 46, out, sulk, if (filled == FULL) 1f else 0f)
        }
        if (out > 0.02f) {
            val paste = Path().apply {
                moveTo(END + 26, Y)
                for (wave in 0..24) lineTo(END + 30 + wave / 24f * out * (scene.reach - END - 40), Y + sin(wave * 0.7f) * 7 * min(1f, wave / 6f))
            }
            drawPath(paste, scene.line(scene.ground, 40f))
            drawPath(paste, scene.line(scene.fill, 32f))
        }
        val skin = tube(1f, 0f)
        drawPath(skin, scene.solid(scene.shade(0.2f)))
        drawPath(skin, scene.line(scene.ink, 4f))
        drawPath(tube(0.72f, 0f), scene.solid(scene.fill))
        // The weld at the bottom, with its folds, and the neck
        drawRoundRect(LEFT - 18, Y - 40, LEFT + 2, Y + 40, 4f, 4f, scene.solid(scene.ink))
        for (fold in -3..3) {
            drawLine(LEFT - 12, Y + fold * 10, LEFT - 4, Y + fold * 10, scene.line(scene.ground, 2.5f))
        }
        drawRoundRect(END - 2, Y - 20, END + 26, Y + 20, 4f, 4f, scene.solid(scene.shade(0.55f)))
        for (groove in 0..2) {
            drawLine(END + 6 + groove * 7, Y - 14, END + 6 + groove * 7, Y + 14, scene.line(scene.ground, 2.5f))
        }
        cap()
    }

    /** Wide where it is open, with ridges all around, which slide when it turns. */
    private fun Canvas.cap() {
        // It trembles when the paste pushes, and once unscrewed it lets a little of the neck be seen
        val tremble = sin(scene.time * 75) * push * 3.5f
        withTranslation(END + away.x + turn * 7 + push * 3, Y + away.y + tremble) {
            withRotation(lean + tremble * 0.8f) {
                val body = Path().apply {
                    moveTo(3f, -35f)
                    lineTo(14f, -35f)
                    lineTo(CAP - 3, -27f)
                    lineTo(CAP - 3, 27f)
                    lineTo(14f, 35f)
                    lineTo(3f, 35f)
                    close()
                }
                drawPath(body, scene.line(scene.ground, 12f))
                drawPath(body, scene.solid(scene.ink))
                drawPath(body, scene.line(scene.ink, 6f))
                for (ridge in -4..4) {
                    val round = (ridge + turn * 0.5f) * 0.42f
                    if (abs(round) < 1.5f) drawLine(18f, sin(round) * 32, CAP - 6, sin(round) * 25, scene.line(scene.ground, 2.5f))
                }
                drawLine(10f, -33f, 10f, 33f, scene.line(scene.ground, 2.5f))
            }
        }
    }

    private companion object {
        const val Y = 118f
        const val LEFT = -292f
        const val LENGTH = 430f
        const val END = LEFT + LENGTH
        const val SLICES = 24

        /** This much of the tube counts as its bottom: it is not wider than a thumb. */
        const val BOTTOM = 0.12f
        const val SQUEEZED = 0.96f

        /** How long the cap is, and how far to pull it for it to come off. */
        const val CAP = 62f
        const val HOLDS = 30f

        /** How long the paste takes to go back in, in the HARDCORE mode. */
        const val BACK_SECONDS = 5f
    }
}
