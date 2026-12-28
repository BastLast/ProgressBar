package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.random.Random

/**
 * A safe, whose dial stays upright while the phone turns around it like a wheel: to the right until it clicks,
 * then to the left, then to the right. Gravity tells how far, or the gyroscope when the phone lies flat.
 */
class Level89 : SensorLevel(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_GYROSCOPE) {
    private val scene: Scene by lazy { Scene(this, R.string.scene89, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where it clicks, in degrees from how the phone was first held: never enough to twist the wrists. */
    private val notches = listOf(Random.nextInt(32, 48), -Random.nextInt(22, 40), Random.nextInt(18, 40))
    private var clicks = 0

    /** How far the phone is turned, clockwise. */
    private var angle = 0f
    private val gravity = FloatArray(2)
    private var readings = 0
    private var upright: Float? = null
    private var rotation: Int? = null
    private var lastTurn = 0L

    private var drawnAngle = 0f
    private var clack = 0f
    private var opening = 0f
    private val bolts = FloatArray(notches.size) { 1f }

    /** The dial gives way a little under the finger, never more. */
    private var grip: Float? = null
    private var give = 0f

    private val way get() = if (clicks % 2 == 0) 1 else -1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onPause() {
        super.onPause()
        readings = 0
        upright = null
        lastTurn = 0
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) weigh(event) else spin(event)
    }

    private fun weigh(event: SensorEvent) {
        // Coming from another screen, the display may still be turning: the phone is not
        window.decorView.display?.rotation?.takeIf { it != rotation }?.let {
            rotation = it
            readings = 0
            upright = null
        }
        val (right, up) = event.onScreen(this)
        // A shaken phone weighs more or less than it should: that is no turning
        if (hypot(hypot(right, up), event.values[2]) !in LIGHTEST..HEAVIEST) {
            return
        }
        val kept = if (readings++ == 0) 0f else SMOOTHING
        gravity[0] = gravity[0] * kept + right * (1 - kept)
        gravity[1] = gravity[1] * kept + up * (1 - kept)
        if (hypot(gravity[0], gravity[1]) < STANDING) {
            upright = null
            return
        }
        val now = Math.toDegrees(atan2(-gravity[0], gravity[1]).toDouble()).toFloat()
        upright?.let { turn((now - it + 540) % 360 - 180) }
        upright = now
    }

    private fun spin(event: SensorEvent) {
        if (upright == null && lastTurn != 0L) {
            // The gyroscope counts anticlockwise
            turn(-Math.toDegrees(event.values[2].toDouble()).toFloat() * (event.timestamp - lastTurn) / 1e9f)
        }
        lastTurn = event.timestamp
    }

    private fun turn(degrees: Float) {
        val before = floor(angle / GRADUATION)
        angle += degrees
        if (floor(angle / GRADUATION) != before) {
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        val notch = notches.getOrNull(clicks) ?: return
        if ((angle - notch) * way >= 0) {
            clicks++
            clack = 1f
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            play(Sound.CLICK)
            filled = clicks * (FULL - 1) / notches.size
        }
    }

    private fun touch(action: Int, finger: PointF) {
        val at = Math.toDegrees(atan2(finger.y - DIAL_Y, finger.x).toDouble()).toFloat()
        when (action) {
            MotionEvent.ACTION_DOWN -> if (hypot(finger.x, finger.y - DIAL_Y) < DIAL + 24) grip = at
            MotionEvent.ACTION_MOVE -> grip?.let { give = ((at - it + 540) % 360 - 180).coerceIn(-GIVE, GIVE) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (abs(give) == GIVE) shake()
                grip = null
            }
        }
    }

    private fun step(seconds: Float) {
        drawnAngle = drawnAngle.towards(angle, 18f, seconds)
        clack = (clack - seconds * 2.2f).coerceAtLeast(0f)
        if (grip == null) give = give.towards(0f, 14f, seconds)
        bolts.indices.forEach { bolts[it] = bolts[it].towards(if (it < clicks) 0f else 1f, 14f, seconds) }
        if (clicks == notches.size) {
            opening += seconds / OPENING_SECONDS
            if (opening >= 1) filled = FULL
        }
    }

    private fun Canvas.paint() {
        val ajar = (opening * 1.6f - 0.6f).coerceIn(0f, 1f)
        // The wall the bolts go into
        for (row in bolts.indices) {
            val y = DIAL_Y + (row - 1) * 54
            drawRoundRect(DOOR + 8, y - 17, DOOR + 40, y + 17, 6f, 6f, scene.solid(scene.shade(0.3f)))
            drawRoundRect(DOOR - 20, y - 10, DOOR + 30 * bolts[row], y + 10, 5f, 5f, scene.solid(scene.ink))
        }
        withScale(1 - ajar * 0.35f, 1f, -DOOR, 0f) {
            drawRoundRect(-DOOR, DOOR_TOP, DOOR, DOOR_BOTTOM, 18f, 18f, scene.solid(scene.shade(0.12f)))
            drawRoundRect(-DOOR, DOOR_TOP, DOOR, DOOR_BOTTOM, 18f, 18f, scene.line(scene.ink, 4f))
            for (y in listOf(-52f, 52f)) {
                drawLine(-DOOR - 8, DIAL_Y + y - 14, -DOOR - 8, DIAL_Y + y + 14, scene.line(scene.ink, 8f))
            }
            withTranslation(0f, DIAL_Y) { dial() }
        }
    }

    private fun Canvas.dial() {
        drawCircle(0f, 0f, DIAL, scene.solid(scene.ground))
        drawCircle(0f, 0f, DIAL, scene.line(scene.ink, 4f))
        withRotation(-drawnAngle + give) {
            for (tick in 1 until 36) {
                val long = if (tick % 3 == 0) 13f else 7f
                withRotation(tick * GRADUATION) { drawLine(0f, -DIAL + 9, 0f, -DIAL + 9 + long, scene.line(scene.shade(0.7f), if (tick % 3 == 0) 3.5f else 2.5f)) }
            }
            // The mark, always upwards, thicker for an instant when it clicks
            drawLine(0f, -DIAL + 9, 0f, -DIAL + 27, scene.line(scene.fill, 9f + clack * 9))
        }
        // The pointer of the door grows when the notch is near
        val near = notches.getOrNull(clicks)?.let { (1 - abs(angle - it) / NEAR).coerceIn(0f, 1f) } ?: 1f
        withTranslation(0f, -DIAL - 2) {
            val size = 1 + near * 0.5f + clack * 0.3f
            withScale(size, size) {
                drawPath(POINTER, scene.line(scene.shade(0.12f), 5f))
                drawPath(POINTER, scene.solid(scene.ink))
            }
        }
        if (clicks < notches.size) {
            arrow()
        } else {
            drawPath(TICK, scene.line(scene.ink, 8f))
        }
    }

    /** Which way to turn the phone. */
    private fun Canvas.arrow() = withScale(way.toFloat(), 1f) {
        val beat = scene.time % 1.6f / 1.6f
        withRotation(-50 + 34 * (1 - (1 - beat) * (1 - beat))) {
            val size = 28f + clack * 5
            drawArc(-size, -size, size, size, -150f, 210f, false, scene.line(scene.ink, 7f))
            withRotation(60f) {
                drawPath(Path().apply {
                    moveTo(size - 13, -3f)
                    lineTo(size, 12f)
                    lineTo(size + 13, -3f)
                }, scene.line(scene.ink, 7f))
            }
        }
    }

    private companion object {
        const val LIGHTEST = 7.5f
        const val HEAVIEST = 12.5f
        const val SMOOTHING = 0.8f

        /** Under this weight along the screen, the phone lies too flat for gravity to tell how it turns. */
        const val STANDING = 3f
        const val GRADUATION = 10f
        const val GIVE = 7f
        const val NEAR = 16f
        const val OPENING_SECONDS = 0.7f
        const val DOOR = 180f
        const val DOOR_TOP = 26f
        const val DOOR_BOTTOM = 212f
        const val DIAL_Y = 126f
        const val DIAL = 70f
        val POINTER = Path().apply {
            moveTo(-10f, -16f)
            lineTo(10f, -16f)
            lineTo(0f, 0f)
            close()
        }
        val TICK = Path().apply {
            moveTo(-18f, 0f)
            lineTo(-5f, 14f)
            lineTo(20f, -14f)
        }
    }
}
