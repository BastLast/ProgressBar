package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Hold the button down: letting it go empties the bar. It is the nozzle of a petrol pump, in the tank of a pick-up that
 * waits; full, off it goes.
 *
 * HARDCORE: its brake is off, and the nozzle goes with it, for longer. Losing it is a fall.
 */
class HoldButton : Level(R.layout.one_button) {
    private val scene: Scene by lazy { Scene(this, R.string.scene12, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private val button: View by lazy { findViewById(R.id.button) }
    override val fuse = 25
    private var tank = 0f

    /** Seconds since the pick-up drove off. */
    private var leaving = 0f

    /** In the HARDCORE mode: where the finger is, for how long, and where the button has slid to. */
    private var finger: PointF? = null
    private var held = 0f

    @VisibleForTesting
    internal var x = 0f
        private set
    private val isHeld get() = if (isHard) finger != null else button.isPressed

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        if (isHard) {
            // The finger is followed by the scene: a button forgets one that slides out of it
            button.isClickable = false
            every(70) { if (isHeld) filled += 1 }
        } else {
            every(30) { if (button.isPressed) filled += 1 else if (filled > 0) fail() }
        }
    }

    private fun touch(action: Int, place: PointF) {
        if (!isHard || filled == FULL) return
        val isOn = abs(place.x - x) < HALF_WIDTH && abs(place.y - BUTTON) < HALF_HEIGHT
        when (action) {
            MotionEvent.ACTION_DOWN -> if (isOn) finger = PointF(place.x, place.y)
            MotionEvent.ACTION_MOVE -> finger?.set(place)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (finger != null) lose()
        }
    }

    private fun lose() {
        finger = null
        fall()
    }

    private fun step(seconds: Float) {
        val place = finger
        if (place != null && filled < FULL) {
            held += seconds
            // Slowly at first, to one side then the other
            x = SLIDE * sin(held * 0.28f) * min(1f, held)
            if (abs(place.x - x) > HALF_WIDTH || abs(place.y - BUTTON) > HALF_HEIGHT) lose()
        }
        if (filled == FULL) leaving += seconds
        tank = tank.towards(filled / 100f, if (filled == 0) 5f else 12f, seconds)
        scene.put(button, x, BUTTON)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val edges = scene.edges
        forecourt(scene.reach, edges.left, edges.right, FIELD, max(edges.bottom, FIELD + 30))
        refuel(x, BUTTON, scene.reach - 36, tank, if (isHeld && filled < FULL) 1f else 0f, 520 * leaving * leaving)
    }

    private companion object {
        const val BUTTON = 108f
        const val FIELD = 152f

        /** How far it slides, and how far from its middle a finger still has it. */
        const val SLIDE = 120f
        const val HALF_WIDTH = 62f
        const val HALF_HEIGHT = 58f
    }
}
