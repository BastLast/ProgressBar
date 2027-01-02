package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.KeyEvent
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

/**
 * Turn the volume up, with the buttons on the side of the phone. The bar is the dial of an old radio, whose knob turns
 * by itself but not under the finger; a note would like to get out of it.
 *
 * In the hard version an arrow comes up where the cassette is: up or down, and not in a while.
 */
class VolumeUp : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene17, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** From 0 to 1, how loud it plays; and where the music is, in beats. */
    private var loud = 0f
    private var beat = 0f
    private var rings = 0f
    private var reels = 0f

    /** How much the finger has just pushed each loudspeaker, and the knob. */
    private val pushed = FloatArray(2)
    private var forced = 0f

    override val fuse = 30

    /** In the hard version: whether the arrow goes up, how many were followed, and for how long this one has waited. */
    @VisibleForTesting
    internal var isUp = Random.nextBoolean()
        private set
    private var followed = 0
    private var waited = 0f

    private val low get() = scene.edges.bottom - 14
    private val middle get() = (low + 18) / 2
    private val apart get() = scene.reach * 0.62f

    private val note = Path().apply {
        addOval(-8f, -5.5f, 7f, 5.5f, Path.Direction.CW)
        addRect(3.5f, -34f, 7f, 0f, Path.Direction.CW)
        moveTo(3.5f, -34f)
        cubicTo(8f, -24f, 20f, -22f, 15f, -9f)
        cubicTo(14f, -17f, 8f, -19f, 3.5f, -21f)
        close()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean = when (keyCode) {
        KeyEvent.KEYCODE_VOLUME_UP -> true.also { if (isHard) follow(true, event) else filled += 15 }
        KeyEvent.KEYCODE_VOLUME_DOWN -> true.also { if (isHard) follow(false, event) else filled -= 15 }
        else -> super.onKeyDown(keyCode, event)
    }

    /** A button held down only counts once. */
    private fun follow(up: Boolean, event: KeyEvent?) {
        if ((event?.repeatCount ?: 0) > 0) return
        if (up != isUp) return fall()
        followed++
        waited = 0f
        isUp = Random.nextBoolean()
        filled = followed * FULL / MOVES
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        for (side in 0..1) if (hypot(finger.x - (side * 2 - 1) * apart, finger.y - middle) < CONE + 20) pushed[side] = 1f
        if (hypot(finger.x, finger.y - low + KNOB_UP) < 44) forced = 1f
    }

    private fun step(seconds: Float) {
        // The first one has all its time
        if (isHard && followed in 1 until MOVES) {
            waited += seconds
            if (waited > PATIENCE) fall()
        }
        loud = loud.towards(filled / FULL.toFloat(), 9f, seconds)
        // Hardly heard, as on iPhone
        if ((beat + seconds * 2).toInt() != beat.toInt()) play(Sound.DRUM, Scale.higher(if (beat.toInt() % 4 == 3) 7 else 0), 0.12f + 0.2f * loud)
        beat += seconds * 2
        rings += seconds * (0.35f + 0.35f * loud)
        reels += seconds * (50 + 130 * loud)
        for (side in 0..1) pushed[side] *= exp(-5 * seconds)
        forced *= exp(-5 * seconds)
    }

    private fun Canvas.paint() {
        waves()
        notes()
        // The handle, around the number
        val body = scene.shade(0.2f)
        drawRoundRect(-HANDLE, scene.edges.top + 14, HANDLE, 40f, 26f, 26f, scene.line(body, 13f))
        drawLine(scene.reach * 0.7f, -TOP, scene.reach * 0.8f, -TOP - 38, scene.line(scene.shade(0.4f), 4f))
        drawCircle(scene.reach * 0.8f, -TOP - 38, 5f, scene.solid(scene.fill))
        drawRoundRect(-scene.reach - 24, -TOP, scene.reach + 24, low, 26f, 26f, scene.solid(body))
        // The glass of the dial
        val half = scene.dp(8)
        drawRoundRect(-scene.reach - 8, -half - 7, scene.reach + 8, half + 7, half + 7, half + 7, scene.solid(scene.ground))
        for (side in 0..1) speaker(side)
        cassette()
        if (isHard && filled < FULL) arrow()
        knob()
    }

    /** Behind the radio, farther and farther as it is turned up. */
    private fun Canvas.waves() {
        for (side in SIDES) {
            for (ring in 0 until RINGS) {
                val gone = (rings + ring / RINGS.toFloat()) % 1
                val seen = sin(gone * PI.toFloat()) * (0.1f + 0.5f * loud)
                drawCircle(side * apart, middle, CONE + 24 + gone * (70 + 190 * loud), scene.line(scene.ink.faded(seen), 3f + 2 * loud))
            }
        }
    }

    /** At first a single one, that falls back in. */
    private fun Canvas.notes() {
        for (index in 0 until NOTES) {
            val seen = (loud * (NOTES + 1) - index + 1).coerceIn(0f, 1f)
            if (seen == 0f) continue
            val life = (scene.time * 0.42f + index / NOTES.toFloat()) % 1
            val side = if (index % 2 == 0) -1 else 1
            val hop = -sin(life * PI.toFloat()) * 46
            val away = -life * 120
            val up = hop + (away - hop) * loud
            withTranslation(side * apart + sin(life * 5 + index) * 14 + sin(index * 2.4f) * 30, -TOP + 14 + up) {
                rotate(sin(life * 6 + index) * 14)
                scale(1.15f, 1.15f)
                drawPath(note, scene.solid(scene.fill.faded(seen * (1 - loud * life))))
            }
        }
    }

    private fun Canvas.speaker(side: Int) = withTranslation((side * 2 - 1) * apart, middle) {
        val kick = exp(-4.5f * (beat % 1)) * (0.02f + 0.13f * loud)
        val dent = sin(pushed[side] * 14) * pushed[side] * 0.12f
        drawCircle(0f, 0f, CONE + 15, scene.solid(scene.shade(0.38f)))
        drawCircle(0f, 0f, CONE + 9, scene.solid(scene.ground))
        for (screw in 0 until 4) {
            val turn = PI.toFloat() * (screw / 2f + 0.25f)
            drawCircle((CONE + 24) * cos(turn), (CONE + 24) * sin(turn), 3.5f, scene.solid(scene.ground))
        }
        scale(1 + kick - dent, 1 + kick - dent)
        drawCircle(0f, 0f, CONE, scene.solid(scene.fill))
        drawCircle(0f, 0f, CONE * 0.72f, scene.line(scene.onFill.faded(0.3f), 3f))
        scale(1 + kick, 1 + kick)
        drawCircle(0f, 0f, CONE * 0.36f, scene.solid(scene.onFill))
        drawArc(-CONE * 0.24f, -CONE * 0.24f, CONE * 0.24f, CONE * 0.24f, 190f, 70f, false, scene.line(scene.fill, 3f))
    }

    private fun Canvas.cassette() = withTranslation(0f, 64f) {
        drawRoundRect(-86f, -34f, 86f, 34f, 10f, 10f, scene.solid(scene.ground))
        drawRoundRect(-68f, -24f, 68f, 24f, 6f, 6f, scene.solid(scene.shade(0.38f)))
        drawRoundRect(-50f, -13f, 50f, 13f, 13f, 13f, scene.solid(scene.ground))
        for (side in SIDES) withRotation(reels, side * 34, 0f) {
            drawCircle(side * 34, 0f, 9f, scene.solid(scene.ink))
            for (tooth in 0 until 3) withRotation(tooth * 120f, side * 34, 0f) { drawLine(side * 34, -9f, side * 34, -5f, scene.line(scene.ground, 3f)) }
        }
        drawLine(-16f, 7f, 16f, 7f, scene.line(scene.shade(0.38f), 3f))
    }

    private fun Canvas.arrow() = withTranslation(0f, 64f) {
        drawRoundRect(-86f, -34f, 86f, 34f, 10f, 10f, scene.solid(scene.ground))
        scale(1f, if (isUp) 1f else -1f)
        val hop = exp(-6 * waited) * 6
        val paint = scene.line(scene.fill.faded(1 - 0.75f * waited / PATIENCE), 8f)
        drawLine(0f, 20f - hop, 0f, -18f - hop, paint)
        drawLine(0f, -18f - hop, -16f, -3f - hop, paint)
        drawLine(0f, -18f - hop, 16f, -3f - hop, paint)
    }

    /** Turned by the volume alone: forced, it only trembles. */
    private fun Canvas.knob() = withTranslation(0f, low - KNOB_UP) {
        for (mark in 0..MARKS) {
            val turn = (135 + 270f * mark / MARKS) * PI.toFloat() / 180
            val isLit = mark <= loud * MARKS + 0.05f
            drawCircle(36 * cos(turn), 36 * sin(turn), 3f, scene.solid(if (isLit) scene.fill else scene.shade(0.45f)))
        }
        withRotation(-135 + 270 * loud + sin(forced * 20) * forced * 16) {
            drawCircle(0f, 0f, 26f, scene.solid(scene.shade(0.8f)))
            drawLine(0f, -20f, 0f, -9f, scene.line(scene.ground, 5f))
        }
    }

    private companion object {
        val SIDES = floatArrayOf(-1f, 1f)
        const val MOVES = 7
        const val PATIENCE = 2.5f
        const val TOP = 30f
        const val CONE = 62f
        const val HANDLE = 132f
        const val KNOB_UP = 54f
        const val MARKS = 10
        const val NOTES = 6
        const val RINGS = 4
    }
}
