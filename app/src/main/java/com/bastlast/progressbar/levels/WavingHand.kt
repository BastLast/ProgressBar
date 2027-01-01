package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

/**
 * A train about to leave, on a rail that is the bar: someone waves from its window, and waits for an answer. Pass a
 * hand over the top of the phone, several times: its proximity sensor counts them, and each one brings somebody
 * else to a window. Once they have all been waved at, the train goes.
 *
 * In the hard version they all stop now and then: nobody must wave at who does not.
 */
class WavingHand : SensorLevel(Sensor.TYPE_PROXIMITY) {
    private val scene: Scene by lazy { Scene(this, R.string.scene21, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var covered = false
    override val fuse = 40

    /** Whether they wave, in the hard version; a hand on its way when they stop is forgiven. */
    @VisibleForTesting
    internal val isWaving get() = scene.time % HARD_CYCLE < HARD_WAVES
    private val isForgiven get() = scene.time % HARD_CYCLE < HARD_WAVES + FORGIVEN

    /** How far up each passenger has come to the window, from 0 to 1. */
    private val up = FloatArray(WINDOWS)

    /** Seconds left to cheer, and to say no to a finger. */
    private var joy = 0f
    private var no = 0f

    /** From 0 to 1, the shadow of the hand over the train. */
    private var shadow = 0f
    private var gone = 0f
    private var pace = 0f
    private val glass = Path()
    private val arm = Path()

    private val pitch get() = (2 * scene.reach - 16) / WINDOWS

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout { bar.translationY = RAIL * scene.unit }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.values[0] < minOf(event.sensor.maximumRange, NEAR_CM)
        if (now && !covered) {
            if (isHard && !isForgiven) fall()
            filled += 20
            joy = JOY_SECONDS
        }
        covered = now
    }

    private fun touch(action: Int, @Suppress("UNUSED_PARAMETER") finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN) no = NO_SECONDS
    }

    private fun step(seconds: Float) {
        for (window in up.indices) up[window] = up[window].towards(if (window <= filled / 20) 1f else 0f, 9f, seconds)
        joy = max(0f, joy - seconds)
        no = max(0f, no - seconds)
        shadow = shadow.towards(if (covered) 1f else 0f, 14f, seconds)
        if (filled == FULL) pace += 1_500 * seconds
        gone += pace * seconds
    }

    private fun Canvas.paint() {
        val edges = scene.edges
        // The sleepers, under the rail
        for (sleeper in 0 until 18) {
            val x = -scene.reach + (sleeper + 0.5f) * scene.reach / 9
            drawLine(x - 9, RAIL + 15, x + 9, RAIL + 15, scene.line(scene.shade(0.2f), 6f))
        }
        val long = pitch * WINDOWS + 16
        // It is longer than the screen, and trembles a little
        withTranslation(gone, sin(scene.time * 21) * 0.5f) {
            for (carriage in -2..1) {
                val middle = carriage * (long + GAP)
                if (middle + gone + long / 2 > edges.left && middle + gone - long / 2 < edges.right) withTranslation(middle, 0f) { carriage(long / 2, carriage == 0) }
            }
        }
        if (shadow > 0.01f) drawRect(edges.left, ROOF - 12, edges.right, RAIL - 9, scene.solid(scene.ground.faded(0.5f * shadow)))
    }

    private fun Canvas.carriage(half: Float, isLit: Boolean) {
        drawRect(half - 4, 20f, half + GAP + 4, 130f, scene.solid(scene.shade(0.16f)))
        for (bogie in listOf(-half + 110, half - 110)) {
            drawRoundRect(bogie - 52, 138f, bogie + 52, 156f, 8f, 8f, scene.solid(scene.shade(0.22f)))
            for (side in listOf(-30f, 30f)) wheel(bogie + side)
        }
        drawRoundRect(-half + 22, ROOF - 9, half - 22, ROOF + 12, 9f, 9f, scene.solid(scene.shade(0.22f)))
        drawRoundRect(-half, ROOF, half, 144f, 20f, 20f, scene.solid(scene.shade(0.34f)))
        drawRect(-half, 112f, half, 122f, scene.solid(scene.fill))
        for (window in 0 until WINDOWS) withTranslation(-half + 8 + (window + 0.5f) * pitch, 0f) { window(window, if (isLit) up[window] else 0f) }
    }

    private fun Canvas.wheel(x: Float) {
        drawCircle(x, 154f, 14f, scene.solid(scene.ground))
        drawCircle(x, 154f, 11.5f, scene.solid(scene.shade(0.6f)))
        val turned = gone / 12
        drawLine(x - 7 * cos(turned), 154 - 7 * sin(turned), x + 7 * cos(turned), 154 + 7 * sin(turned), scene.line(scene.ground, 3f))
    }

    private fun Canvas.window(index: Int, shown: Float) {
        val wide = pitch / 2 - 9
        glass.rewind()
        glass.addRoundRect(-wide, 8f, wide, 98f, 12f, 12f, Path.Direction.CW)
        drawPath(glass, scene.solid(scene.ground.mixed(scene.fill, 0.28f * shown).let { if (shown > 0.01f) it else scene.shade(0.1f) }))
        if (shown > 0.02f) withClip(glass) { withTranslation(-6f, (1 - shown) * 90) { passenger(index) } }
        drawPath(glass, scene.line(scene.shade(0.6f), 3f))
    }

    private fun Int.mixed(other: Int, share: Float) = androidx.core.graphics.ColorUtils.blendARGB(this, other, share)

    /** Each has a head of their own; who waves first does it again and again, with a pause to see whether one waves back. */
    private fun Canvas.passenger(index: Int) {
        val time = scene.time + index * 0.37f
        val isWaving = if (isHard) this@WavingHand.isWaving else joy > 0 || time % 3.4f < 2f
        val swing = if (isWaving) sin(time * if (joy > 0) 19 else 9) * 0.42f else 0f
        val turned = sin(no * 26) * 5 * (no / NO_SECONDS) + if (isWaving) 0f else 2f
        val hop = if (joy > 0) -abs(sin(time * 11)) * 5 else 0f
        withTranslation(0f, hop) {
            val cloth = if (index % 2 == 0) scene.fill else scene.shade(0.55f)
            val hair = scene.shade(if (index % 3 == 1) 0.3f else 0.5f)
            val look = index % 6
            if (look == 3) drawRoundRect(turned - 21, 32f, turned + 21, 84f, 18f, 18f, scene.solid(hair))
            // The arm that waves, up from the shoulder
            val elbowX = 33f
            val elbowY = if (isWaving) 72f else 86f
            val (handX, handY) = if (isWaving) elbowX + sin(swing) * 36 to elbowY - cos(swing) * 36 else 24f to 104f
            arm.rewind()
            arm.moveTo(12f, 88f)
            arm.lineTo(elbowX, elbowY)
            arm.lineTo(handX, handY)
            drawPath(arm, scene.line(cloth, 12f))
            drawCircle(handX, handY - 3, 8.5f, scene.solid(scene.ink))
            drawRoundRect(-24f, 74f, 24f, 130f, 18f, 18f, scene.solid(cloth))
            drawCircle(turned * 0.6f, 54f, 19f, scene.solid(scene.ink))
            hair(look, turned, hair)
            for (eye in listOf(-6f, 6f)) drawCircle(turned * 1.5f + eye, 54f, 2.4f, scene.solid(scene.ground))
            if (isWaving) {
                drawArc(turned * 1.5f - 6, 54f, turned * 1.5f + 6, 65f, 20f, 140f, false, scene.line(scene.ground, 2.4f))
            } else {
                drawCircle(turned * 1.5f, 63f, 2.6f, scene.solid(scene.ground))
            }
        }
    }

    private fun Canvas.hair(look: Int, turned: Float, colour: Int) {
        val x = turned * 0.6f
        if (look == 0) drawCircle(x, 30f, 9f, scene.solid(colour))
        if (look == 4) for (curl in -2..2) drawCircle(x + curl * 9, 39f + abs(curl) * 3, 8f, scene.solid(colour))
        if (look == 1) drawLine(x + 2, 42f, x + 27, 42f, scene.line(colour, 5f))
        if (look != 2 && look != 4) drawArc(x - 20, 33f, x + 20, 73f, 190f, 160f, false, scene.solid(colour))
        if (look == 2) drawArc(x - 11, 54f, x + 11, 76f, 0f, 180f, false, scene.solid(colour))
    }

    private companion object {
        const val NEAR_CM = 5f

        /** In the hard version, all together: how long they wave, out of how long. */
        const val HARD_WAVES = 1.7f
        const val HARD_CYCLE = 3.3f
        const val FORGIVEN = 0.3f
        const val WINDOWS = 6
        const val RAIL = 176f
        const val ROOF = -12f
        const val GAP = 14f
        const val JOY_SECONDS = 1.1f
        const val NO_SECONDS = 0.6f
    }
}
