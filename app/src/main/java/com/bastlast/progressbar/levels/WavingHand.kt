package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * A train about to leave, on a rail that is the bar. Someone waves from its window, then lays a hand on the pane, as in
 * films: lay yours on it, the screen is the pane. Each time somebody else comes to a window, and then the train goes.
 * Or wave back, a hand over the top of the phone: once is enough, for everybody. Not all phones feel it.
 *
 * In the hard version they take their hand away, and come back: nobody must leave theirs there once it has gone. And
 * a wave is only for who has their hand on the pane.
 */
class WavingHand : SensorLevel(Sensor.TYPE_PROXIMITY) {
    private val scene: Scene by lazy { Scene(this, R.string.scene21, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Whether a hand is over the phone; unknown until the sensor tells, and some only ever tell of a hand that is not there. */
    @VisibleForTesting
    internal var covered: Boolean? = null
    override val fuse = 40

    private val passengers = List(WINDOWS) { Passenger() }

    /** The window where one waits for a hand. */
    private val turn get() = (filled / 20).coerceAtMost(WINDOWS - 1)

    /** Whether there is one to meet. */
    @VisibleForTesting
    internal val isAwaited get() = passengers[turn].palm > THERE

    private var finger: PointF? = null

    /** How long the two hands have been on each side of the pane. */
    private var held = 0f

    /** In the hard version: how long a hand has been on a pane that another has left, and the last window where there was one. */
    private var alone = 0f
    private var met = -1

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

    /** Each comes to the window, waves, then lays a hand on the pane and waits for another. */
    private inner class Passenger {
        /** How far up they have come, how much their hand is on the pane, and how warm another one has made it: from 0 to 1. */
        var up = 0f
        var palm = 0f
        var warmth = 0f
        var isLeaving = false
        private var waited = 0f

        /** In the hard version they make one wait for it, keep their hand there for a while, take it away, and so on. */
        private val late by lazy { if (isHard) 1.1f + Random.nextFloat() * 2.1f else 1f }

        fun wait(isTheirTurn: Boolean, seconds: Float) {
            waited = if (isTheirTurn) waited + seconds else 0f
            val since = (waited - late) % (STAYS + GOES)
            palm = palm.towards(if (isTheirTurn && waited > late && (!isHard || since < STAYS)) 1f else 0f, 10f, seconds)
            // It trembles before it leaves
            isLeaving = isHard && palm > 0.5f && since > STAYS - 0.5f
            if (!isTheirTurn) warmth = warmth.towards(0f, 6f, seconds)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout { bar.translationY = RAIL * scene.unit }
    }

    override fun onPause() {
        super.onPause()
        finger = null
        covered = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.values[0] < minOf(event.sensor.maximumRange, NEAR_CM)
        if (now && covered == false && filled < FULL) {
            if (!isHard) greet(FULL) else if (isAwaited) greet(filled + 20)
        }
        covered = now
    }

    private fun greet(share: Int) {
        filled = share
        joy = JOY_SECONDS
        no = 0f
        held = 0f
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE -> this.finger = PointF(finger.x, finger.y)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> this.finger = null
        }
        if (action == MotionEvent.ACTION_DOWN && !isOnThePane(finger)) no = NO_SECONDS
    }

    /** The middle of a pane. */
    @VisibleForTesting
    internal fun pane(window: Int) = PointF(-scene.reach + 8 + (window + 0.5f) * pitch, PANE)

    private fun isOnThePane(place: PointF) = pane(turn).let { abs(place.x - it.x) < pitch / 2 && abs(place.y - it.y) < 62 }

    /** A hand is laid and stays for a moment: a mere tap is no goodbye. */
    private fun touchHands(seconds: Float) {
        val one = passengers[turn]
        val isThere = finger?.let(::isOnThePane) == true
        // The two hands meet
        if (isThere && one.palm > THERE && held == 0f) scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        held = if (isThere && one.palm > THERE) held + seconds else max(0f, held - seconds * 2)
        if (isHard) {
            if (one.palm > THERE) met = turn
            alone = if (isThere && met == turn && one.palm < 0.3f) alone + seconds else 0f
            if (alone > ALONE_SECONDS) {
                fall()
                return
            }
        }
        one.warmth = min(1f, held / HELD_SECONDS)
        if (held >= HELD_SECONDS) greet(filled + 20)
    }

    private fun step(seconds: Float) {
        if (filled < FULL) touchHands(seconds)
        for ((window, one) in passengers.withIndex()) {
            one.up = one.up.towards(if (window <= filled / 20) 1f else 0f, 9f, seconds)
            one.wait(window == turn && filled < FULL, seconds)
        }
        joy = max(0f, joy - seconds)
        no = max(0f, no - seconds)
        shadow = shadow.towards(if (covered == true) 1f else 0f, 14f, seconds)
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
        for (window in 0 until WINDOWS) withTranslation(-half + 8 + (window + 0.5f) * pitch, 0f) { window(window, if (isLit) passengers[window].up else 0f) }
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
        if (shown > 0.02f) withClip(glass) {
            val one = passengers[index]
            val (x, y) = PRINT_X + (if (one.isLeaving) sin(scene.time * 50) * 2.5f else 0f) to PRINT_Y + (1 - one.palm) * 50
            if (one.warmth > 0.01f) drawCircle(x, y - 2, 34 * (0.3f + one.warmth * 0.9f), scene.solid(scene.fill.faded(one.warmth * 0.9f)))
            withTranslation(-6f - 13 * one.palm, (1 - shown) * 90) { passenger(index, one) }
            // In front of them, on the pane; it presses a little, again and again, as if to say: here
            if (one.palm > 0.01f) withTranslation(x, y) {
                val size = 1.05f * (1 + 0.05f * max(0f, sin(scene.time * 5)) * (1 - one.warmth))
                scale(size, size)
                palm(index, one.palm)
            }
        }
        drawPath(glass, scene.line(scene.shade(0.6f), 3f))
    }

    private fun Int.mixed(other: Int, share: Float) = androidx.core.graphics.ColorUtils.blendARGB(this, other, share)

    /** A hand laid on the pane, around its middle. */
    private fun Canvas.palm(index: Int, shown: Float) {
        drawLine(0f, 16f, -2f, 44f, scene.line((if (index % 2 == 0) scene.fill else scene.shade(0.55f)).faded(shown), 11f))
        for ((colour, width) in listOf(scene.ground to 10.5f, scene.ink to 6.2f)) {
            val paint = scene.line(colour.faded(shown), width)
            for ((x, top) in FINGERS) drawLine(x * 0.9f, 2f, x * 1.25f, top, paint)
            drawLine(-7f, 9f, -17f, -2f, paint)
            drawLine(-4f, 6f, 4f, 6f, paint)
        }
        drawRoundRect(-10f, -4f, 10f, 15f, 8f, 8f, scene.solid(scene.ink.faded(shown)))
    }

    /** Each has a head of their own; who waves first does it again and again, with a pause to see whether one waves back. */
    private fun Canvas.passenger(index: Int, one: Passenger) {
        val time = scene.time + index * 0.37f
        val isWaving = joy > 0 || one.palm < 0.1f && time % 3.4f < 2f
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
            if (one.palm < 0.3f) {
                arm.rewind()
                arm.moveTo(12f, 88f)
                arm.lineTo(elbowX, elbowY)
                arm.lineTo(handX, handY)
                drawPath(arm, scene.line(cloth, 12f))
                drawCircle(handX, handY - 3, 8.5f, scene.solid(scene.ink))
            }
            drawRoundRect(-24f, 74f, 24f, 130f, 18f, 18f, scene.solid(cloth))
            drawCircle(turned * 0.6f, 54f, 19f, scene.solid(scene.ink))
            hair(look, turned, hair)
            for (eye in listOf(-6f, 6f)) drawCircle(turned * 1.5f + eye, 54f, 2.4f, scene.solid(scene.ground))
            if (isWaving || one.warmth > 0.2f) {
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

        /** In the hard version: how long a hand stays on the pane, and how long it is away. */
        const val STAYS = 1.6f
        const val GOES = 1f

        /** From where a hand is on the pane, how long another has to be there, and how long one may stay alone. */
        const val THERE = 0.7f
        const val HELD_SECONDS = 0.7f
        const val ALONE_SECONDS = 0.4f

        /** The middle of a pane, from that of the bar, and where the hand of a passenger is on it. */
        const val PANE = 53f
        const val PRINT_X = 22f
        const val PRINT_Y = 58f
        val FINGERS = listOf(-7.5f to -19f, -2.5f to -24f, 2.7f to -23f, 7.8f to -16f)
        const val WINDOWS = 6
        const val RAIL = 176f
        const val ROOF = -12f
        const val GAP = 14f
        const val JOY_SECONDS = 1.1f
        const val NO_SECONDS = 0.6f
    }
}
