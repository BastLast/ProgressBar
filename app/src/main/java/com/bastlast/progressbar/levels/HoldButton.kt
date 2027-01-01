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
 * Hold the button down: letting it go empties the bar. It is the one that ran away, found in the snow, and it is cold: a
 * finger that stays on it warms it up, until spring comes.
 *
 * HARDCORE: it slides on the ice, and it takes longer. Losing it is a fall.
 */
class HoldButton : Level(R.layout.one_button) {
    private val scene: Scene by lazy { Scene(this, R.string.scene12, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private val button: View by lazy { findViewById(R.id.button) }
    override val fuse = 25
    private var warm = 0f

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
        warm = warm.towards(filled / 100f, if (filled == 0) 5f else 12f, seconds)
        val shiver = if (isHeld || filled == FULL) 0f else sin(scene.time * 50) * 1.6f
        scene.put(button, x + shiver, BUTTON)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val edges = scene.edges
        icicles(scene.reach, warm)
        fir(-scene.reach + 44, FIELD + 6, 1.1f, warm)
        fir(-scene.reach + 104, FIELD + 10, 0.8f, warm)
        fir(scene.reach - 56, FIELD + 6, 1.2f, warm)
        snowfield(x, edges.left, edges.right, FIELD, max(edges.bottom, FIELD + 30), warm)
        // The track it leaves on the ice
        if (isHard && held > 0) line(0f, FIELD + 4, x, FIELD + 4, shade(0.5f), 4f)
        coldOrWarm(x, BUTTON, warm, if (isHeld || filled == FULL) 1f else 0f)
        buddy(x, BUTTON, 1f, 0f, if (isHeld) 0f else 0.4f + 0.3f * sin(time * 2), if (isHeld || filled == FULL) 1f else 0f, 0f, 0f, 0f)
        snowfall(edges.left, edges.right, edges.top, FIELD, warm)
    }

    private companion object {
        const val BUTTON = 108f
        const val FIELD = 152f

        /** How far it slides, and how far from its middle a finger still has it. */
        const val SLIDE = 150f
        const val HALF_WIDTH = 62f
        const val HALF_HEIGHT = 58f
    }
}
