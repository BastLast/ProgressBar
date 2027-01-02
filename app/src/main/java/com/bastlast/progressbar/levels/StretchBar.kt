package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.graphics.Path
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar is the bellows of an accordion, closed: two fingers that move apart open it from one end of its rail to
 * the other. Left alone it breathes a little, and a note comes out.
 *
 * HARDCORE: it is to be played: open, shut, open, shut, open, without lifting a finger.
 */
class StretchBar : Level() {
    private class Note(val x: Float, val isHigh: Boolean, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene22, step = ::step, draw = { paint() }) }
    private var stretch = 1f
    private lateinit var detector: ScaleGestureDetector

    /** How many of the moves of the tune are done, in the hard version. */
    private var played = 0

    override val fuse = 25

    /** How far it is open, from 0 to 1, and how fast that changes. */
    private var open = 0f
    private var speed = 0f

    /** How far a single finger drags all of it, and where that finger landed. */
    private var dragged = 0f
    private var from: Float? = null
    private val notes = mutableListOf<Note>()
    private var nextNote = 1f
    private var sung = 0
    private val path = Path()

    /** From its middle to where the bellows end. */
    private val half get() = CLOSED + open * (scene.reach - CASE - CLOSED)

    /** The ends turn as it opens, and are upright again once it is as long as its rail. */
    private val lean get() = 0.3f * (open * (1 - open)).coerceAtLeast(0f)

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        detector = ScaleGestureDetector(this, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
            override fun onScale(gesture: ScaleGestureDetector): Boolean {
                stretch *= gesture.scaleFactor
                stretched((stretch - 1) * FULL / NEEDED)
                return true
            }
        })
        bar.isInvisible = true
        scene.doOnLayout { bar.translationY = MIDDLE * scene.unit }
        scene.setOnTouchListener { _, event -> touch(event) }
    }

    private fun touch(event: MotionEvent): Boolean {
        detector.onTouchEvent(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> from = event.x
            MotionEvent.ACTION_MOVE -> from?.let { dragged = ((event.x - it) / scene.unit * GIVING).coerceIn(-60f, 60f) }
            MotionEvent.ACTION_POINTER_DOWN, MotionEvent.ACTION_CANCEL -> from = null
            MotionEvent.ACTION_UP -> {
                from = null
                stretch = 1f
                wanted = 0f
                if (isHard && played > 0) fall() else filled = 0
            }
        }
        return true
    }

    /** How far the fingers want it open, in hundredths. */
    private var wanted = 0f

    private fun stretched(far: Float) {
        wanted = far.coerceIn(0f, FULL.toFloat())
        if (!isHard) {
            filled = far.toInt()
            return
        }
        if (played < TUNE && if (played % 2 == 0) wanted >= FULL - 5 else wanted <= SHUT) {
            played++
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            filled = played * FULL / TUNE
        }
    }

    private fun step(seconds: Float) {
        val breath = if (wanted == 0f) BREATH * (1 - cos(scene.time * 2 * PI.toFloat() / BREATH_SECONDS)) / 2 else 0f
        val goal = max(wanted / FULL, breath)
        speed += ((goal - open) * 260 - speed * 22) * seconds
        open += speed * seconds
        if (from == null) dragged = dragged.towards(0f, 9f, seconds)
        nextNote -= seconds
        if (nextNote < 0 && speed > 0.03f) {
            nextNote = if (wanted == 0f) BREATH_SECONDS * 0.7f else 0.09f
            // Opened, it climbs; left alone, it only sighs
            sung++
            if (wanted == 0f) play(Sound.ACCORDION, Scale.higher(sung % 2 * 4), 0.45f) else play(Sound.ACCORDION, Scale.speed((open * 100).toInt()))
            val side = if (notes.size % 2 == 0) 1 else -1
            notes += Note(side * (half * (0.35f + 0.6f * abs(sin(scene.time * 37)))).coerceAtLeast(84f), notes.size % 3 != 1)
        }
        notes.forEach { it.age += seconds }
        notes.removeAll { it.age > NOTE_SECONDS }
    }

    private fun Canvas.paint() = withTranslation(0f, MIDDLE) {
        val reach = scene.reach
        drawRoundRect(-reach, -8f, reach, 8f, 8f, 8f, scene.solid(scene.track))
        notes.forEach { note(it) }
        if (isHard) tune()
        withTranslation(dragged, 0f) {
            bellows()
            for (side in listOf(-1f, 1f)) {
                withTranslation(side * half, 0f) {
                    withRotation(side * lean * 180 / PI.toFloat()) { if (side < 0) basses() else keyboard() }
                }
            }
        }
    }

    /** What is to be played, over the bellows: out, in, and so on, each lit once it is done. */
    private fun Canvas.tune() {
        for (move in 0 until TUNE) {
            val x = (move - (TUNE - 1) / 2f) * 62
            val colour = if (move < played) scene.fill else if (move == played) scene.ink else scene.shade(0.35f)
            val beat = if (move == played) abs(sin(scene.time * 4)) * 4 else 0f
            for (side in listOf(-1, 1)) {
                val near = if (move % 2 == 0) 6f + beat else 20f - beat
                val tip = if (move % 2 == 0) 20f + beat else 6f - beat
                drawPath(through(x + side * near, -TUNE_Y - 8, x + side * tip, -TUNE_Y, x + side * near, -TUNE_Y + 8, isClosed = false), scene.line(colour, 5f))
            }
        }
    }

    /** The edge [fold] of the bellows, on its upper side or its lower one. */
    private fun edge(fold: Int, side: Int, then: (Float, Float) -> Unit) {
        val along = fold / FOLDS.toFloat() - 1
        val angle = along * lean
        val high = if (fold % 2 == 0) VALLEY else RIDGE
        then(along * half + side * sin(angle) * high, -side * cos(angle) * high)
    }

    private fun Canvas.bellows() {
        val inside = scene.fill.over(scene.ground, 0.62f)
        // One side of each pleat is in the light, the other is not
        for (lit in 0..1) {
            path.rewind()
            for (fold in lit until 2 * FOLDS step 2) {
                edge(fold, 1, path::moveTo)
                edge(fold + 1, 1, path::lineTo)
                edge(fold + 1, -1, path::lineTo)
                edge(fold, -1, path::lineTo)
                path.close()
            }
            drawPath(path, scene.solid(if (lit == 0) inside else scene.fill))
        }
        for (side in listOf(1, -1)) {
            path.rewind()
            for (fold in 0..2 * FOLDS) edge(fold, side, if (fold == 0) path::moveTo else path::lineTo)
            drawPath(path, scene.line(scene.shade(0.75f), 4f))
        }
    }

    private fun Int.over(below: Int, share: Float) = androidx.core.graphics.ColorUtils.blendARGB(below, this, share)

    private fun Canvas.case(left: Float, right: Float) {
        drawRoundRect(left - 3, -HIGH - 3, right + 3, HIGH + 3, 17f, 17f, scene.solid(scene.ground))
        drawRoundRect(left, -HIGH, right, HIGH, 14f, 14f, scene.solid(scene.ink))
    }

    private fun Canvas.basses() {
        case(-CASE, 0f)
        for (row in 0 until 6) for (column in 0 until 3) {
            drawCircle(-52f + column * 17 + row % 2 * 3, -52.5f + row * 21, 5f, scene.solid(scene.ground))
        }
    }

    private fun Canvas.keyboard() {
        case(0f, CASE)
        for (slot in 0 until 5) drawLine(12f, -44f + slot * 22, 24f, -44f + slot * 22, scene.line(scene.ground, 5f))
        // Seven white keys and the black ones between them
        drawLine(36f, -HIGH + 1, 36f, HIGH - 1, scene.line(scene.ground, 3f))
        for (key in 1..6) {
            val y = -HIGH + key * HIGH * 2 / 7
            drawLine(36f, y, CASE, y, scene.line(scene.ground, 2.5f))
            if (key != 3) drawRect(36f, y - 5.5f, 57f, y + 5.5f, scene.solid(scene.ground))
        }
    }

    private fun Canvas.note(note: Note) {
        val gone = note.age / NOTE_SECONDS
        val colour = scene.fill.faded(1.6f * (1 - gone))
        withTranslation(note.x + dragged + sin(note.age * 4) * 7, -84 - gone * 74) {
            scale(0.7f + gone * 0.5f, 0.7f + gone * 0.5f)
            withRotation(-20f) { drawOval(-8f, -6f, 8f, 6f, scene.solid(colour)) }
            drawLine(6f, -2f, 6f, -32f, scene.line(colour, 3.5f))
            if (note.isHigh) drawLine(6f, -32f, 17f, -22f, scene.line(colour, 5f))
        }
    }

    private companion object {
        /** How much further apart the fingers end up: from a thumb's width to most of the screen. */
        const val NEEDED = 1.5f
        const val GIVING = 0.16f

        /** Five moves, and how little open it has to be to be shut, in hundredths. */
        const val TUNE = 5
        const val SHUT = 35
        const val TUNE_Y = 120f

        /** How low the accordion is, half the length of its closed bellows, and how long and high its ends are. */
        const val MIDDLE = 116f
        const val CLOSED = 44f
        const val CASE = 78f
        const val HIGH = 74f
        const val FOLDS = 9
        const val RIDGE = 68f
        const val VALLEY = 57f

        const val BREATH = 0.07f
        const val BREATH_SECONDS = 2.6f
        const val NOTE_SECONDS = 1.5f
    }
}
