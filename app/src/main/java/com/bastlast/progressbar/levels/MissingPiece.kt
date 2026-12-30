package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.animation.BounceInterpolator
import android.widget.Button
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin

/** The button is not a button: it is the piece the bar lacks. Drag it into the hole, or touch one then the other. */
class MissingPiece : Level(R.layout.level37_piece) {
    private val piece: Button by lazy { findViewById(R.id.button) }
    private val sketch by lazy { Sketch(this, R.string.scene37, ::step) { drawLevel(it) } }
    private var seconds = 0f
    private var glow = 0f

    private var grabbed = false
    private var dragged = false
    private var startX = 0f
    private var startY = 0f

    /** Whether the piece was touched, so that touching the hole is enough. */
    private var chosen = false
    private var fitted = false

    /** How far the filling has run past the hole, from 0 to 1. */
    private var run = 0f
    private var running = false

    /** From the place of the piece to the hole, which is right above it. */
    private val rise get() = bar.top + bar.height / 2f - (findViewById<View>(R.id.controls).top + piece.top + piece.height / 2f)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams { height = (THICKNESS_DP * sketch.dp).toInt() }
        bar.isInvisible = true
        listOf(R.id.level, R.id.controls).forEach { findViewById<ViewGroup>(it).clipChildren = false }
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    /** Pressed like any button, it jumps towards its place and falls back. */
    override fun press(view: View) {
        if (dragged || fitted) {
            return
        }
        chosen = true
        glow = 1f
        piece.animate().translationY(rise * 0.4f).setDuration(140).withEndAction {
            piece.animate().translationY(0f).setInterpolator(BounceInterpolator()).setDuration(420).withEndAction(null)
        }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        val handled = super.dispatchTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                grabbed = !fitted && isOn(event, 0f)
                startX = event.x
                startY = event.y
            }
            MotionEvent.ACTION_MOVE -> if (grabbed && !fitted) drag(event.x - startX, event.y - startY)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> letGo(event)
        }
        return handled
    }

    private fun isOn(event: MotionEvent, higher: Float): Boolean {
        val top = findViewById<View>(R.id.controls).top + piece.top + piece.height / 2f + higher
        return abs(event.x - bar.left - bar.width / 2f) < piece.width / 2f + MARGIN_DP * sketch.dp &&
            abs(event.y - top) < piece.height / 2f + MARGIN_DP * sketch.dp
    }

    private fun drag(x: Float, y: Float) {
        if (!dragged && hypot(x, y) < MARGIN_DP * sketch.dp) {
            return
        }
        dragged = true
        piece.animate().cancel()
        piece.translationX = x
        piece.translationY = y
        if (hypot(x, y - rise) < ATTRACTED_DP * sketch.dp) {
            fit()
        }
    }

    private fun letGo(event: MotionEvent) {
        if (chosen && !grabbed && isOn(event, rise)) {
            fit()
        } else if (dragged && !fitted) {
            glow = 1f
            piece.animate().translationX(0f).translationY(0f).setInterpolator(null).setDuration(220).withEndAction(null)
        }
        grabbed = false
        // The click of the button comes after the finger has left
        piece.post { dragged = false }
    }

    private fun fit() {
        if (fitted) {
            return
        }
        fitted = true
        piece.text = ""
        piece.animate().translationX(0f).translationY(rise).setInterpolator(null).setDuration(120).withEndAction {
            running = true
            piece.isInvisible = true
        }
    }

    private fun step(elapsed: Float) {
        seconds += elapsed
        glow = (glow - elapsed / GLOW_S).coerceAtLeast(0f)
        if (running) {
            run += elapsed / RUN_S
            if (run >= 1f) {
                filled = FULL
            }
        }
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        val top = bar.y
        val bottom = top + bar.height
        val left = bar.x
        val right = left + bar.width
        val middle = (left + right) / 2
        val half = piece.width / 2f
        val round = 20 * dp
        val hole = Path().apply { addRoundRect(middle - half, top, middle + half, bottom, round, round, Path.Direction.CW) }
        val holed = Path().apply {
            addRoundRect(left, top, right, bottom, 24 * dp, 24 * dp, Path.Direction.CW)
            if (!running) op(hole, Path.Op.DIFFERENCE)
        }
        canvas.drawPath(holed, solid(track))

        // It pushes against the edge of the hole, then draws back
        val edge = middle - half + round
        val end = if (running) middle + half + (right - middle - half) * run else edge - (1 - abs(sin(seconds * 2.8f))) * 26 * dp
        val full = Path().apply {
            addRoundRect(left - round, top, end, bottom, round, round, Path.Direction.CW)
            op(holed, Path.Op.INTERSECT)
        }
        canvas.drawPath(full, solid(fill))
        if (glow > 0) {
            canvas.drawPath(hole, stroke(ink, 4f, glow))
        }
    }

    private companion object {
        const val THICKNESS_DP = 48
        const val MARGIN_DP = 8
        const val ATTRACTED_DP = 40
        const val GLOW_S = 0.8f
        const val RUN_S = 0.26f
    }
}
