package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The screen is a window on a room, and the button is stuck to its ceiling: raise the phone to see it, then press
 * it. Who already looks up when the level opens finds it on the floor.
 */
class CeilingButton : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene74, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How high the back of the phone looks, in degrees from the horizon, now and when the level opened. */
    private val gravity = FloatArray(3)
    private var readings = 0
    private var height = 0f
    private var atFirst: Float? = null

    /** 1 when the button is on the ceiling, -1 on the floor. */
    private var way = 1

    /** How far down the room has slid, and how far a finger drags it. */
    private var slid = 0f
    private var dragged = 0f
    private var from: Float? = null
    private var isSeen = false

    private val buttonY get() = slid + dragged - way * BUTTON_DEGREES * PER_DEGREE

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    /** Only up and down matter, along an axis across the screen: it is the same however the screen is turned. */
    override fun onSensorChanged(event: SensorEvent) {
        val kept = if (readings++ == 0) 0f else SMOOTHING
        gravity.indices.forEach { gravity[it] = gravity[it] * kept + event.values[it] * (1 - kept) }
        val weight = sqrt(gravity.fold(0f) { sum, side -> sum + side * side }).coerceAtLeast(0.01f)
        height = asin((-gravity[2] / weight).coerceIn(-1f, 1f)) * 180 / PI.toFloat()
        if (readings == SETTLED) {
            atFirst = height
            way = if (height > TOO_HIGH) -1 else 1
        }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (atFirst != null && abs(finger.x) < KEY_WIDTH / 2 + 16 && abs(finger.y - buttonY) < KEY_HEIGHT / 2 + 16) {
                filled = FULL
            } else {
                from = finger.y
            }
            // It cannot be scrolled: it gives a little, then comes back
            MotionEvent.ACTION_MOVE -> from?.let { dragged = (finger.y - it) * GIVING }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> from = null
        }
    }

    private fun step(seconds: Float) {
        val before = atFirst ?: return
        slid = slid.towards((height - before) * PER_DEGREE, 14f, seconds)
        if (from == null) dragged = dragged.towards(0f, 12f, seconds)
        val moved = (slid + dragged) * scene.unit
        bar.translationY = moved
        // Its entrance moves it too
        if (scene.time > 0.4f) number.translationY = moved
        val isIn = abs(buttonY) < IN_SIGHT
        if (isIn && !isSeen) scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        isSeen = isIn
    }

    private fun Canvas.paint() {
        withTranslation(0f, slid + dragged) {
            surface(1)
            withScale(1f, -1f) { surface(-1) }
        }
        if (!isSeen) arrow()
    }

    /** The ceiling; the floor is the same upside down. The [side] with the button has a round for it. */
    private fun Canvas.surface(side: Int) {
        val edges = scene.edges
        drawRect(edges.left, -FURTHEST, edges.right, -CORNICE, scene.solid(scene.shade(0.1f)))
        for (beam in -4..4) {
            // They spread out as they come over the head
            drawLine(beam * 130f, -CORNICE, beam * 420f, -FURTHEST, scene.line(scene.shade(0.3f), 3f))
        }
        drawLine(edges.left, -CORNICE, edges.right, -CORNICE, scene.line(scene.ink, 5f))
        drawLine(edges.left, -CORNICE + 16, edges.right, -CORNICE + 16, scene.line(scene.shade(0.45f), 3f))
        if (side != way) {
            return
        }
        val y = -BUTTON_DEGREES * PER_DEGREE
        for ((wide, high) in listOf(190f to 104f, 128f to 68f)) {
            drawOval(-wide, y - high, wide, y + high, scene.solid(scene.shade(0.1f)))
            drawOval(-wide, y - high, wide, y + high, scene.line(scene.shade(0.55f), 3f))
        }
        withScale(1f, way.toFloat(), 0f, y) {
            drawRoundRect(-KEY_WIDTH / 2, y - KEY_HEIGHT / 2, KEY_WIDTH / 2, y + KEY_HEIGHT / 2, 20f, 20f, scene.solid(scene.fill))
            drawText("+", 0f, y + 8, scene.lettering(scene.onFill, 24f))
        }
    }

    /** It stays on the glass while the room slides behind. */
    private fun Canvas.arrow() = withTranslation(0f, ARROW_Y - way * abs(sin(scene.time * 2.6f)) * 12) {
        val head = Path().apply {
            moveTo(-20f, way * 12f)
            lineTo(0f, way * -10f)
            lineTo(20f, way * 12f)
        }
        drawPath(head, scene.line(scene.ground, 16f))
        drawPath(head, scene.line(scene.ink, 8f))
    }

    internal companion object {
        const val BUTTON_DEGREES = 50
        private const val PER_DEGREE = 9f
        private const val TOO_HIGH = 30f
        private const val SMOOTHING = 0.85f
        private const val SETTLED = 10
        private const val GIVING = 0.18f
        private const val IN_SIGHT = 150f
        private const val CORNICE = 260f
        private const val FURTHEST = 1100f
        private const val KEY_WIDTH = 104f
        private const val KEY_HEIGHT = 64f
        private const val ARROW_Y = 104f
    }
}
