package com.bastlast.progressbar.levels

import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Build
import android.os.Bundle
import android.view.MotionEvent
import android.view.Surface
import android.view.WindowManager
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Roll the ball into a true hole of the screen, that of the camera: see [GolfMole] for the course around it. Twice.
 *
 * HARDCORE: the mole has dug other holes on the way. A ball that falls into one of them is a fall.
 */
class CameraHole : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene54, step = ::step, draw = { golf.draw(this) }, touch = ::touch) }
    private val golf by lazy { GolfMole(scene) }
    override val fuse = 60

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

    /** The hole of the mole it falls into, if it does. */
    private var trapped: Pair<Float, Float>? = null

    /** The hole of the camera, or one drawn where it could be. */
    private var hole: RectF? = null

    /** The way from the ball to the hole, by the path between those of the mole, for who plays it in the tests. */
    @VisibleForTesting
    internal val toHole: PointF
        get() {
            val hole = hole ?: return PointF()
            val isOffThePath = isHard && ballY > 26 && abs(ballX - hole.centerX()) > 130
            return if (isOffThePath) PointF(0f, 8 - ballY) else PointF(hole.centerX() - ballX, hole.centerY() - ballY)
        }

    /** The same, whatever is on the way. */
    @VisibleForTesting
    internal val straight get() = PointF((hole?.centerX() ?: ballX) - ballX, (hole?.centerY() ?: ballY) - ballY)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Without this, older phones keep a black band around the camera
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        scene.keepScreenOn = true
        golf.isDug = isHard
    }

    override fun onResume() {
        forget()
        super.onResume()
    }

    /** How the phone is held is taken anew. */
    @VisibleForTesting
    internal fun forget() {
        readings = 0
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

    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && hypot(finger.x - ballX, finger.y - ballY) < 48) golf.refuse()
    }

    private fun step(elapsed: Float) {
        if (scene.width == 0) return
        if (hole == null) {
            findHole()
            putBack()
        }
        val hole = hole ?: return
        if (falling == null) roll(hole, elapsed) else fallIn(hole, elapsed)
        golf.holeX = hole.centerX()
        golf.holeY = hole.centerY()
        golf.holeWide = hole.width() / 2
        golf.holeHigh = hole.height() / 2
        golf.ballX = ballX
        golf.ballY = ballY
        golf.ballSize = 1 - (falling ?: 0f)
        golf.isBallOut = filled < FULL
        golf.step(elapsed)
    }

    private fun fallIn(hole: RectF, elapsed: Float) {
        val next = (falling ?: 0f) + elapsed / FALL_S
        val (x, y) = trapped ?: (hole.centerX() to hole.centerY())
        falling = next
        ballX += (x - ballX) * 0.3f
        ballY += (y - ballY) * 0.3f
        if (next >= 1f && trapped != null) {
            fall()
        } else if (next >= 1f) {
            falling = null
            putBack()
            golf.holed++
            filled = golf.holed * FULL / FALLS
        }
    }

    private fun roll(hole: RectF, elapsed: Float) {
        val edges = scene.edges
        val slowing = exp(-SLOWING * elapsed)
        speedX = (speedX + leanX * PULL * elapsed) * slowing
        speedY = (speedY + leanY * PULL * elapsed) * slowing
        ballX += speedX * elapsed
        ballY += speedY * elapsed
        if (ballX < edges.left + RADIUS || ballX > edges.right - RADIUS) speedX *= -BOUNCE
        if (ballY < edges.top + RADIUS || ballY > edges.bottom - RADIUS) speedY *= -BOUNCE
        ballX = ballX.coerceIn(edges.left + RADIUS, edges.right - RADIUS)
        ballY = ballY.coerceIn(edges.top + RADIUS, edges.bottom - RADIUS)
        if (hypot(ballX - hole.centerX(), ballY - hole.centerY()) < max(CAUGHT, min(hole.width(), hole.height()) / 2 + AROUND)) {
            falling = 0f
            return
        }
        trapped = golf.traps.firstOrNull { (x, y) -> hypot(ballX - x, ballY - y) < TRAPPING } ?: return
        falling = 0f
        play(Sound.DROP)
    }

    private fun putBack() {
        ballX = scene.reach * 0.5f
        ballY = scene.edges.bottom * 0.5f
        speedX = 0f
        speedY = 0f
    }

    /** The system gives a box that runs to the edge of the screen, and from Android 12 the true shape of the hole. */
    private fun findHole() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val cutout = window.decorView.rootWindowInsets?.displayCutout
            val box = cutout?.boundingRects?.map(::RectF)?.firstOrNull { !it.isEmpty }
            if (box != null) {
                golf.isReal = true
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
                }?.let { RectF(scene.toX(it.left), scene.toY(it.top), scene.toX(it.right), scene.toY(it.bottom)) }
                return
            }
        }
        val edges = scene.edges
        hole = RectF(edges.left + 20, edges.centerY() - 15, edges.left + 50, edges.centerY() + 15)
    }

    private companion object {
        const val RADIUS = 17f

        /** How near the middle of the hole the ball falls in, or how far from the edge of a larger one. */
        const val CAUGHT = 26f
        const val AROUND = 7f
        const val FIRST_READINGS = 10
        const val PULL = 1_100f
        const val SLOWING = 0.9f
        const val BOUNCE = 0.45f
        const val FALL_S = 0.3f
        const val FALLS = 2

        /** How near the middle of a hole of the mole the ball falls in. */
        const val TRAPPING = 19f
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
