package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

/**
 * An ordinary level, where nothing answers: it is on the phone of somebody. Two fingers pinched take a step back, then
 * another, until there is a planet, and the planet is the bar.
 *
 * HARDCORE: one is drawn in again all the time.
 */
class StepBack : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene55, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    override val isStepFelt = false

    /** How near one is, and is going to be: less than 0 until the screen is laid out. */
    private var zoom = -1f
    private var goal = 1f
    private var seen = 0f

    /** So close that the phone fills the screen, but for its edges. */
    private val near get() = scene.reach * 0.558f

    /** The two fingers were this far apart when the level was this near. */
    private var span = 0f
    private var zoomThen = 1f
    private var lastTap = -1f
    private var lastTouch = -1f

    private val isOpen get() = scene.time > 0.4f && zoom > 0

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
                // Two taps take a step back too, but not banging on the glass: they come after a rest
                val isRested = scene.time - lastTouch > hard(REST_SECONDS, REST_HARD_SECONDS)
                lastTouch = scene.time
                if (isOpen && scene.time - lastTap < DOUBLE_SECONDS) {
                    goal = (goal * 0.22f).coerceAtLeast(1f)
                    lastTap = -1f
                } else {
                    lastTap = if (isRested) scene.time else -1f
                    // The wrong way, just enough to be felt
                    if (isOpen && goal > 1) zoom *= 1.03f
                }
            }
            MotionEvent.ACTION_POINTER_DOWN -> {
                span = apart
                zoomThen = goal
                lastTap = -1f
            }
            // It takes three hands or so, from the phone to the stars
            MotionEvent.ACTION_MOVE -> if (isOpen && span > 0 && apart > 0) {
                goal = (zoomThen * (apart / span).pow(1.8f)).coerceIn(1f, near * 1.15f)
                zoom = goal
            }
            MotionEvent.ACTION_POINTER_UP -> {
                // It cannot come any nearer
                if (span > 0 && goal > near * 1.1f) shake()
                span = 0f
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> span = 0f
        }
    }

    private fun step(seconds: Float) {
        if (scene.reach <= 0) return
        if (zoom < 0) {
            zoom = near
            goal = near
        }
        if (span == 0f) {
            if (isHard && isOpen && goal > 1) goal = min(near, goal * DRAWN_IN.pow(seconds))
            if (goal > near) goal = near
            if (goal < 1.5f) goal = 1f
            // As fast from the phone as from the planet
            zoom *= (goal / zoom).pow(min(1f, seconds * 8))
            if (zoom < 1.02f) zoom = 1f
        }
        // The whole of it is seen for a moment
        seen = if (zoom <= 1) seen + seconds else 0f
        filled = if (isOpen && seen > 0.55f) FULL else ((1 - ln(zoom) / ln(near)) * FULL).toInt().coerceIn(0, FULL - 1)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        if (zoom < 0) return@run
        // It breathes backwards, as someone who would like to step away
        val breath = if (span > 0 || zoom < 1.5f) 1f else 1 - 0.06f * max(0f, sin(scene.time * 2))
        val size = number.textSize / scene.unit
        abyss(scene.reach, near, max(1f, zoom * breath), filled / FULL.toFloat(), number.text.toString(), scene.baseline - size * 0.364f, size)
    }

    private companion object {
        const val DOUBLE_SECONDS = 0.35f
        const val REST_SECONDS = 0.6f

        /** In the hard version: the same, and how much nearer it comes each second. */
        const val REST_HARD_SECONDS = 0.3f
        const val DRAWN_IN = 2.6f
    }
}
