package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.animation.BounceInterpolator
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.cos

/**
 * The button is not a button: it is the piece the bar lacks. Drag it into the hole, or touch one then the other. See
 * [GapBridge] for who waits for it.
 *
 * In the hard version the hole slides from side to side. Let go of beside it, the piece falls in the river.
 */
class MissingPiece : Level(R.layout.level37_piece) {
    private val piece: Button by lazy { findViewById(R.id.button) }
    private val scene: Scene by lazy { Scene(this, R.string.scene37, behind = true, step = ::step, draw = { bridge.draw(this) }) }
    private val bridge by lazy { GapBridge(scene) }
    private val dp get() = resources.displayMetrics.density
    override val fuse = 20

    /** How far the middle of the hole is from that of the bar. */
    @VisibleForTesting
    internal var swing = 0f
        private set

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
        bar.updateLayoutParams { height = (THICKNESS_DP * dp).toInt() }
        bar.isInvisible = true
        listOf(R.id.level, R.id.controls).forEach { findViewById<ViewGroup>(it).clipChildren = false }
        scene.isVisible = true
        // The splash
        scene.outlives = true
    }

    /** Pressed like any button, it jumps towards its place and falls back. */
    override fun press(view: View) {
        if (dragged || fitted) {
            return
        }
        // In the hard version it has to be let go of in the hole
        chosen = !isHard
        bridge.glow = 1f
        piece.animate().translationY(rise * 0.4f).setDuration(140).withEndAction {
            piece.animate().translationY(0f).setInterpolator(BounceInterpolator()).setDuration(420).withEndAction(null)
        }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        val handled = super.dispatchTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                grabbed = !fitted && isOn(event, 0f, 0f)
                startX = event.x
                startY = event.y
            }
            MotionEvent.ACTION_MOVE -> if (grabbed && !fitted) drag(event.x - startX, event.y - startY)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> letGo(event)
        }
        return handled
    }

    private fun isOn(event: MotionEvent, higher: Float, aside: Float): Boolean {
        val top = findViewById<View>(R.id.controls).top + piece.top + piece.height / 2f + higher
        return abs(event.x - bar.left - bar.width / 2f - aside) < piece.width / 2f + MARGIN_DP * dp &&
            abs(event.y - top) < piece.height / 2f + MARGIN_DP * dp
    }

    private fun drag(x: Float, y: Float) {
        if (!dragged && hypot(x, y) < MARGIN_DP * dp) {
            return
        }
        dragged = true
        piece.animate().cancel()
        piece.translationX = x
        piece.translationY = y
        if (!isHard && hypot(x, y - rise) < ATTRACTED_DP * dp) {
            fit()
        }
    }

    private fun letGo(event: MotionEvent) {
        val aside = swing * scene.unit
        if (chosen && !grabbed && isOn(event, rise, aside)) {
            fit()
        } else if (isHard && dragged && !fitted && abs(piece.translationY - rise) < bar.height) {
            if (abs(piece.translationX - aside) < HARD_NEAR * scene.unit) fit() else drown()
        } else if (dragged && !fitted) {
            bridge.glow = 1f
            piece.animate().translationX(0f).translationY(0f).setInterpolator(null).setDuration(220).withEndAction(null)
        }
        grabbed = false
        // The click of the button comes after the finger has left
        piece.post { dragged = false }
    }

    /** Let go of beside the hole. */
    private fun drown() {
        bridge.splash = 1f
        piece.isInvisible = true
        fall()
    }

    private fun fit() {
        if (fitted) {
            return
        }
        fitted = true
        piece.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        piece.text = ""
        piece.animate().translationX(swing * scene.unit).translationY(rise).setInterpolator(null).setDuration(120).withEndAction {
            running = true
            piece.isInvisible = true
        }
    }

    private fun step(elapsed: Float) {
        if (isHard && !fitted && !isFallen) swing = cos(scene.time * HARD_SPEED / HARD_FAR) * HARD_FAR
        if (running) {
            run += elapsed / RUN_S
            if (run >= 1f) filled = FULL
        }
        bridge.half = piece.width / 2f / scene.unit
        bridge.home = -rise / scene.unit
        bridge.gap = swing
        bridge.isFitted = running
        bridge.gone = run.coerceAtMost(1f)
        bridge.step(elapsed)
    }

    private companion object {
        const val THICKNESS_DP = 48
        const val MARGIN_DP = 8
        const val ATTRACTED_DP = 40
        const val RUN_S = 0.9f

        /** In the hard version, how far the hole slides on each side and how fast at most, in units of the drawing. */
        const val HARD_FAR = 150f
        const val HARD_SPEED = 80f
        const val HARD_NEAR = 32f
    }
}
