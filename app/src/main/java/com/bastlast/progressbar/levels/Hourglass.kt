package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Half of the bar is sand run down an hourglass, where somebody is at the beach: turn the phone upside down, and wait.
 *
 * HARDCORE: that somebody gets stuck in the neck, twice. The sand pushes, the glass cracks: the phone is to be put
 * upright again for an instant, for them to fall out. See Plug.
 */
class Hourglass : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene50, step = ::step, draw = { paint() }, touch = ::touch) }

    @VisibleForTesting
    internal val plug by lazy { Plug() }

    /** What pulls the sand to the bottom of the screen, in m/s². */
    private var down = 0f

    /** Which end of the screen the sand lies towards: 0 for the bottom, 1 for the top. */
    private var side = 0f

    /** How much sand has gone from the bottom of the screen to its top, from 0 to 1. */
    private var gone = 0f

    /** The hourglass can be turned with a finger, but does not stay so. */
    private var turn = 0f
    private var lastTouch: Float? = null

    private val centre get() = (scene.edges.bottom + 8) / 2
    private val isStuck get() = isHard && plug.isStuck

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.progress = HALF
        filled = HALF
        scene.keepScreenOn = true
    }

    override fun onSensorChanged(event: SensorEvent) {
        down = event.onScreen(this).second
    }

    private fun touch(action: Int, finger: PointF) {
        val angle = Math.toDegrees(atan2(finger.y - centre, finger.x).toDouble()).toFloat()
        when (action) {
            MotionEvent.ACTION_DOWN -> lastTouch = angle.takeIf { hypot(finger.x, finger.y - centre) < REACH }
            MotionEvent.ACTION_MOVE -> lastTouch?.let {
                turn += (angle - it + 540) % 360 - 180
                lastTouch = angle
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                turn = (turn + 540) % 360 - 180
                lastTouch = null
            }
        }
    }

    private fun step(elapsed: Float) {
        if (lastTouch == null) {
            turn -= turn * (elapsed * 7).coerceAtMost(1f)
        }
        val isOver = down < -UPSIDE_DOWN
        if (isHard) watch(elapsed, isOver)
        if (isOver) {
            side = (side + elapsed * 4).coerceAtMost(1f)
            if (!isStuck) gone += elapsed / FLOW_S
        } else {
            side = (side - elapsed * 4).coerceAtLeast(0f)
            // What has run stays there, but in the hard version
            if (isHard && down > UPRIGHT) gone -= elapsed / FLOW_S * 0.4f
        }
        gone = gone.coerceIn(0f, 1f)
        filled = HALF + (gone * (FULL - HALF)).toInt()
    }

    private fun watch(elapsed: Float, isOver: Boolean) {
        val before = plug.isStuck
        plug.step(elapsed, gone, isOver, isUpright = down > UPRIGHT)
        if (before == plug.isStuck) {
            if (plug.isBroken) fall()
            return
        }
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        play(Sound.CLICK)
    }

    private fun Canvas.paint() {
        dunes(scene)
        withTranslation(0f, centre) {
            withRotation(turn) {
                frame(scene)
                drawPath(GLASS, scene.solid(scene.ground))
                withClip(GLASS) {
                    sand(1, (1 - gone) * FULLEST, side)
                    sand(-1, gone * FULLEST, 1 - side)
                    if (!isStuck && down < -UPSIDE_DOWN && gone < 1f) drawLine(0f, 6f, 0f, -TALL, scene.line(scene.fill, 4f))
                    bather()
                }
                if (isHard) plug.run { cracks(scene) }
                drawPath(GLASS, scene.line(scene.ink, 4.5f))
                drawPath(SHINE, scene.line(scene.ink.faded(0.5f), 4f))
            }
        }
    }

    /** The one at the beach keeps to the top of the sand, whichever way that is. */
    private fun Canvas.bather() {
        val left = (1 - gone) * FULLEST
        val rest = sqrt(1 - left) * TALL
        val over = sqrt(left) * TALL
        val upset = minOf(1f, abs(turn) / 40)
        when {
            isStuck -> withRotation(180f) { withTranslation(0f, 8f) { stuck(scene) } }
            side < 0.5f -> withTranslation(0f, rest + (TALL * 0.2f - rest) * side) { withRotation(-turn * 0.5f) { scale(1.25f, 1.25f); resting(scene, upset) } }
            else -> withTranslation(sin(scene.time * 3) * 4, over * (side * 2 - 1).coerceIn(0f, 1f) + 4) { withRotation(180f + sin(scene.time * 3) * 6) { floating(scene) } }
        }
    }

    /** The sand of one bulb lies against its far end, or against the neck once upside down. */
    private fun Canvas.sand(way: Int, amount: Float, onTheNeck: Float) {
        if (amount <= 0.005f) {
            return
        }
        val from = sqrt(1 - amount) * (1 - onTheNeck)
        val to = 1 + (sqrt(amount) - 1) * onTheNeck
        val a = way * TALL * from
        val b = way * TALL * to
        drawRect(-WIDE, minOf(a, b), WIDE, maxOf(a, b), scene.solid(scene.fill))
    }

    private companion object {
        const val HALF = 50
        const val UPSIDE_DOWN = 5f

        /** Less than what it takes to turn it over: nobody holds a phone that straight. */
        const val UPRIGHT = 3f
        const val FLOW_S = 4f
        const val FULLEST = 0.42f
        const val REACH = 120f
        const val TALL = 84f
        const val WIDE = 74f
        val GLASS = told("M -72 -84 L 72 -84 C 72 -34 6 -28 6 0 C 6 28 72 34 72 84 L -72 84 C -72 34 -6 28 -6 0 C -6 -28 -72 -34 -72 -84 Z")
        val SHINE = told("M -58 -70 C -57 -56 -50 -46 -40 -38 M -55 68 C -54 58 -50 52 -46 47")
    }
}
