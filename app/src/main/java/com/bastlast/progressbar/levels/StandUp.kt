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
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * Tilt the phone until it stands up. A whole scene lies on its side: a rocket on its launch pad, held by a tower that
 * is the bar. Everything in it sags, until the sky is where it should be.
 *
 * In the hard version it is held still until it leaves, then a second one wants the other end of the phone.
 */
class StandUp : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private class Puff(val x: Float, val y: Float, val drift: Float, val size: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene11, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How far it stands, from 0 to 1, as it is drawn. */
    private var stood = 0f

    /** From 0 to 1, how hard its engine coughs, by itself from time to time or when it is touched. */
    private var cough = 0f
    private var nextCough = 1.6f
    private var gone = 0f
    private val puffs = mutableListOf<Puff>()
    private var nextPuff = 0f

    /** In the hard version: how many rockets have left, for how long the phone has stood, and whether one is leaving. */
    @VisibleForTesting
    internal var left = 0
        private set
    private var held = 0f
    private var lift = 0f
    private var leaves = false

    /** 1 when the sky is on the left, -1 when it is on the right, and where it is going. */
    private var side = 1f
    private var goal = 1f

    /** The ground is on the right, where the bottom of the phone is. */
    private val floor get() = scene.reach - 6
    private val tail get() = floor - 52

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        scene.doOnLayout { bar.translationY = TOWER * scene.unit }
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (isHard) {
            // Either end is the first
            if (left == 0 && held == 0f && abs(event.values[1]) > 2.5f) goal = if (event.values[1] > 0) 1f else -1f
            lift = (event.values[1] * goal / STANDING).coerceIn(0f, 1f)
            return
        }
        // On either end: the sky goes where it is
        if (abs(event.values[1]) > 2.5f) goal = if (event.values[1] > 0) 1f else -1f
        filled = (event.values[1] * goal * FULL / STANDING).toInt()
    }

    /** Standing, it counts; no more, once it counts, it falls. The second one only knows the other end. */
    private fun stand(seconds: Float) {
        if (leaves) {
            if (gone < 0.55f) return
            leaves = false
            gone = 0f
            goal = -goal
            stood = 0f
            lift = 0f
        }
        when {
            lift > 0.97f -> held += seconds
            lift > 0.85f -> Unit
            held > 0.35f -> return fall()
            else -> held = 0f
        }
        filled = min((left + held / HOLD) * FULL / 2, FULL - 1f).toInt()
        if (held < HOLD) return
        held = 0f
        left++
        if (left == 2) filled = FULL else leaves = true
    }

    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && finger.x * goal > tail - LONG - 60 && abs(finger.y - AXIS) < 76) {
            cough = 1f
            play(Sound.KNOCK, 0.8f, 0.4f)
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        }
    }

    private fun step(seconds: Float) {
        if (isHard && filled < FULL) stand(seconds)
        val isWon = filled == FULL || leaves
        side = side.towards(goal, 12f, seconds)
        stood = stood.towards(if (!isHard) filled / FULL.toFloat() else if (isWon) 1f else lift, 10f, seconds)
        nextCough -= seconds
        if (nextCough <= 0) {
            nextCough = 3.4f
            cough = max(cough, 0.75f)
        }
        cough = cough.towards(0f, 3.2f, seconds)
        if (isWon) gone += seconds
        nextPuff -= seconds * (power * 1.4f + if (isWon) 3 else 0)
        if (nextPuff <= 0 && power > 0.12f) {
            nextPuff = 0.06f
            val side = if (Random.nextBoolean()) 1 else -1
            puffs += Puff(floor - 8, AXIS + side * Random.nextFloat() * 16, side * (50 + 120 * power * Random.nextFloat()), 6 + 9 * power * Random.nextFloat())
        }
        puffs.removeAll {
            it.age += seconds
            it.age > PUFF_SECONDS
        }
    }

    /** What comes out of the engine, from 0 to 1. */
    private val power get() = max(cough * 0.5f, (stood - 0.25f) / 0.75f).coerceIn(0f, 1f)

    /** In degrees, how far what should be upright falls towards the bottom of the screen. */
    private val sag get() = (1 - stood) * (1 - cough * 0.8f)

    private fun Canvas.paint() = withScale(if (abs(side) < 0.05f) 0.05f else side, 1f) {
        sky()
        ground()
        tower()
        puffs.forEach {
            val age = it.age / PUFF_SECONDS
            drawCircle(it.x - age * 12, it.y + it.drift * age, it.size * (0.6f + age), scene.solid(scene.ink.faded(0.45f * (1 - age))))
        }
        val flown = ACCELERATION * gone * gone / 2
        withTranslation(tail - flown, AXIS) { withRotation(-sag * 5.5f + sin(scene.time * 70) * power * 0.5f) { rocket() } }
    }

    private fun Canvas.sky() {
        for (star in 0 until STARS) {
            // Spread without order, and always at the same places
            val x = -scene.reach - 20 + (star * 137 % 100) / 100f * (scene.reach * 1.25f)
            val y = -140 + (star * 61 % 100) / 100f * 250
            if (abs(x) < 90 && y < -30) continue
            val seen = 0.35f + 0.3f * sin(scene.time * 1.7f + star * 2)
            drawCircle(x, y, 1.6f + star % 3 * 0.7f, scene.solid(scene.ink.faded(seen)))
        }
    }

    /** With three trees, as lost as the rocket. */
    private fun Canvas.ground() {
        val edges = scene.edges
        drawRect(floor, edges.top - 4, edges.right + 4, edges.bottom + 4, scene.solid(scene.shade(0.3f)))
        for ((y, size) in TREES) withTranslation(floor, y) {
            scale(size, size)
            withRotation(-sag * (13 + 2 * sin(scene.time * 2 + y))) {
                drawLine(2f, 0f, -24f, 0f, scene.line(scene.shade(0.45f), 6f))
                part(scene, through(-14f, -19f, -42f, 0f, -14f, 19f), scene.shade(0.45f), 5f, 0f)
                part(scene, through(-34f, -15f, -60f, 0f, -34f, 15f), scene.shade(0.45f), 5f, 2f)
            }
        }
        // What the rocket stands on
        drawRoundRect(floor - 12, AXIS - 46, floor + 6, AXIS + 46, 5f, 5f, scene.solid(scene.shade(0.6f)))
    }

    /** The bar, a rail beside it, and what holds both; its arms let the rocket go as it stands. */
    private fun Canvas.tower() = withTranslation(0f, TOWER) {
        val reach = scene.reach
        val end = floor - 2
        val iron = scene.line(scene.shade(0.3f), 4f)
        drawLine(-reach + 14, 30f, end, 30f, iron)
        val parts = ((end + reach - 20) / 34).toInt()
        val wide = (end + reach - 20) / parts
        for (part in 0 until parts) {
            val x = -reach + 20 + part * wide
            val (from, to) = if (part % 2 == 0) 8f to 30f else 30f to 8f
            drawLine(x, from, x + wide, to, iron)
        }
        for (arm in 0..1) withTranslation(tail - 74 - arm * 110, -6f) {
            withRotation(-75 * min(1f, gone * 9) - 8 * cough) {
                drawLine(0f, 0f, 0f, -36f, scene.line(scene.shade(0.45f), 7f))
            }
        }
        val outline = Path().apply { addRoundRect(-reach, -8f, end, 8f, 8f, 8f, Path.Direction.CW) }
        drawPath(outline, scene.solid(scene.track))
        if (filled > 0) withClip(outline) {
            // From the left, as every bar, even when the stage is turned round
            val long = (end + reach) * filled / FULL
            drawRect(if (goal > 0) -reach else end - long, -8f, if (goal > 0) long - reach else end, 8f, scene.solid(scene.fill))
        }
    }

    /** Its nose to the left, from the end of its tail. */
    private fun Canvas.rocket() {
        if (power > 0.05f) {
            val flicker = 1 + 0.18f * sin(scene.time * 61) + 0.1f * sin(scene.time * 97)
            val long = (16 + 34 * power + if (gone > 0) 90 else 0) * flicker
            drawPath(flame(long, 17f), scene.solid(scene.fill))
            drawPath(flame(long * 0.55f, 9f), scene.solid(scene.ink))
        }
        part(scene, through(-4f, -19f, 12f, -25f, 12f, 25f, -4f, 19f), scene.shade(0.45f))
        for (side in listOf(-1, 1)) {
            part(scene, from(-78f, side * 30f) {
                quadTo(-40f, side * 40f, -10f, side * 66f)
                lineTo(4f, side * 66f)
                lineTo(-8f, side * 24f)
                close()
            }, scene.fill)
        }
        val body = from(0f, -24f) {
            cubicTo(-60f, -46f, -150f, -44f, -196f, -28f)
            lineTo(-196f, 28f)
            cubicTo(-150f, 44f, -60f, 46f, 0f, 24f)
            close()
        }
        part(scene, body, scene.ink)
        part(scene, from(-202f, -26f) {
            quadTo(-LONG + 14, -14f, -LONG, 0f)
            quadTo(-LONG + 14, 14f, -202f, 26f)
            close()
        }, scene.fill)
        drawLine(-52f, 0f, -14f, 0f, scene.line(scene.ground, 11f))
        drawLine(-52f, 0f, -14f, 0f, scene.line(scene.fill, 5f))
        passenger()
    }

    private fun flame(long: Float, wide: Float) = from(12f, -wide) {
        quadTo(12 + long * 0.5f, -wide * 1.1f, 12 + long, 0f)
        quadTo(12 + long * 0.5f, wide * 1.1f, 12f, wide)
        close()
    }

    /** Behind its window, somebody keeps their head up whichever way the rocket lies. */
    private fun Canvas.passenger() = withTranslation(-132f, 0f) {
        drawCircle(0f, 0f, 26f, scene.solid(scene.shade(0.45f)))
        drawCircle(0f, 0f, 20f, scene.solid(scene.ground))
        withRotation(-asin(stood.coerceIn(0f, 1f)) * 180 / PI.toFloat()) {
            withClip(Path().apply { addCircle(0f, 0f, 19f, Path.Direction.CW) }) {
                drawCircle(0f, 21f, 14f, scene.solid(scene.fill))
                drawCircle(0f, 1f, 11f, scene.solid(scene.ink))
                val blink = scene.time % 2.9f < 0.12f
                for (side in listOf(-1, 1)) drawOval(side * 4f - 1.8f, if (blink) 0f else -2f, side * 4f + 1.8f, if (blink) 1f else 3f, scene.solid(scene.ground))
                val worried = scene.line(scene.ground, 1.8f)
                drawPath(from(-3.5f, 7f) { quadTo(0f, 7 + 6 * (stood - 0.5f), 3.5f, 7f) }, worried)
            }
        }
    }

    private companion object {
        /** A little under gravity (9.81), which a phone held still never goes past. */
        const val STANDING = 9.3f

        /** From the place of a bar, down to the middle of the rocket, and to the bar. */
        const val AXIS = 64f
        const val TOWER = 158f
        const val LONG = 262f

        /** How long the phone has to stand, in the hard version. */
        const val HOLD = 1.5f
        const val ACCELERATION = 11_000f
        const val PUFF_SECONDS = 0.8f
        const val STARS = 26
        val TREES = listOf(-132f to 0.8f, -94f to 1.15f, -48f to 0.9f)
    }
}
