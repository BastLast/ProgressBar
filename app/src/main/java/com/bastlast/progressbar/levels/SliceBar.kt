package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** The bar is not too empty but too long: slice off what it cannot fill. */
class SliceBar : Level() {
    private class Offcut(val x: Float, val width: Float, val color: Int) {
        var fallen = 0f
        var speed = 0f
    }

    private val sketch by lazy { Sketch(this, R.string.scene43, ::step) { drawLevel(it) } }
    private val offcuts = mutableListOf<Offcut>()
    private var seconds = 0f
    private var start: Pair<Float, Float>? = null

    /** Where the bar ends, and where it is growing back to, as parts of its first length. */
    private var end = 1f
    private var whole = 1f
    private var rest = 0f
    private var solved = false
    private var cuts = 0

    /** What fills the bar pushes against the void in jolts. */
    private val content get() = min(end, FILLED + max(0f, sin(seconds * 4)) * PUSH)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams { height = (THICKNESS_DP * sketch.dp).toInt() }
        bar.isInvisible = true
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> start = event.x to event.y
            MotionEvent.ACTION_MOVE -> start?.let { (x, y) ->
                if (min(y, event.y) < bar.top && max(y, event.y) > bar.bottom) {
                    val middle = bar.top + bar.height / 2f
                    cut(x + (event.x - x) * (middle - y) / (event.y - y))
                }
            }
            // Touching the bar cuts it too, for who cannot draw the line
            MotionEvent.ACTION_UP -> start?.let { (x, y) ->
                val reach = REACH_DP * sketch.dp
                if (abs(y - bar.top - bar.height / 2f) < reach && abs(event.x - x) < reach) {
                    cut(x)
                }
            }
        }
        return true
    }

    private fun cut(x: Float) {
        start = null
        val place = (x - bar.left) / bar.width
        if (solved || end < whole || place < 0.03f || place > end - 0.01f) {
            return
        }
        cuts++
        play(Sound.SLICE)
        if (place >= FILLED - TOO_SHORT) {
            offcuts += Offcut(place, end - place, sketch.track)
            end = place
            whole = place
            solved = place - FILLED < CLOSE_ENOUGH
            if (solved && cuts == 1) {
                Achievements.earn(this, Achievement.STEADY_HAND)
            }
        } else {
            // Cut in what is full: it falls, and grows again
            offcuts += Offcut(place, end - place, sketch.track)
            offcuts += Offcut(place, FILLED - place, sketch.fill)
            end = place
            rest = REST_S
            shake()
        }
    }

    private fun step(elapsed: Float) {
        seconds += elapsed
        rest -= elapsed
        if (solved && offcuts.all { it.fallen > 60 * sketch.dp }) {
            end += elapsed * 2
            if (end >= 1f) {
                end = 1f
                filled = FULL
            }
        } else if (end < whole && rest < 0) {
            end = min(whole, end + elapsed)
        }
        for (offcut in offcuts) {
            offcut.speed += GRAVITY * sketch.dp * elapsed
            offcut.fallen += offcut.speed * elapsed
        }
        offcuts.removeAll { !solved && it.fallen > sketch.height }
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        val top = bar.y
        val bottom = top + bar.height
        val round = bar.height / 2f
        fun piece(from: Float, to: Float, roundStart: Boolean, roundEnd: Boolean) = Path().apply {
            val a = if (roundStart) round else 2 * dp
            val b = if (roundEnd) round else 2 * dp
            addRoundRect(bar.x + from * bar.width, top, bar.x + to * bar.width, bottom, floatArrayOf(a, a, b, b, b, b, a, a), Path.Direction.CW)
        }
        for (offcut in offcuts) {
            canvas.withTranslation(0f, offcut.fallen) {
                canvas.rotate(offcut.fallen / (9 * dp), bar.x + (offcut.x + offcut.width / 2) * bar.width, top)
                canvas.drawPath(piece(offcut.x, offcut.x + offcut.width, false, offcut.color == track), solid(offcut.color))
            }
        }
        val uncut = end >= 1f
        canvas.drawPath(piece(0f, end, true, uncut), solid(track))
        canvas.drawPath(piece(0f, if (solved) end else content, true, uncut && solved), solid(fill))
        drawScissors(canvas, width / 2f + sin(seconds * 1.1f) * 90 * dp, (bar.bottom + height) / 2f)
    }

    /** They come and go under the bar, snipping. */
    private fun Sketch.drawScissors(canvas: Canvas, x: Float, y: Float) {
        val open = 8 + 14 * abs(sin(seconds * 3.2f))
        for (side in listOf(-1, 1)) {
            canvas.withRotation(side * open, x, y) {
                val blade = Path().apply {
                    moveTo(x - side * 5 * dp, y + 6 * dp)
                    lineTo(x + side * 4 * dp, y + 4 * dp)
                    quadTo(x + side * 6 * dp, y - 26 * dp, x - side * dp, y - 48 * dp)
                    close()
                }
                canvas.drawPath(blade, solid(ink))
                canvas.drawLine(x, y, x - side * 5 * dp, y + 22 * dp, stroke(ink, 5f))
                canvas.drawOval(x - side * 9 * dp - 10 * dp, y + 20 * dp, x - side * 9 * dp + 10 * dp, y + 46 * dp, stroke(ink, 5f))
            }
        }
        canvas.drawCircle(x, y, 2.5f * dp, solid(ground))
    }

    private companion object {
        const val THICKNESS_DP = 34
        const val REACH_DP = 32
        const val FILLED = 0.61f
        const val PUSH = 0.012f
        const val CLOSE_ENOUGH = 0.04f
        const val TOO_SHORT = 0.02f
        const val REST_S = 0.6f
        const val GRAVITY = 1_500
    }
}
