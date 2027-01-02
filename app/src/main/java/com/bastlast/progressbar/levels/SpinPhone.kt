package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Spin the phone on the table, one full turn clockwise. It is a turntable: the bar is the arm that follows the groove,
 * to the heart of the record. A finger may scratch the record, which plays nothing.
 *
 * HARDCORE: one turn that way, then one turn back, for the other side of the record: its arrow says so. Going on the same
 * way makes the needle jump, and is a fall.
 */
class SpinPhone : SensorLevel(Sensor.TYPE_GYROSCOPE) {
    private class Note(var x: Float, var y: Float, val lean: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene25, step = ::step, draw = { paint() }, touch = ::touch) }
    private var turned = 0.0
    private var last = 0L

    /** How fast the phone turns clockwise, in radians per second. */
    private var pace = 0f

    /** How the record is turned and how fast it goes, in radians; the finger that holds it, by its angle. */
    private var angle = 0f
    private var speed = TURN
    private var grip: Float? = null

    /** How far the arm is along its way, from 0 to 1, and how high it jumps. */
    private var way = 0f
    private var bump = 0f
    private val notes = mutableListOf<Note>()
    private var nextNote = 1f
    private var played = 0

    private val middle get() = -scene.reach + 152

    override val fuse = 40

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        // Where the arm ends
        scene.doOnLayout { bar.translationY = PIVOT * scene.unit }
    }

    override fun onResume() {
        super.onResume()
        last = 0
    }

    override fun onSensorChanged(event: SensorEvent) {
        pace = -event.values[2]
        if (last != 0L) {
            // The gyroscope counts anticlockwise, in radians per second
            val moved = -event.values[2] * (event.timestamp - last) / NANOSECONDS
            if (isHard) {
                turnBack(moved)
            } else {
                turned = (turned + moved).coerceAtLeast(0.0)
                filled = (turned * FULL / (2 * PI)).toInt()
            }
        }
        last = event.timestamp
    }

    /** Whether it has made its turn, and has to come back. */
    internal var isComingBack = false
        private set

    private fun turnBack(moved: Double) {
        turned = if (isComingBack) turned - moved else (turned + moved).coerceAtLeast(0.0)
        if (isComingBack && turned < -TOO_FAR) fall()
        filled = ((if (isComingBack) FULL / 2 else 0) + turned.coerceIn(0.0, A_TURN) * FULL / (2 * A_TURN)).toInt()
        if (!isComingBack && turned >= A_TURN) {
            isComingBack = true
            turned = 0.0
            bump = 1f
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        }
    }

    private fun touch(action: Int, finger: PointF) {
        val place = atan2(finger.y - MIDDLE, finger.x - middle)
        when (action) {
            MotionEvent.ACTION_DOWN -> if (hypot(finger.x - middle, finger.y - MIDDLE) < RADIUS + 12) {
                grip = place
                bump = 1f
                play(Sound.PRESS, 0.7f, 0.5f)
                scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            } else if (finger.x > middle && finger.y > 40) {
                bump = 1f
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                val turn = atan2(sin(place - it), cos(place - it))
                angle += turn
                bump = max(bump, min(1f, abs(turn) * 4))
                grip = place
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun step(seconds: Float) {
        val isWon = filled == FULL
        speed = if (grip != null) 0f else speed.towards(TURN + 1.6f * pace + if (isWon) 14f else 0f, 5f, seconds)
        angle += speed * seconds
        way = way.towards(filled / FULL.toFloat(), 12f, seconds)
        bump = bump.towards(0f, 6f, seconds)
        nextNote -= seconds * if (isWon) 6f else max(0f, pace) * 0.9f
        if (nextNote <= 0) {
            nextNote = 1f
            play(Sound.ACCORDION, Scale.higher(TUNE[played++ % TUNE.size]), 0.5f)
            notes += Note(tip().first + 50, tip().second - 40, if (notes.size % 2 == 0) -0.25f else 0.2f)
        }
        notes.removeAll {
            it.age += seconds
            it.y -= 90 * seconds
            it.x += sin(it.age * 5 + it.lean * 9) * 40 * seconds
            it.age > NOTE_SECONDS
        }
    }

    /** Where the arm turns, how long it is, and how it leans: down to the left at first, then up to the label. */
    private val pivot get() = scene.reach - 54
    private val long get() = pivot - middle - 46
    private val lean get() = -9.2f + 11.4f * way - bump * 2 * sin(scene.time * 60)

    private fun tip(): Pair<Float, Float> {
        val lean = lean * PI.toFloat() / 180
        return pivot - long * cos(lean) to PIVOT - long * sin(lean)
    }

    private fun Canvas.paint() {
        withTranslation(middle, MIDDLE) { record() }
        arm()
        notes.forEach { note(it) }
    }

    private fun Canvas.record() {
        drawCircle(0f, 0f, RADIUS + 11, scene.solid(scene.shade(0.3f)))
        withRotation(angle * DEGREES) {
            // Marks around the platter show how it turns
            for (mark in 0 until MARKS) {
                val at = mark * 2 * PI.toFloat() / MARKS
                drawCircle((RADIUS + 5.5f) * cos(at), (RADIUS + 5.5f) * sin(at), 1.9f, scene.solid(scene.ink))
            }
        }
        drawCircle(0f, 0f, RADIUS, scene.solid(if (scene.isInkDark) scene.ink else scene.ground))
        drawCircle(0f, 0f, RADIUS - 2, scene.solid(if (scene.isInkDark) scene.ink else scene.track))
        val groove = if (scene.isInkDark) scene.ground.faded(0.28f) else scene.ink.faded(0.13f)
        for (ring in 0 until 6) drawCircle(0f, 0f, 58f + ring * 13, scene.line(groove, 1.6f))
        // The light does not turn with it
        val shine = scene.solid(if (scene.isInkDark) scene.ground.faded(0.2f) else scene.ink.faded(0.1f))
        for (side in listOf(-62f, 118f)) {
            drawPath(Path().apply {
                arcTo(-RADIUS + 4, -RADIUS + 4, RADIUS - 4, RADIUS - 4, side, 24f, true)
                arcTo(-50f, -50f, 50f, 50f, side + 24, -24f, false)
                close()
            }, shine)
        }
        drawCircle(0f, 0f, 46f, scene.solid(if (scene.isInkDark) scene.ground else scene.fill))
        withRotation(angle * DEGREES) {
            // It tells when to come back
            if (isComingBack) scale(-1f, 1f)
            val arrow = if (scene.isInkDark) scene.ink else scene.onFill
            drawArc(-27f, -27f, 27f, 27f, -60f, 285f, false, scene.line(arrow, 7f))
            // Its head, at the end of the arc
            withRotation(228f) { withTranslation(27f, 0f) { part(scene, through(-12f, -1f, 12f, -1f, 0f, 16f), arrow, 3f, 0f) } }
        }
        drawCircle(0f, 0f, 5f, scene.solid(scene.ground))
    }

    private fun Canvas.arm() {
        drawCircle(pivot, PIVOT, 37f, scene.solid(scene.shade(0.3f)))
        drawCircle(pivot, PIVOT, 29f, scene.solid(scene.ground))
        withTranslation(pivot, PIVOT) {
            withRotation(lean) {
                // Its counterweight, then the bar, and the head with its needle
                drawRoundRect(12f, -6f, 50f, 6f, 5f, 5f, scene.solid(scene.shade(0.6f)))
                drawRoundRect(26f, -19f, 46f, 19f, 6f, 6f, scene.solid(scene.ink))
                val start = -long + 30
                val end = 14f
                val outline = Path().apply { addRoundRect(start, -8f, end, 8f, 8f, 8f, Path.Direction.CW) }
                drawPath(outline, scene.line(scene.ground, 9f))
                drawPath(outline, scene.solid(scene.ground))
                drawPath(outline, scene.solid(scene.track))
                if (filled > 0) withClip(outline) { drawRect(start, -8f, start + (end - start) * filled / FULL, 8f, scene.solid(scene.fill)) }
                withRotation(-24f, start + 4, 0f) {
                    part(scene, through(start + 8, -8f, start - 34, -11f, start - 40, -6f, start - 40, 9f, start - 34, 13f, start + 8, 8f), scene.ink)
                    drawLine(start - 30, 1f, start - 14, 1f, scene.line(scene.ground, 3.4f))
                }
                drawCircle(0f, 0f, 9f, scene.solid(scene.ink))
                drawCircle(0f, 0f, 3.4f, scene.solid(scene.ground))
            }
        }
    }

    private fun Canvas.note(note: Note) = withTranslation(note.x, note.y) {
        val seen = scene.ink.faded(min(1f, note.age * 8) * min(1f, (NOTE_SECONDS - note.age) * 2))
        withRotation(note.lean * DEGREES) {
            withRotation(-20f) { drawOval(-9f, -6.5f, 9f, 6.5f, scene.solid(seen)) }
            drawPath(from(7.5f, -3f) {
                lineTo(7.5f, -36f)
                quadTo(10f, -26f, 19f, -22f)
            }, scene.line(seen, 4f))
        }
    }

    private companion object {
        val TUNE = listOf(0, 4, 7, 4, 9, 7)

        const val NANOSECONDS = 1e9

        /** What is enough of a turn in the HARDCORE mode, and how much further it may go: a hand does not stop at once. */
        const val A_TURN = PI * 1.75
        const val TOO_FAR = PI * 0.75
        const val DEGREES = 180 / PI.toFloat()

        /** The record turns as its arrow did: once in four seconds. */
        const val TURN = PI.toFloat() / 2
        const val RADIUS = 134f
        const val MIDDLE = 68f
        const val PIVOT = 104f
        const val MARKS = 36
        const val NOTE_SECONDS = 1.3f
    }
}
