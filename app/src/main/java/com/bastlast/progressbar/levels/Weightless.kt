package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Let the phone weigh nothing, as its floating number suggests: lowered all at once, without ever leaving the
 * hand. The falls add up, so a few short ones are enough: nobody should have to throw their phone.
 *
 * On the bar, an astronaut who would like to float only manages to hop: higher and more slowly after each fall.
 */
class Weightless : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private class Dust(val x: Float, val way: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene36, step = ::step, draw = { paint() }, touch = ::touch) }
    private var lastEvent = 0L

    /** Nothing harder in the HARDCORE mode, on purpose: that would be bigger falls of the phone. */
    override val fuse = 45
    private val falls = Falls()

    /** Whether the phone is falling now. */
    private var isFalling = false

    /** Where the astronaut is from where they stand, upwards, and how fast they go there. */
    private val place = PointF()
    private val speed = PointF()
    private var lean = 0f
    private var resting = 0.6f

    /** From 0 to 1, how much they are squashed by their landing, and how free their limbs are. */
    private var squash = 0f
    private var free = 0f
    private val dust = mutableListOf<Dust>()

    private val home get() = -scene.reach * 0.4f
    private val lander get() = scene.reach * 0.6f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idle(number, View.ROTATION, FLOATING_MS, 0f, TILT, 0f, -TILT, 0f)
        scene.doOnLayout { bar.translationY = GROUND * scene.unit }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        val elapsed = if (lastEvent == 0L) 0 else (event.timestamp - lastEvent) / 1_000_000
        lastEvent = event.timestamp
        val force = sqrt(x * x + y * y + z * z)
        isFalling = force < SensorManager.GRAVITY_EARTH / 2
        falls.feel(force, elapsed.coerceIn(0, LONGEST_STEP_MS))
        filled = (falls.total * FULL / FALL_MS).toInt()
    }

    private fun touch(action: Int, finger: PointF) {
        val x = home + place.x - finger.x
        val y = finger.y - (FEET - place.y - 50)
        if (action != MotionEvent.ACTION_DOWN || hypot(x, y) > 80) return
        // Pushed away from the finger, and heavy as they are
        speed.offset((if (x < 0) -1f else 1f) * (90 + 120 * filled / FULL), 130f)
        resting = 0.5f
        play(Sound.PRESS, 0.8f, 0.5f)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    private fun step(seconds: Float) {
        val share = filled / FULL.toFloat()
        val isWon = filled == FULL
        if (isWon && speed.y < 500) speed.y = 1_000f
        val isOnGround = place.y <= 0
        free = free.towards(if (isOnGround) 0f else min(1f, 0.25f + share), 6f, seconds)
        squash = squash.towards(0f, 9f, seconds)
        if (isOnGround && speed.y <= 0) {
            resting -= seconds
            speed.x = speed.x.towards(0f, 14f, seconds)
            lean = lean.towards(0f, 12f, seconds)
            if (resting <= 0 || isFalling) speed.y = if (isFalling) 120f else HOP
        } else {
            val weight = if (isFalling || isWon) -60f else WEIGHT * (1 - share) * (1 - share) + 30
            speed.y -= weight * seconds
            // Held back by the rope
            if (!isWon) speed.y -= max(0f, place.y - HIGHEST) * 9 * seconds
            lean += (speed.x * 0.4f + 26 * share * sin(scene.time * 0.9f)) * seconds
        }
        speed.x -= place.x * 3 * seconds
        place.offset(speed.x * seconds, speed.y * seconds)
        if (place.y < 0) {
            squash = min(1f, -speed.y / 190)
            for (side in listOf(-1f, 1f)) for (grain in 1..3) dust += Dust(home + place.x + side * 14, side * grain * 14)
            place.y = 0f
            speed.y = 0f
            resting = 0.9f
        }
        dust.removeAll {
            it.age += seconds
            it.age > DUST_SECONDS
        }
    }

    private fun Canvas.paint() {
        sky()
        rope()
        lander()
        flag()
        dust.forEach {
            val gone = it.age / DUST_SECONDS
            drawCircle(it.x + it.way * gone * 1.6f, FEET - 3 - 9 * sin(gone * PI.toFloat()), 3.5f * (1 - gone * 0.5f), scene.solid(scene.ink.faded(0.5f * (1 - gone))))
        }
        withTranslation(home + place.x, FEET - place.y) {
            scale(1 + 0.12f * squash, 1 - 0.16f * squash)
            withRotation(lean, 0f, -52f) { astronaut() }
        }
    }

    private fun Canvas.sky() {
        for (star in 0 until STARS) {
            val x = -scene.reach + (star * 137 % 100) / 50f * scene.reach
            val y = -150 + (star * 61 % 100) / 100f * 260
            if (abs(x) < 110 && y < -30) continue
            drawCircle(x, y, 1.6f + star % 3 * 0.7f, scene.solid(scene.ink.faded(0.35f + 0.3f * sin(scene.time * 1.7f + star * 2))))
        }
        // A planet, and its ring that goes behind it
        withTranslation(-scene.reach * 0.74f, -78f) {
            withRotation(-18f) {
                val ring = scene.line(scene.shade(0.6f), 5f)
                drawArc(-52f, -13f, 52f, 13f, 180f, 180f, false, ring)
                drawCircle(0f, 0f, 29f, scene.solid(scene.shade(0.3f)))
                drawArc(-52f, -13f, 52f, 13f, 0f, 180f, false, scene.line(scene.ground, 11f))
                drawArc(-52f, -13f, 52f, 13f, 0f, 180f, false, scene.line(scene.shade(0.6f), 5f))
            }
        }
    }

    /** It drags on the ground, as long as anything weighs something. */
    private fun Canvas.rope() {
        val x = home + place.x + 16
        val y = FEET - place.y - 52
        if (filled == FULL) {
            // Let go of at last
            drawPath(from(x, y) { cubicTo(x + 50, y + 40, x - 6, y + 90, x + 34, y + 140) }, scene.line(scene.fill, 4f))
            return
        }
        val end = lander - 34
        val low = min(FEET - 2, (y + 84) / 2 + 150 * (1 - filled / FULL.toFloat()) + 20)
        val wave = sin(scene.time * 2.1f) * (4 + 22 * filled / FULL)
        drawPath(from(x, y) { cubicTo(x + (end - x) * 0.3f, low + wave, x + (end - x) * 0.66f, low - wave, end, 84f) }, scene.line(scene.fill, 4f))
    }

    private fun Canvas.lander() = withTranslation(lander, FEET) {
        val leg = scene.shade(0.45f)
        for (side in listOf(-1, 1)) {
            drawLine(side * 30f, -44f, side * 58f, -5f, scene.line(leg, 6f))
            drawLine(side * 14f, -36f, side * 50f, -16f, scene.line(leg, 4f))
            drawLine(side * 48f, -3f, side * 68f, -3f, scene.line(leg, 6f))
        }
        part(scene, through(-11f, -34f, 11f, -34f, 18f, -16f, -18f, -16f), scene.shade(0.3f))
        part(scene, through(-42f, -72f, 42f, -72f, 42f, -40f, 30f, -32f, -30f, -32f, -42f, -40f), scene.fill)
        part(scene, through(-24f, -124f, 20f, -124f, 38f, -104f, 34f, -78f, -34f, -78f, -38f, -104f), scene.ink)
        drawCircle(-10f, -101f, 11f, scene.solid(scene.ground))
        drawLine(-16f, -106f, -9f, -109f, scene.line(scene.shade(0.6f), 3f))
        drawLine(14f, -106f, 22f, -94f, scene.line(scene.shade(0.45f), 5f))
        drawLine(8f, -126f, 8f, -146f, scene.line(scene.shade(0.6f), 3.5f))
        drawCircle(8f, -149f, 4.5f, scene.solid(if (scene.time % 1.6f < 0.8f) scene.fill else scene.shade(0.3f)))
    }

    /** Nothing blows here: a bar holds it up, and it only trembles. */
    private fun Canvas.flag() = withTranslation(-scene.reach * 0.86f, FEET) {
        drawLine(0f, -2f, 0f, -84f, scene.line(scene.shade(0.6f), 4f))
        val wave = sin(scene.time * 1.3f) * 3
        part(scene, from(4f, -82f) {
            lineTo(52f, -82f)
            quadTo(56f + wave, -66f, 52f, -50f)
            quadTo(28f, -55f - wave, 4f, -50f)
            close()
        }, scene.fill, 2f, 2f)
    }

    /** From their feet up. */
    private fun Canvas.astronaut() {
        val spread = free * 22
        val swing = sin(scene.time * 2.6f) * 8 * free
        part(scene, Path().apply { addRoundRect(-24f, -66f, 24f, -28f, 9f, 9f, Path.Direction.CW) }, scene.shade(0.45f))
        for (side in listOf(-1, 1)) {
            limb(side * 10f, -28f, side * (11f + spread * 0.4f), -15f, side * (12f + spread * 0.5f) + swing, -7f + free * 4, 15f)
            limb(side * 17f, -56f, side * (27f + spread * 0.3f), -46f - spread * 0.5f, side * (28f + spread * 0.6f), -34f - spread * 1.6f + swing * side, 12f)
        }
        part(scene, Path().apply { addRoundRect(-18f, -64f, 18f, -24f, 11f, 11f, Path.Direction.CW) }, scene.ink)
        drawRoundRect(-9f, -46f, 9f, -35f, 3f, 3f, scene.solid(scene.fill))
        drawCircle(0f, -80f, 29f, scene.solid(scene.ground))
        drawCircle(0f, -80f, 25f, scene.solid(scene.ink))
        val visor = Path().apply { addRoundRect(-18f, -94f, 20f, -66f, 14f, 14f, Path.Direction.CW) }
        drawPath(visor, scene.solid(scene.ground))
        withClip(visor) { drawLine(-10f, -84f, 0f, -96f, scene.line(scene.shade(0.45f), 5f)) }
        // Two eyes that look up, where they would like to be
        val blink = scene.time % 3.3f < 0.12f
        for (side in listOf(-1, 1)) drawOval(2 + side * 6f - 2.4f, if (blink) -80f else -84f, 2 + side * 6f + 2.4f, if (blink) -79f else -77f, scene.solid(scene.ink))
    }

    private fun Canvas.limb(x: Float, y: Float, middleX: Float, middleY: Float, endX: Float, endY: Float, width: Float) {
        val path = from(x, y) { quadTo(middleX, middleY, endX, endY) }
        drawPath(path, scene.line(scene.ground, width + 8))
        drawPath(path, scene.line(scene.ink, width))
    }

    private companion object {
        const val FALL_MS = 300L
        const val LONGEST_STEP_MS = 40L
        const val TILT = 8f
        const val FLOATING_MS = 2_800L

        /** From the place of a bar, down to the one that is the ground, and to what stands on it. */
        const val GROUND = 158f
        const val FEET = 149f
        const val HOP = 150f
        const val WEIGHT = 1_000f
        const val HIGHEST = 62f
        const val DUST_SECONDS = 0.5f
        const val STARS = 28
    }
}

/** Adds up the time spent weighing less than half of one's weight. */
class Falls {
    private var current = 0L

    /** In milliseconds. */
    var total = 0L
        private set

    /** Told the [force] felt, in m/s², for the last [milliseconds]. */
    fun feel(force: Float, milliseconds: Long) {
        if (force >= WEIGHTLESS) {
            current = 0
            return
        }
        current += milliseconds
        // Shaking crosses this too, but never for long
        if (current > SHORTEST_MS) {
            total += milliseconds
        }
    }

    private companion object {
        const val WEIGHTLESS = SensorManager.GRAVITY_EARTH / 2
        const val SHORTEST_MS = 30L
    }
}
