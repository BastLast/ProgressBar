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
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withClip
import androidx.core.graphics.withMatrix
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The phone is a die: hold each of its six faces upwards for a moment. A small phone with pips turns as the real
 * one does, and an acrobat runs to stay on top of it; the bar is its six faces, and the one looking up fills there.
 *
 * HARDCORE: one face at a time, the one that jumps in the bar. Held on another, the acrobat falls; but for the two that
 * let it be read, the screen and the top.
 */
class SixFaces : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    override val isStepFelt = false

    internal class Vector(val x: Float, val y: Float, val z: Float) {
        operator fun times(size: Float) = Vector(x * size, y * size, z * size)
        operator fun plus(other: Vector) = Vector(x + other.x, y + other.y, z + other.z)
        operator fun unaryMinus() = this * -1f
        fun dot(other: Vector) = x * other.x + y * other.y + z * other.z
        fun cross(other: Vector) = Vector(y * other.z - z * other.y, z * other.x - x * other.z, x * other.y - y * other.x)
        val length get() = sqrt(dot(this))
        fun unit() = this * (1 / length.coerceAtLeast(0.001f))
    }

    /** One face: where it looks when the screen is in front of the eyes, its own two sides, and its place unfolded. */
    private class Face(val pips: Int, val out: Vector, val right: Vector, val down: Vector) {
        var held = 0f
        var isDone = false

        /** 1 when it has just been won, or touched, back to 0. */
        var pop = 0f
        var spin = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene66, step = ::step, draw = { paint() }, touch = ::touch) }
    private val faces = listOf(
        Face(1, FRONT, RIGHT, -TOP), Face(6, -FRONT, -RIGHT, -TOP),
        Face(2, TOP, RIGHT, FRONT), Face(5, -TOP, RIGHT, -FRONT),
        Face(3, RIGHT, -FRONT, -TOP), Face(4, -RIGHT, FRONT, -TOP)
    )

    /** What the phone feels, smoothed, and where the sky is, seen from it. */
    private var weight = FRONT
    private var sky = FRONT
    private var isStill = false

    /** How fast the acrobat has to run, from 0 to 1, how far they ran, and how glad they are of a face won. */
    private var rush = 0f
    private var ran = 0f
    private var joy = 0f
    private var skyBefore = FRONT

    /** Seconds since all of them are won. */
    private var whole = 0f

    /** In the hard version: the faces still to come, in their order; how long a wrong one was held; the one it lay on when asked. */
    private val order by lazy { faces.shuffled().toMutableList() }
    private var wrong = 0f
    private var excused: Face? = null
    private var isMoved = false

    /** As if nobody had held the phone yet: that of the tests stands on a side by itself. */
    @VisibleForTesting
    internal fun forget() {
        excused = null
        isMoved = false
    }

    /** Where the sky has to be, seen from the phone, along the axes of the screen. */
    @VisibleForTesting
    internal val asked get() = order.firstOrNull()?.out
    override val fuse = 60
    private var up: Face? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        scene.doOnLayout {
            bar.translationY = FLOOR * scene.unit
            // Out of the way of whoever stands so high
            number.translationX = -0.6f * scene.reach * scene.unit
        }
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
            faces.firstOrNull { tile(it).contains(finger.x, finger.y) }?.spin = 1f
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
            if (face.isDone || isHard && face !== order.first()) continue
            face.held = if (face == facing) face.held + seconds / HOLD_SECONDS else (face.held - seconds * 3).coerceAtLeast(0f)
            if (face.held >= 1) {
                face.isDone = true
                face.pop = 1f
                scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                joy = 1f
                if (isHard) {
                    order.removeAt(0)
                    excused = face
                }
                if (faces.all { it.isDone }) {
                    // And a somersault to finish with
                    whole = 0.001f
                    isSettled = true
                    filled = 95
                    break
                }
                filled = faces.count { it.isDone } * FULL / faces.size
            }
        }
        if (isHard && whole == 0f) mind(facing, seconds)
        if (whole > 0) whole += seconds
        if (whole > SOMERSAULT_SECONDS) filled = FULL
        balance(seconds)
    }

    /** On a face that nobody asked for, they lose their balance before they fall. */
    private fun mind(facing: Face?, seconds: Float) {
        // As it was held before anything was asked, it is no mistake
        if (!isMoved && facing != null) {
            excused = excused ?: facing
            isMoved = facing != excused
        }
        if (facing != excused && facing != null) excused = null
        val isReadable = facing?.out === FRONT || facing?.out === TOP
        wrong = if (facing != null && facing !== order.first() && facing !== excused && !isReadable && !facing.isDone) wrong + seconds else 0f
        if (wrong > WRONG_SECONDS) fall()
    }

    /** They run as fast as the die turns. */
    private fun balance(seconds: Float) {
        val turned = acos(sky.dot(skyBefore).coerceIn(-1f, 1f))
        skyBefore = sky
        rush = rush.towards((turned / seconds.coerceAtLeast(0.001f) / 1.6f).coerceIn(0f, 1f), 7f, seconds)
        ran += (4 + 15 * rush) * seconds * if (rush > 0.06f) 1 else 0
        joy = (joy - seconds * if (whole > 0) 0f else 1.1f).coerceAtLeast(0f)
    }

    /** How high above its middle the die is, standing as it does. */
    private val tall get() = (abs(sky.x) * 77 + abs(sky.y) * 45 + abs(sky.z) * 26) * COS

    /** The lowest of its corners is on the bar. */
    private fun middle(near: Vector): Float {
        var low = 0f
        for (x in listOf(-77f, 77f)) for (y in listOf(-45f, 45f)) for (z in listOf(-26f, 26f)) Vector(x, y, z).let { low = max(low, it.dot(near) * SIN - it.dot(sky) * COS) }
        return FLOOR - TILE / 2 - 3 - low
    }

    private fun Canvas.paint() {
        ring(scene)
        phone()
        faces.forEach { tile(it, it == up) }
        val near = (CORNER + sky * -CORNER.dot(sky)).unit()
        withTranslation(0f, middle(near) - tall - 2) { acrobat(scene, ran, rush, joy, (wrong / WRONG_SECONDS).coerceAtMost(1f), whole > 0) }
    }

    /** A sixth of the bar. */
    private fun tile(face: Face): RectF {
        val wide = scene.reach / 3
        val left = -scene.reach + (face.pips - 1) * wide
        return RectF(left + 3, FLOOR - TILE / 2, left + wide - 3, FLOOR + TILE / 2)
    }

    private fun Canvas.tile(face: Face, isUp: Boolean) {
        val box = tile(face)
        val isAsked = isHard && filled < FULL && face === order.firstOrNull()
        val hop = sin(face.pop * PI.toFloat()) * 9 + sin(face.spin * PI.toFloat()) * 7 + if (isAsked) abs(sin(scene.time * 4.5f)) * 7 else 0f
        withTranslation(0f, -hop) {
            drawRoundRect(box, 9f, 9f, scene.line(scene.ground, 7f))
            drawRoundRect(box, 9f, 9f, scene.solid(scene.ground))
            drawRoundRect(box, 9f, 9f, scene.solid(if (face.isDone) scene.fill else scene.track))
            pips(face, box, if (face.isDone) scene.onFill else scene.ink)
            if (!face.isDone && face.held > 0) {
                // It fills like a glass, and its pips change under the surface
                withClip(box.left, box.bottom - box.height() * face.held, box.right, box.bottom) {
                    drawRoundRect(box, 9f, 9f, scene.solid(scene.fill))
                    pips(face, box, scene.onFill)
                }
            }
            if (isUp || isAsked) {
                box.inset(-1f, -1f)
                drawRoundRect(box, 10f, 10f, scene.line(if (isAsked) scene.fill else scene.ink.faded(0.75f + 0.25f * sin(scene.time * 7)), 3.5f))
            }
        }
    }

    private fun Canvas.pips(face: Face, box: RectF, colour: Int) {
        for ((x, y) in PIPS[face.pips - 1]) {
            drawCircle(box.centerX() + x * 13, box.centerY() + y * 11, 3.9f, scene.solid(colour))
        }
    }

    /**
     * The phone as a die, lying as the real one does and seen from a little above. The way it is turned around
     * is unknown, so that one of its corners always points to the eye: three faces are seen at any time.
     */
    private fun Canvas.phone() {
        val near = (CORNER + sky * -CORNER.dot(sky)).unit()
        val side = sky.cross(near)
        val middle = middle(near)
        fun flat(point: Vector) = PointF(point.dot(side), middle - point.dot(sky) * COS + point.dot(near) * SIN)
        // Those already won are drawn first: the outline of the others stays whole
        for (face in faces.sortedByDescending { it.isDone }) {
            if (face.out.dot(sky) * SIN + face.out.dot(near) * COS <= 0.01f) continue
            val away = face.out * half(face.out)
            val right = face.right * half(face.right)
            val down = face.down * half(face.down)
            val corners = listOf(-right + -down, right + -down, right + down, -right + down).map { flat(away + it) }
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
    private fun half(way: Vector) = abs(way.x) * 77 + abs(way.y) * 45 + abs(way.z) * 26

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

        /** The cosine of 30 degrees. */
        const val UPWARDS = 0.866f
        const val HOLD_SECONDS = 0.4f

        /** From the place of a bar, down to the one they all stand on, and how thick it is. */
        const val FLOOR = 188f
        const val TILE = 40f

        /** How long a wrong face may be held, in the hard version. */
        const val WRONG_SECONDS = 1.1f
        const val SOMERSAULT_SECONDS = 0.85f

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
