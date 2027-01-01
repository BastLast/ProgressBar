package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withClip
import androidx.core.graphics.withMatrix
import androidx.core.graphics.withRotation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The phone is a die: hold each of its six faces upwards for a moment. A small phone with pips turns as the real
 * one does; beside it the same die is unfolded, and the face looking up fills there.
 */
class SixFaces : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    override val isStepFelt = false

    private class Vector(val x: Float, val y: Float, val z: Float) {
        operator fun times(size: Float) = Vector(x * size, y * size, z * size)
        operator fun plus(other: Vector) = Vector(x + other.x, y + other.y, z + other.z)
        operator fun unaryMinus() = this * -1f
        fun dot(other: Vector) = x * other.x + y * other.y + z * other.z
        fun cross(other: Vector) = Vector(y * other.z - z * other.y, z * other.x - x * other.z, x * other.y - y * other.x)
        val length get() = sqrt(dot(this))
        fun unit() = this * (1 / length.coerceAtLeast(0.001f))
    }

    /** One face: where it looks when the screen is in front of the eyes, its own two sides, and its place unfolded. */
    private class Face(val pips: Int, val out: Vector, val right: Vector, val down: Vector, val column: Int, val row: Int) {
        var held = 0f
        var isDone = false

        /** 1 when it has just been won, or touched, back to 0. */
        var pop = 0f
        var spin = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene66, step = ::step, draw = { paint() }, touch = ::touch) }
    private val faces = listOf(
        Face(1, FRONT, RIGHT, -TOP, 1, 1), Face(6, -FRONT, -RIGHT, -TOP, 3, 1),
        Face(2, TOP, RIGHT, FRONT, 1, 0), Face(5, -TOP, RIGHT, -FRONT, 1, 2),
        Face(3, RIGHT, -FRONT, -TOP, 2, 1), Face(4, -RIGHT, FRONT, -TOP, 0, 1)
    )

    /** What the phone feels, smoothed, and where the sky is, seen from it. */
    private var weight = FRONT
    private var sky = FRONT
    private var isStill = false
    private var up: Face? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y) = event.onScreen(this)
        val felt = Vector(x, y, event.values[2])
        isStill = abs(felt.length - GRAVITY) < SHAKEN
        weight = weight * SMOOTHING + felt * (1 - SMOOTHING)
        // Turned right over, it goes through nothing: the last way is kept meanwhile
        if (weight.length > 1) sky = weight.unit()
    }

    /** The unfolded faces are only a picture: touched, they turn where they are, as a die does. */
    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN) {
            faces.firstOrNull { cell(it).contains(finger.x, finger.y) }?.spin = 1f
        }
    }

    private fun step(seconds: Float) {
        val facing = faces.firstOrNull { isStill && it.out.dot(sky) > UPWARDS }
        if (facing != up) {
            up = facing
            if (facing != null && !facing.isDone) scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        for (face in faces) {
            face.pop = (face.pop - seconds * 2.5f).coerceAtLeast(0f)
            face.spin = (face.spin - seconds * 2.5f).coerceAtLeast(0f)
            if (face.isDone) continue
            face.held = if (face == facing) face.held + seconds / HOLD_SECONDS else (face.held - seconds * 3).coerceAtLeast(0f)
            if (face.held >= 1) {
                face.isDone = true
                face.pop = 1f
                scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                filled = faces.count { it.isDone } * FULL / faces.size
            }
        }
    }

    private fun Canvas.paint() {
        phone()
        faces.filter { it != up }.forEach { unfolded(it) }
        up?.let { unfolded(it) }
    }

    private fun cell(face: Face): RectF {
        val left = NET_X + (face.column - 2) * CELL
        val top = MIDDLE + (face.row - 1.5f) * CELL
        return RectF(left + 2, top + 2, left + CELL - 2, top + CELL - 2)
    }

    private fun Canvas.unfolded(face: Face) {
        val box = cell(face)
        val swell = 1 + sin(face.pop * PI.toFloat()) * 0.22f
        withRotation(90 * face.spin * face.spin, box.centerX(), box.centerY()) {
            scale(swell, swell, box.centerX(), box.centerY())
            drawRoundRect(box, 9f, 9f, scene.solid(if (face.isDone) scene.fill else scene.track))
            pips(face, box, if (face.isDone) scene.onFill else scene.ink)
            if (!face.isDone && face.held > 0) {
                // It fills like a glass, and its pips change under the surface
                withClip(box.left, box.bottom - box.height() * face.held, box.right, box.bottom) {
                    drawRoundRect(box, 9f, 9f, scene.solid(scene.fill))
                    pips(face, box, scene.onFill)
                }
            }
            if (face == up) {
                box.inset(-4f, -4f)
                drawRoundRect(box, 12f, 12f, scene.line(scene.ground, 8f))
                drawRoundRect(box, 12f, 12f, scene.line(scene.ink.faded(0.75f + 0.25f * sin(scene.time * 7)), 4f))
            }
        }
    }

    private fun Canvas.pips(face: Face, box: RectF, colour: Int) {
        for ((x, y) in PIPS[face.pips - 1]) {
            drawCircle(box.centerX() + x * box.width() * 0.27f, box.centerY() + y * box.height() * 0.27f, 4.2f, scene.solid(colour))
        }
    }

    /**
     * The phone as a die, lying as the real one does and seen from a little above. The way it is turned around
     * is unknown, so that one of its corners always points to the eye: three faces are seen at any time.
     */
    private fun Canvas.phone() {
        val near = (CORNER + sky * -CORNER.dot(sky)).unit()
        val side = sky.cross(near)
        fun flat(point: Vector) = PointF(DIE_X + point.dot(side), MIDDLE - point.dot(sky) * COS + point.dot(near) * SIN)
        // Those already won are drawn first: the outline of the others stays whole
        for (face in faces.sortedByDescending { it.isDone }) {
            if (face.out.dot(sky) * SIN + face.out.dot(near) * COS <= 0.01f) continue
            val middle = face.out * half(face.out)
            val right = face.right * half(face.right)
            val down = face.down * half(face.down)
            val corners = listOf(-right + -down, right + -down, right + down, -right + down).map { flat(middle + it) }
            val shape = Path().apply {
                corners.forEachIndexed { index, corner -> if (index == 0) moveTo(corner.x, corner.y) else lineTo(corner.x, corner.y) }
                close()
            }
            val lit = 0.72f + 0.28f * face.out.dot(sky).coerceIn(0f, 1f)
            val won = ColorUtils.blendARGB(scene.ground, scene.fill, lit)
            drawPath(shape, scene.solid(if (face.isDone) won else ColorUtils.blendARGB(scene.ground, scene.fill, 0.12f + face.held.coerceAtMost(1f) * 0.5f)))
            drawPath(shape, if (face.isDone) scene.line(scene.ground, 4f) else scene.line(scene.ink, 4f))
            onto(corners, right.length, down.length) { painted(face, right.length, down.length) }
        }
    }

    /** Draws flat on a face seen askew. */
    private fun Canvas.onto(corners: List<PointF>, wide: Float, high: Float, draw: Canvas.() -> Unit) {
        val askew = Matrix().apply {
            setPolyToPoly(floatArrayOf(-wide, -high, wide, -high, -wide, high), 0, listOf(corners[0], corners[1], corners[3]).flatMap { listOf(it.x, it.y) }.toFloatArray(), 0, 3)
        }
        withMatrix(askew) { draw() }
    }

    private fun Canvas.painted(face: Face, wide: Float, high: Float) {
        val colour = if (face.isDone) scene.onFill else scene.ink
        if (face.out === FRONT) {
            drawRoundRect(-wide + 8, -high + 6, wide - 8, high - 6, 5f, 5f, scene.line(colour.faded(0.6f), 2f))
        }
        for ((x, y) in PIPS[face.pips - 1]) {
            drawCircle(x * minOf(wide * 0.5f, 26f), y * high * 0.56f, 5.4f, scene.solid(colour))
        }
    }

    /** From the middle of the phone to its face on this side. */
    private fun half(way: Vector) = abs(way.x) * 70 + abs(way.y) * 41 + abs(way.z) * 24

    private companion object {
        val RIGHT = Vector(1f, 0f, 0f)
        val TOP = Vector(0f, 1f, 0f)
        val FRONT = Vector(0f, 0f, 1f)

        /** The corner turned towards the eye: far from every way between two faces. */
        val CORNER = Vector(0.5f, -0.62f, 0.6f)

        /** Seen from 32 degrees above. */
        const val COS = 0.848f
        const val SIN = 0.53f

        const val GRAVITY = 9.81f
        const val SHAKEN = 2.5f
        const val SMOOTHING = 0.8f

        /** The cosine of 25 degrees. */
        const val UPWARDS = 0.906f
        const val HOLD_SECONDS = 0.5f

        const val MIDDLE = 106f
        const val DIE_X = -128f
        const val NET_X = 104f
        const val CELL = 48f

        val PIPS = listOf(
            listOf(0 to 0),
            listOf(-1 to -1, 1 to 1),
            listOf(-1 to -1, 0 to 0, 1 to 1),
            listOf(-1 to -1, 1 to -1, -1 to 1, 1 to 1),
            listOf(-1 to -1, 1 to -1, 0 to 0, -1 to 1, 1 to 1),
            listOf(-1 to -1, 0 to -1, 1 to -1, -1 to 1, 0 to 1, 1 to 1)
        )
    }
}
