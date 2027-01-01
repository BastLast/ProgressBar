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

/**
 * Put the phone in the dark. The bar is the branch of a tree; the owl that lives there sleeps as long as there is light,
 * and opens its eyes as it goes.
 *
 * HARDCORE: the owl goes out at night, and comes home with the day: the light has to come back.
 */
class InTheDark : SensorLevel(Sensor.TYPE_LIGHT) {
    override val whenLeft = WhenLeft.BURNS

    /** Long: no two phones measure light alike. */
    override val fuse = 90

    /** In the HARDCORE mode: how dark the phone is, in percent, for how long, and whether the owl has gone out. */
    private var night = 0
    private var nightFor = 0f

    /** How long it has been rather dark, for the sensors that see the glow of the screen whatever one does. */
    private var darkFor = 0f

    @VisibleForTesting
    internal var isOut = false
        private set

    private class Leaf(var x: Float, var y: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene6, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The light the darkness is compared with: the first one measured. */
    private var brightest = 0

    /** How dark it is, from 0 to 1, as it is drawn. */
    private var dark = 0f

    /** Seconds the owl sulks, once woken up in broad daylight, and since it flew away. */
    private var sulking = 0f
    private var flown = 0f
    private var shiver = 0f
    private var nudge = 0f
    private val leaves = mutableListOf<Leaf>()

    private val trunk get() = scene.reach * 0.56f
    private val moon get() = -scene.reach * 0.62f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout { bar.translationY = BRANCH * scene.unit }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.values[0].toInt()
        brightest = maxOf(brightest, (now * 1.2).toInt())

        // Someone already in the dark has to see the light first
        night = if (brightest < SOME_LIGHT) 0 else ((1 - now / brightest.toFloat()) / DARK_ENOUGH * FULL).toInt().coerceIn(0, FULL)
        show()
    }

    private fun show() {
        filled = when {
            !isHard && darkFor > PATIENCE_SECONDS -> FULL
            !isHard -> night
            !isOut -> night / 2
            night <= DAY -> FULL
            else -> FULL - night / 2
        }
    }

    override fun onResume() {
        super.onResume()

        // Measured again each time, for a game first opened in the dark
        brightest = 0
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        if (hypot(finger.x - moon, finger.y - MOON) < 62) {
            nudge = 1f
        } else if (abs(finger.x - trunk) < 76) {
            sulking = 1.3f
            shiver = 1f
        } else if (abs(finger.y - BRANCH) < 60) {
            shiver = 1f
            repeat(3) { leaves += Leaf(finger.x + it * 26 - 26, BRANCH - 20 + it % 2 * 12) }
        } else {
            return
        }
        play(Sound.PRESS, 0.7f, 0.5f)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    private fun step(seconds: Float) {
        // In the light it was opened in, a bar is never quite empty
        dark = dark.towards(((night - 17) / 83f).coerceIn(0f, 1f), 9f, seconds)
        sulking = max(0f, sulking - seconds)
        shiver = shiver.towards(0f, 4f, seconds)
        nudge = nudge.towards(0f, 2.4f, seconds)
        nightFor = if (night >= NIGHT) nightFor + seconds else 0f
        darkFor = if (night >= RATHER_DARK) darkFor + seconds else 0f
        if (!isHard && darkFor > PATIENCE_SECONDS && filled < FULL) show()
        if (isHard && nightFor > 1) isOut = true
        // Gone when the night has come, and home again with the day
        flown = if (if (isHard) isOut && filled < FULL else filled == FULL) flown + seconds else 0f
        leaves.removeAll {
            it.age += seconds
            it.y += 46 * seconds
            it.x += sin(it.age * 5) * 60 * seconds
            it.age > LEAF_SECONDS
        }
    }

    private fun Canvas.paint() {
        stars()
        moon()
        tree()
        owl()
        twigs()
        leaves.forEach { withTranslation(it.x, it.y) { withRotation(sin(it.age * 5) * 50) { leaf(min(1f, (LEAF_SECONDS - it.age) * 2)) } } }
        fireflies()
    }

    private fun Canvas.stars() {
        for (star in 0 until STARS) {
            val x = -scene.reach + (star * 137 % 100) / 50f * scene.reach
            val y = -156 + (star * 61 % 100) / 100f * 230
            if (abs(x) < 110 && y < -30 || hypot(x - moon, y - MOON) < 50) continue
            drawCircle(x, y, 1.6f + star % 3 * 0.7f, scene.solid(scene.ink.faded((0.14f + 0.7f * dark) * (0.7f + 0.3f * sin(scene.time * 1.7f + star * 2)))))
        }
    }

    private fun Canvas.moon() = withTranslation(moon, MOON) {
        withRotation(-18 + 10 * sin(scene.time * PI.toFloat() / 2) + 26 * nudge * sin(scene.time * 16)) {
            drawPath(Path().apply {
                addArc(-MOON_SIZE, -MOON_SIZE, MOON_SIZE, MOON_SIZE, 58f, 244f)
                quadTo(-16f, 0f, MOON_SIZE * 0.53f, MOON_SIZE * 0.848f)
                close()
            }, scene.solid(scene.fill))
        }
    }

    private fun Canvas.tree() = withTranslation(trunk, 0f) {
        val (top, low) = scene.edges.top - 6 to scene.edges.bottom + 6
        val bark = scene.shade(0.22f)
        // Another branch, out of reach
        drawPath(from(44f, -66f) { quadTo(110f, -84f, 190f, -130f) }, scene.line(bark, 15f))
        drawPath(from(112f, -88f) { quadTo(134f, -116f, 138f, -150f) }, scene.line(bark, 8f))
        drawPath(from(-46f, top) {
            cubicTo(-58f, -60f, -74f, 20f, -66f, BRANCH - 40)
            quadTo(-62f, BRANCH + 30, -112f, low)
            lineTo(112f, low)
            quadTo(66f, BRANCH + 20, 64f, BRANCH - 40)
            cubicTo(70f, 20f, 54f, -60f, 48f, top)
            close()
        }, scene.solid(bark))
        val line = scene.line(scene.shade(0.38f), 3.5f)
        for ((x, from, to) in BARK) drawPath(from(x, from) { quadTo(x + 7, (from + to) / 2, x - 2, to) }, line)
        drawOval(-54f, HOLE - 60, 54f, HOLE + 60, scene.solid(scene.shade(0.38f)))
        drawOval(-46f, HOLE - 52, 46f, HOLE + 52, scene.solid(scene.ground))
    }

    /** At the bottom of its hole by day, then at its window, and away. */
    private fun Canvas.owl() {
        val awake = if (sulking > 0) 0f else dark
        val x = trunk + sin(shiver * 30) * 3 * shiver
        if (flown > 0) {
            val far = flown / 0.5f
            withTranslation(x - 150 * far * far, HOLE + 6 - 60 * far) {
                val size = 1 + 0.7f * far
                scale(size, size)
                bird(1f, min(1f, flown * 7))
            }
            return
        }
        withClip(Path().apply { addOval(trunk - 46, HOLE - 52, trunk + 46, HOLE + 52, Path.Direction.CW) }) {
            val breath = sin(scene.time * 2) * 1.5f * (1 - dark)
            withTranslation(x, HOLE + 6 + 20 * (1 - dark) + breath + if (sulking > 0) 5 else 0) { bird(awake, 0f) }
        }
    }

    /** With its eyes and its wings more or less open. */
    private fun Canvas.bird(awake: Float, wings: Float) {
        if (wings > 0) for (side in listOf(-1f, 1f)) {
            val flap = sin(scene.time * 34) * 16
            part(scene, from(side * 20, -6f) {
                quadTo(side * 60 * wings, -54 + flap, side * 112 * wings, -30 + flap)
                quadTo(side * 104 * wings, -6 + flap, side * 88 * wings, -4 + flap)
                quadTo(side * 82 * wings, 14 + flap, side * 62 * wings, 10f)
                quadTo(side * 50 * wings, 30f, side * 22, 26f)
                close()
            }, scene.shade(0.45f))
        }
        part(scene, from(-37f, -44f) {
            quadTo(-20f, -32f, 0f, -32f)
            quadTo(20f, -32f, 37f, -44f)
            cubicTo(38f, -20f, 42f, 20f, 30f, 46f)
            quadTo(0f, 64f, -30f, 46f)
            cubicTo(-42f, 20f, -38f, -20f, -37f, -44f)
            close()
        }, scene.shade(0.6f))
        drawOval(-22f, 8f, 22f, 60f, scene.solid(scene.shade(0.85f)))
        for (feather in 0 until 5) {
            val x = (feather % 3 - 1) * 12f + if (feather > 2) 6 else 0
            val y = 24f + feather / 3 * 11
            drawPath(from(x - 4, y) { quadTo(x, y + 6, x + 4, y) }, scene.line(scene.shade(0.45f), 2.6f))
        }
        // By day it opens one eye now and then, hardly
        val peek = if (sulking <= 0 && scene.time % 5.2f > 4.4f) 0.22f else 0f
        eye(-16f, max(awake, peek))
        eye(16f, awake)
        part(scene, through(-5f, 2f, 5f, 2f, 0f, 13f), scene.fill, 3f, 2f)
    }

    private fun Canvas.eye(x: Float, open: Float) = withTranslation(x, -10f) {
        drawCircle(0f, 0f, 18f, scene.solid(scene.ground))
        drawCircle(0f, 0f, 15.5f, scene.solid(if (open > 0.1f) scene.ink else scene.shade(0.75f)))
        if (open <= 0.1f) {
            drawPath(from(-9f, 2f) { quadTo(0f, 9f, 9f, 2f) }, scene.line(scene.ground, 3.2f))
            return@withTranslation
        }
        val lid = -15.5f + 31 * (1 - open)
        withClip(-16f, lid, 16f, 16f) {
            drawCircle(0f, 0f, 12.5f, scene.solid(scene.fill))
            drawCircle(0f, 0f, 5 + 4 * dark, scene.solid(scene.ground))
            drawCircle(3.5f, -3.5f, 2.6f, scene.solid(scene.ink))
        }
        if (open < 0.97f) {
            withClip(-16f, -16f, 16f, lid) { drawCircle(0f, 0f, 15.5f, scene.solid(scene.shade(0.75f))) }
            drawLine(-14f, lid, 14f, lid, scene.line(scene.ground, 3f))
        }
    }

    /** They grow from the bar. */
    private fun Canvas.twigs() {
        for ((index, twig) in TWIGS.withIndex()) {
            val (place, side, long) = twig
            withTranslation(place * scene.reach, BRANCH + side * 5) {
                withRotation(sin(scene.time * 1.3f + index * 1.7f) * 3 + sin(scene.time * 40) * 7 * shiver) {
                    drawPath(from(0f, 0f) { quadTo(4f, side * long * 0.5f, 14f, side * long) }, scene.line(scene.track, 6f))
                    for ((along, lean) in listOf(0.5f to 60f, 0.75f to -70f, 1f to 8f)) {
                        withTranslation(14 * along * along, side * long * along) { withRotation(lean + if (side > 0) 180 else 0) { leaf(1f) } }
                    }
                }
            }
        }
    }

    private fun Canvas.leaf(seen: Float) = drawPath(from(0f, 0f) {
        quadTo(-11f, -12f, 0f, -26f)
        quadTo(11f, -12f, 0f, 0f)
    }, scene.solid(scene.shade(0.38f).faded(seen)))

    /** One more each time it gets darker. */
    private fun Canvas.fireflies() {
        for (fly in 0 until FLIES) {
            val lit = ((dark - fly * 0.1f) * 5).coerceIn(0f, 1f) * (0.6f + 0.4f * sin(scene.time * 3 + fly * 2))
            if (lit < 0.02f) continue
            val x = (-0.85f + fly * 0.19f) * scene.reach + sin(scene.time * 0.7f + fly * 2.3f) * 34
            val y = 54 + (fly * 53 % 70) - 30 + sin(scene.time * 1.1f + fly * 1.3f) * 20
            drawCircle(x, y, 12f, scene.solid(scene.fill.faded(0.22f * lit)))
            drawCircle(x, y, 4f, scene.solid(scene.fill.faded(lit)))
        }
    }

    private companion object {
        /** From how dark it is night, and under what it is day again, in the HARDCORE mode. */
        const val NIGHT = 75
        const val DAY = 30
/** Many sensors never come down to nothing: that much of the light gone is the dark. */
        const val DARK_ENOUGH = 0.85f

        /** In percent: a hand that stays there has done what it could. */
        const val RATHER_DARK = 75
        const val PATIENCE_SECONDS = 1.5f
        const val SOME_LIGHT = 4

        /** From the place of a bar, down to the branch, the middle of the hole, and the moon above it. */
        const val BRANCH = 140f
        const val HOLE = 44f
        const val MOON = -84f
        const val MOON_SIZE = 42f
        const val STARS = 32
        const val FLIES = 7
        const val LEAF_SECONDS = 1.6f

        /** Lines of the bark: where, from and to. */
        val BARK = listOf(Triple(-22f, -160f, -70f), Triple(18f, -130f, -40f), Triple(-44f, 120f, 190f), Triple(0f, 122f, 176f), Triple(36f, 128f, 210f))

        /** Twigs: where along half of the bar, upwards or not, and how long. */
        val TWIGS = listOf(Triple(-0.93f, -1, 44f), Triple(-0.7f, 1, 34f), Triple(-0.4f, -1, 32f), Triple(-0.08f, 1, 40f), Triple(0.14f, -1, 42f), Triple(0.88f, -1, 38f))
    }
}
