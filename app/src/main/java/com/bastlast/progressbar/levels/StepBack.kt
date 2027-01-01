package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withScale
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.pow

/**
 * The bar is full, but seen from much too near: two fingers pinched take a step back.
 *
 * HARDCORE: one is drawn in again all the time.
 */
class StepBack : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene55, step = ::step, draw = { paint() }) }
    private var zoom = 1f

    /** The two fingers were this far apart when the level was this near. */
    private var span = 0f
    private var zoomThen = 1f
    private var touching = false
    private var lastTap = -1f
    private var lastTouch = -1f

    private val hasFallen get() = scene.time > SEEN_SECONDS + FALL_SECONDS

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
        bar.isInvisible = true
        // The scene follows only one finger
        scene.setOnTouchListener { _, event ->
            pinch(event)
            true
        }
    }

    private fun pinch(event: MotionEvent) {
        val apart = if (event.pointerCount > 1) hypot(event.getX(0) - event.getX(1), event.getY(0) - event.getY(1)) else 0f
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                touching = true
                // Two taps take a step back too, but not banging on the glass: they come after a rest
                val isRested = scene.time - lastTouch > hard(REST_SECONDS, REST_HARD_SECONDS)
                lastTouch = scene.time
                if (hasFallen && scene.time - lastTap < DOUBLE_SECONDS) {
                    zoom = (zoom / 2).coerceAtLeast(1f)
                    lastTap = -1f
                } else {
                    lastTap = if (isRested) scene.time else -1f
                }
            }
            MotionEvent.ACTION_POINTER_DOWN -> {
                span = apart
                zoomThen = zoom
                lastTap = -1f
            }
            MotionEvent.ACTION_MOVE -> if (hasFallen && span > 0 && apart > 0) {
                zoom = (zoomThen * apart / span).coerceIn(1f, NEAREST)
            }
            MotionEvent.ACTION_POINTER_UP -> span = 0f
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                span = 0f
                touching = false
            }
        }
    }

    private fun step(seconds: Float) {
        if (isHard && hasFallen && !touching && zoom in 1.03f..NEAR) zoom = min(NEAR, zoom * DRAWN_IN.pow(seconds))
        when {
            // The level is seen for a moment, then one falls into it
            !hasFallen -> zoom = 1 + (NEAR - 1) * ((scene.time - SEEN_SECONDS) / FALL_SECONDS).coerceIn(0f, 1f).let { it * it }
            zoom < 1.03f -> {
                zoom = 1f
                filled = FULL
            }
            touching -> Unit
            zoom > NEAR -> zoom = zoom.towards(NEAR, 6f, seconds)
            zoom < 1.3f -> zoom = zoom.towards(1f, 12f, seconds)
        }
    }

    private fun Canvas.paint() = withScale(zoom, zoom, EYE_X, EYE_Y) {
        drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(scene.ink))
        val half = scene.dp(8)
        drawRoundRect(-scene.reach, -half, scene.reach, half, half, half, scene.solid(scene.fill))
    }

    private companion object {
        /** Where one falls: between the number and the bar, to be left with a bit of each. */
        const val EYE_X = 20f
        const val EYE_Y = -37f
        const val NEAR = 7f
        const val NEAREST = 12f
        const val SEEN_SECONDS = 0.9f
        const val FALL_SECONDS = 0.5f
        const val DOUBLE_SECONDS = 0.35f
        const val REST_SECONDS = 0.6f

        /** In the hard version: the same, and how much nearer it comes each second. */
        const val REST_HARD_SECONDS = 0.3f
        const val DRAWN_IN = 1.5f
    }
}
