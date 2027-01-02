package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.Surface
import androidx.annotation.StringRes
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * Point the top of the screen to the north, or to the south for who already faces north: the letter that is painted has
 * to come under the mark. The compass lies on a map whose scale is the bar, and the way on it is walked as the bar fills.
 *
 * HARDCORE: three courses, one after the other, that no letter tells: each is painted on the card of the compass.
 */
class Compass : SensorLevel(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_MAGNETIC_FIELD) {
    private val scene: Scene by lazy { Scene(this, R.string.scene23, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var gravity: FloatArray? = null
    private var magnet: FloatArray? = null
    private var target: Double? = null
    private var held = 0

    /** How many courses are behind, in the hard version. */
    private var legs = 0

    @VisibleForTesting
    internal val course get() = target

    override val fuse = 45

    /** Where the top of the screen was last seen pointing; and the needle, which takes its time, in degrees. */
    private var heading: Double? = null
    private var needle = -38f
    private var swing = 0f
    private var walked = 0f

    /** How near the mark the letter is, and how long ago it was reached. */
    private var near = 0f
    private var found = 0f

    private val middle get() = scene.edges.bottom / 2 + 6
    private val way = Path()
    private val done = Path()
    private val hills = Path()
    private val measure = PathMeasure()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        every(50) { compare() }
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            gravity = smooth(gravity, event.values)
        } else {
            magnet = smooth(magnet, event.values)
        }
    }

    private fun smooth(before: FloatArray?, now: FloatArray): FloatArray =
        before?.let { FloatArray(3) { axis -> it[axis] + (now[axis] - it[axis]) * SMOOTHING } } ?: now.copyOf(3)

    private fun compare() {
        val heading = heading() ?: return
        this.heading = heading
        val goal = target ?: choose(heading).also { target = it }
        val away = abs((heading - goal + 540) % 360 - 180)

        // It has to stay there for a moment, so that turning past it is not enough
        held = if (away < CLOSE_ENOUGH) held + 1 else 0
        if (isHard) {
            val share = if (held >= HELD_LONG_ENOUGH) 1f else ((180 - away) / (180 - CLOSE_ENOUGH)).toFloat().coerceAtMost(1f) * 0.9f
            filled = ((legs + share) * FULL / LEGS).toInt()
            if (share == 1f && filled < FULL) goOn(heading)
            return
        }
        filled = if (held >= HELD_LONG_ENOUGH) FULL else ((180 - away) * (FULL - 1) / (180 - CLOSE_ENOUGH)).toInt().coerceAtMost(FULL - 1)
    }

    private fun goOn(heading: Double) {
        legs++
        held = 0
        target = choose(heading)
        found = 0.01f
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        play(Sound.CLICK)
    }

    private fun choose(heading: Double): Double = if (isHard) (heading + Random.nextInt(90, 270)) % 360 else if (abs((heading + 180) % 360 - 180) < 60) 180.0 else 0.0

    /** Where the top of the screen points, in degrees from the north. */
    private fun heading(): Double? {
        val turned = FloatArray(9)
        if (!SensorManager.getRotationMatrix(turned, null, gravity ?: return null, magnet ?: return null)) {
            return null
        }
        val (x, y) = when (window.decorView.display?.rotation) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val held = FloatArray(9)
        SensorManager.remapCoordinateSystem(turned, x, y, held)
        return (Math.toDegrees(SensorManager.getOrientation(held, FloatArray(3))[0].toDouble()) + 360) % 360
    }

    /** Tapped, the glass makes the needle jump. */
    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && hypot(finger.x, finger.y - middle) < CASE) swing += if (finger.x > 0) 420 else -420
    }

    private fun step(seconds: Float) {
        // Never quite still; and without a magnet, lost
        val goal = heading?.let { -it.toFloat() + sin(scene.time * 7) * 1.2f } ?: (-38 + sin(scene.time * 1.3f) * 16)
        val away = ((goal - needle) % 360 + 540) % 360 - 180
        swing = (swing + away * 70 * seconds) * exp(-5 * seconds)
        needle += swing * seconds
        walked = walked.towards(filled / FULL.toFloat(), 7f, seconds)
        near = near.towards(if (held > 0) 1f else 0f, 10f, seconds)
        if (filled == FULL || found > 0) found += seconds
        if (found > 0.6f && filled < FULL) found = 0f
    }

    private fun Canvas.paint() {
        if (way.isEmpty) survey()
        map()
        withTranslation(0f, middle) {
            case()
            withRotation(needle) { rose() }
            glass()
        }
    }

    /** What is on the map, once for all. */
    private fun survey() {
        val (far, low) = scene.reach to scene.edges.bottom
        way.moveTo(-far + 8, low - 30)
        way.cubicTo(-far * 0.75f, low - 120, -far * 0.62f, low + 20, -far * 0.44f, low - 74)
        way.cubicTo(-far * 0.2f, 40f, far * 0.2f, low + 10, far * 0.42f, low - 60)
        way.cubicTo(far * 0.6f, low - 150, far * 0.66f, low - 20, far * 0.84f, 74f)
        measure.setPath(way, false)
        for ((x, y, size) in listOf(Triple(-far * 0.68f, 92f, 1f), Triple(far * 0.64f, low - 62, 1.1f), Triple(-far * 0.05f, low, 0.9f))) {
            for (ring in 1..4) {
                for (point in 0..40) {
                    val turn = point * PI.toFloat() / 20
                    val wide = ring * 21 * size * (1 + 0.16f * sin(turn * 3 + x) + 0.1f * cos(turn * 2 + ring * 0.4f))
                    val (px, py) = x + wide * 1.5f * cos(turn) to y + wide * 0.8f * sin(turn)
                    if (point == 0) hills.moveTo(px, py) else hills.lineTo(px, py)
                }
            }
        }
    }

    private fun Canvas.map() {
        val (far, low) = scene.reach to scene.edges.bottom + 30
        save()
        drawRoundRect(-far - 24, -24f, far + 24, low, 12f, 12f, scene.solid(scene.shade(0.1f)))
        clipRect(-far - 24, 24f, far + 24, low)
        drawPath(hills, scene.line(scene.shade(0.22f), 2f))
        restore()
        for (fold in listOf(-far * 0.36f, far * 0.36f)) drawLine(fold, -22f, fold, low, scene.line(scene.ground.faded(0.7f), 2.5f))
        // The scale
        for (mark in 0..20) {
            val x = -far + 8 + mark * (far - 8) / 10
            drawLine(x, scene.dp(8) + 5, x, scene.dp(8) + if (mark % 5 == 0) 15 else 10, scene.line(scene.shade(0.5f), 2f))
        }
        for (step in 0 until STEPS) {
            val from = measure.length * step / STEPS
            done.rewind()
            measure.getSegment(from, from + measure.length / STEPS * 0.55f, done, true)
            drawPath(done, scene.line(if (step < walked * STEPS) scene.fill else scene.shade(0.42f), 4f))
        }
        val (x, y) = far * 0.84f + 10 to 62f
        val size = 9 + 3 * walked + sin(min(1f, found * 3) * PI.toFloat()) * 9
        for (lean in listOf(-1, 1)) drawLine(x - size, y - lean * size, x + size, y + lean * size, scene.line(if (walked > 0.97f) scene.fill else scene.ink, 5f))
    }

    private fun Canvas.case() {
        // What it hangs by
        drawCircle(-CASE - 27, 0f, 15f, scene.line(scene.ground, 11f))
        drawCircle(-CASE - 27, 0f, 15f, scene.line(scene.shade(0.6f), 5f))
        drawRoundRect(-CASE - 15, -11f, -CASE + 10, 11f, 5f, 5f, scene.solid(scene.shade(0.6f)))
        drawCircle(0f, 0f, CASE + 4, scene.solid(scene.ground))
        drawCircle(0f, 0f, CASE, scene.solid(scene.shade(0.75f)))
        drawCircle(0f, 0f, CASE - 7, scene.solid(scene.shade(0.3f)))
        for (mark in 0 until 72) withRotation(mark * 5f) {
            drawLine(0f, -CASE + 11, 0f, -CASE + if (mark % 9 == 0) 18 else 14, scene.line(scene.shade(0.8f), 1.6f))
        }
        drawCircle(0f, 0f, DIAL, scene.solid(scene.ground))
    }

    /** The card turns with its needle. */
    private fun Canvas.rose() {
        for (point in 7 downTo 0) withRotation(point * 45f) {
            val long = if (point % 2 == 0) 46f else 30f
            for (side in listOf(-1, 1)) {
                done.rewind()
                done.moveTo(0f, 0f)
                done.lineTo(side * 9f, -11f)
                done.lineTo(0f, -long)
                done.close()
                drawPath(done, scene.solid(scene.shade(if (side < 0) 0.34f else 0.2f)))
            }
        }
        val isSouth = target == 180.0
        letter(R.string.north, 0f, !isSouth && !isHard)
        letter(R.string.south, 180f, isSouth && !isHard)
        for (side in listOf(90f, 270f)) withRotation(side) { drawCircle(0f, -DIAL + 20, 3.5f, scene.solid(scene.shade(0.5f))) }
        for (end in listOf(0f, 180f)) withRotation(end) {
            done.rewind()
            done.moveTo(-8.5f, 0f)
            done.lineTo(0f, -DIAL + 36)
            done.lineTo(8.5f, 0f)
            done.close()
            drawPath(done, scene.solid(if ((end == 180f) == isSouth && !isHard) scene.fill else scene.shade(0.65f)))
        }
        if (isHard) target?.let { course(it.toFloat()) }
        drawCircle(0f, 0f, 6.5f, scene.solid(scene.ground))
        drawCircle(0f, 0f, 3f, scene.solid(scene.ink))
    }

    /** A flag at the edge of the card, and as many dots as courses are left. */
    private fun Canvas.course(at: Float) = withRotation(at) {
        done.rewind()
        done.moveTo(-13f, -DIAL + 27)
        done.lineTo(0f, -DIAL + 3)
        done.lineTo(13f, -DIAL + 27)
        done.close()
        drawPath(done, scene.line(scene.ground, 6f))
        drawPath(done, scene.solid(scene.fill))
        for (left in legs until LEGS) drawCircle(0f, -DIAL + 35 + (left - legs) * 9, 3f, scene.solid(scene.fill))
    }

    private fun Canvas.letter(@StringRes name: Int, at: Float, isWanted: Boolean) = withRotation(at) {
        val size = if (isWanted) 34f else 20f
        drawText(getString(name), 0f, -DIAL + 18 + size * 0.36f, scene.lettering(if (isWanted) scene.fill else scene.shade(0.55f), size))
    }

    /** The mark the letter has to come under, and what shines over it all. */
    private fun Canvas.glass() {
        done.rewind()
        done.moveTo(-10f - 3 * near, -CASE - 3)
        done.lineTo(10f + 3 * near, -CASE - 3)
        done.lineTo(0f, -DIAL + 3 + 2 * near)
        done.close()
        drawPath(done, scene.line(scene.ground, 6f))
        drawPath(done, scene.solid(if (near > 0.5f) scene.fill else scene.ink))
        drawArc(-DIAL + 7, -DIAL + 7, DIAL - 7, DIAL - 7, 196f, 46f, false, scene.line(scene.ink.faded(0.22f), 5f))
        if (near > 0.02f) drawArc(-CASE + 3.5f, -CASE + 3.5f, CASE - 3.5f, CASE - 3.5f, -90 - 180f * held / HELD_LONG_ENOUGH, 360f * min(1f, held / HELD_LONG_ENOUGH.toFloat()), false, scene.line(scene.fill, 7f))
        if (found > 0) drawCircle(0f, 0f, CASE + found * 260, scene.line(scene.fill.faded(1 - found * 2), 6f))
    }

    private companion object {
        const val SMOOTHING = 0.2f
        const val CLOSE_ENOUGH = 12.0
        const val HELD_LONG_ENOUGH = 16
        const val LEGS = 3

        const val CASE = 98f
        const val DIAL = 80f
        const val STEPS = 34
    }
}
