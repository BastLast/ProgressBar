package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.RectF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Build
import android.os.Bundle
import android.view.MotionEvent
import android.view.Surface
import android.view.WindowManager
import com.bastlast.progressbar.R
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** Roll the ball into a true hole of the screen, that of the camera. */
class CameraHole : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val sketch by lazy { Sketch(this, R.string.scene54, ::step) { drawLevel(it) } }
    private var seconds = 0f

    private var ballX = 0f
    private var ballY = 0f
    private var speedX = 0f
    private var speedY = 0f

    /** How far the phone leans, compared with how it was held when the level began: nobody plays it flat. */
    private var leanX = 0f
    private var leanY = 0f
    private var restX = 0.0
    private var restY = 0.0
    private var readings = 0

    /** From 0, about to fall, to 1, gone. */
    private var falling: Float? = null
    private var trembling = 0f

    /** The hole of the camera, or one drawn where it could be. */
    private var hole: RectF? = null
    private var drawn = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Without this, older phones keep a black band around the camera
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        sketch.keepScreenOn = true
        sketch.show(over = true)
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onResume() {
        readings = 0
        super.onResume()
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (right, up) = event.onScreen(this)
        val z = event.values[2]
        val angleX = asin((right / hypot(hypot(right, up), z).coerceAtLeast(1f)).toDouble())
        val angleY = atan2(up, z).toDouble()
        if (readings < FIRST_READINGS) {
            restX = (restX * readings + angleX) / (readings + 1)
            restY = (restY * readings + angleY) / (readings + 1)
            readings++
        }
        leanX = -sin(angleX - restX).toFloat()
        leanY = sin(angleY - restY).toFloat()
    }

    /** Pushed with a finger, the ball only trembles. */
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked != MotionEvent.ACTION_UP && hypot(event.x - ballX, event.y - ballY) < 48 * sketch.dp) {
            trembling = 1f
        }
        return true
    }

    private fun step(elapsed: Float) {
        if (sketch.width == 0) {
            return
        }
        if (hole == null) {
            findHole()
            putBack()
        }
        val hole = hole ?: return
        seconds += elapsed
        trembling = (trembling - elapsed * 2).coerceAtLeast(0f)

        falling?.let {
            val next = it + elapsed / FALL_S
            falling = next
            ballX += (hole.centerX() - ballX) * 0.3f
            ballY += (hole.centerY() - ballY) * 0.3f
            if (next >= 1f) {
                falling = null
                putBack()
                filled += FULL / FALLS
            }
            return
        }

        val radius = RADIUS_DP * sketch.dp
        val slowing = exp(-SLOWING * elapsed)
        speedX = (speedX + leanX * PULL * sketch.dp * elapsed) * slowing
        speedY = (speedY + leanY * PULL * sketch.dp * elapsed) * slowing
        ballX += speedX * elapsed
        ballY += speedY * elapsed
        if (ballX < radius || ballX > sketch.width - radius) {
            speedX *= -BOUNCE
        }
        if (ballY < radius || ballY > sketch.height - radius) {
            speedY *= -BOUNCE
        }
        ballX = ballX.coerceIn(radius, sketch.width - radius)
        ballY = ballY.coerceIn(radius, sketch.height - radius)
        if (hypot(ballX - hole.centerX(), ballY - hole.centerY()) < min(hole.width(), hole.height()) / 2 + CAUGHT_DP * sketch.dp) {
            falling = 0f
        }
    }

    private fun putBack() {
        ballX = sketch.width * 0.72f
        ballY = sketch.height * 0.74f
        speedX = 0f
        speedY = 0f
    }

    /** The system gives a box that runs to the edge of the screen, and from Android 12 the true shape of the hole. */
    private fun findHole() {
        val dp = sketch.dp
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val cutout = window.decorView.rootWindowInsets?.displayCutout
            val box = cutout?.boundingRects?.map(::RectF)?.firstOrNull { !it.isEmpty }
            if (box != null) {
                hole = box
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val shape = Path().apply { addRect(box, Path.Direction.CW) }
                    cutout.cutoutPath?.let { shape.op(it, Path.Op.INTERSECT) }
                    @Suppress("DEPRECATION")
                    RectF().also { shape.computeBounds(it, true) }.takeIf { !it.isEmpty }?.let { hole = it }
                }
                // In a box longer than wide the lens is at the end away from the edge
                hole = hole?.let {
                    when {
                        it.width() <= it.height() * 1.2f -> it
                        it.left <= 1f -> RectF(it.right - it.height(), it.top, it.right, it.bottom)
                        else -> RectF(it.left, it.top, it.left + it.height(), it.bottom)
                    }
                }
                return
            }
        }
        drawn = true
        val centre = sketch.height / 2f
        hole = RectF(18 * dp, centre - 13 * dp, 44 * dp, centre + 13 * dp)
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        val hole = hole ?: return
        val centreX = hole.centerX()
        val centreY = hole.centerY()
        val size = min(hole.width(), hole.height()) / 2
        for (ring in 0..1) {
            val grown = (seconds / 1.6f + ring * 0.5f) % 1f
            canvas.drawCircle(centreX, centreY, size + (4 + 26 * grown) * dp, stroke(fill, 3f, 1 - grown))
        }
        if (drawn) {
            canvas.drawCircle(centreX, centreY, size, solid(ground))
            canvas.drawCircle(centreX, centreY, size, stroke(ink, 2.5f))
        }

        val left = 1 - (falling ?: 0f)
        val shake = trembling * 3 * dp
        val shownX = ballX + (Random.nextFloat() - 0.5f) * 2 * shake
        val shownY = ballY + (Random.nextFloat() - 0.5f) * 2 * shake
        val radius = RADIUS_DP * dp * left
        canvas.drawCircle(shownX, shownY, radius + 3 * dp * left, solid(ground))
        canvas.drawCircle(shownX, shownY, radius, solid(fill))
        canvas.drawArc(shownX - radius * 0.62f, shownY - radius * 0.62f, shownX + radius * 0.62f, shownY + radius * 0.62f, 190f, 70f, false, stroke(ground, 2.5f * left))
    }

    private companion object {
        const val RADIUS_DP = 15
        const val CAUGHT_DP = 9
        const val FIRST_READINGS = 10
        const val PULL = 1_100
        const val SLOWING = 0.9f
        const val BOUNCE = 0.45f
        const val FALL_S = 0.3f
        const val FALLS = 2
    }
}

/**
 * What the accelerometer feels towards the right of the screen, then towards its top, however the screen is
 * turned: the axes of the sensors are those of the phone, or of the tablet, held its usual way.
 */
internal fun SensorEvent.onScreen(level: Level): Pair<Float, Float> {
    val (x, y) = values
    return when (level.window.decorView.display?.rotation) {
        Surface.ROTATION_90 -> -y to x
        Surface.ROTATION_180 -> -x to -y
        Surface.ROTATION_270 -> y to -x
        else -> x to y
    }
}
