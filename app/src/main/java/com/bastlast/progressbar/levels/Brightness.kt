package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.provider.Settings
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * Turn the brightness of the screen well up; who already has it high first turns it down. Nobody can be asked for the
 * highest value Android knows: with their slider at its end, some phones only tell 100 out of 255, the rest being kept
 * for the sun, and the brighter the sun they are made for, the less they tell: about 64 on a Pixel 11 Pro. What
 * counts is how much brighter it is than at its dimmest since the level opened.
 *
 * The bar is the horizon, from behind which the sun rises as the screen gets brighter.
 */
class Brightness : Level() {
    override val whenLeft = WhenLeft.BURNS

    /** Nothing harder: each phone has its own range, and light that changes by itself. */
    override val fuse = 90

    private class Star(val x: Float, val y: Float, val size: Float, val seed: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene16, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var dimmest = Int.MAX_VALUE

    /** From 0, the night, to 1, the day. */
    private var day = 0f

    /** How much the sun has just been poked, the boat rocked, and where the water was touched. */
    private var shy = 0f
    private var rock = 0f
    private var ripple = 1f
    private val ripplesFrom = PointF()
    private val shape = Path()

    private val horizon get() = -scene.dp(8)
    private val sunX get() = -scene.reach * (0.66f - 0.14f * day)
    private val sunY get() = 46 - 156 * day + shy * 34

    private val stars by lazy {
        val dice = Random(16)
        List(46) { Star((dice.nextFloat() * 2 - 1) * scene.edges.right, scene.edges.top + 8 + dice.nextFloat() * 120, 0.8f + dice.nextFloat() * 1.5f, dice.nextFloat() * 6) }
            .filter { abs(it.x) > 84 }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        every(100) {
            val brightness = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS, 0)
            dimmest = min(dimmest, brightness)
            val goal = min((dimmest * BRIGHTER).toInt().coerceIn(BRIGHT, HIGHEST), max(dimmest, 1) * FAR_BRIGHTER)
            // At its highest from the start, there is nothing to turn up yet
            filled = if (brightness >= goal && dimmest < goal) FULL else (brightness * FULL / goal).coerceAtMost(FULL - 1)
        }
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        when {
            hypot(finger.x - sunX, finger.y - sunY) < 62 -> shy = 1f
            finger.y > 12 -> {
                ripple = 0f
                ripplesFrom.set(finger.x, finger.y)
                rock = max(rock, exp(-hypot(finger.x - boatX, finger.y - boatY) / 120))
            }
        }
    }

    private val boatX get() = scene.reach * 0.5f + sin(scene.time * 0.3f) * 14
    private val boatY get() = scene.edges.bottom * 0.56f

    private fun step(seconds: Float) {
        // When it is won, it jumps to its highest
        day = day.towards(filled / FULL.toFloat(), if (filled == FULL) 9f else 4f, seconds)
        shy *= exp(-3 * seconds)
        rock *= exp(-1.2f * seconds)
        ripple = min(1f, ripple + seconds * 0.9f)
    }

    private fun Canvas.paint() {
        sky()
        land()
        water()
        boat()
        birds()
    }

    private fun Canvas.sky() {
        save()
        clipRect(scene.edges.left, scene.edges.top, scene.edges.right, horizon)
        for (star in stars) {
            val seen = (1.15f - day * 1.3f - star.seed * 0.04f) * (0.65f + 0.35f * sin(scene.time * 2.2f + star.seed * 3))
            if (seen > 0) drawCircle(star.x, star.y, star.size, scene.solid(scene.ink.faded(seen)))
        }
        // The moon goes down on the other side
        val (moonX, moonY) = scene.reach * 0.31f to -132 + 170 * day * day
        drawCircle(moonX, moonY, 17f, scene.solid(scene.shade(0.8f)))
        drawCircle(moonX + 8, moonY - 5, 15f, scene.solid(scene.ground))
        for (halo in 3 downTo 1) drawCircle(sunX, sunY, 34 + halo * (12 + 16 * day), scene.solid(scene.fill.faded(0.1f)))
        withTranslation(sunX, sunY) {
            val size = 1 - 0.18f * shy
            scale(size, size)
            drawCircle(0f, 0f, 31f, scene.solid(scene.fill))
            for (ray in 0 until RAYS) withRotation(ray * 360f / RAYS + scene.time * 14) {
                val long = 8 + 9 * day + 2.5f * sin(scene.time * 3 + ray * 2)
                drawLine(0f, -40f, 0f, -40 - long, scene.line(scene.fill, 5.5f))
            }
        }
        restore()
    }

    /** Lit by less and less lamps, and standing on the bar. */
    private fun Canvas.land() {
        val (far, low) = scene.reach to horizon + 1
        withTranslation(0f, low) {
            mountain(far * 0.5f, 78f, 0.17f)
            mountain(far * 0.8f, 61f, 0.24f)
            mountain(far * 0.3f, 44f, 0.24f)
            // Where the sun comes from
            shape.rewind()
            shape.moveTo(-far + 8, 0f)
            shape.cubicTo(-far * 0.86f, -46f, -far * 0.68f, -40f, -far * 0.56f, -24f)
            shape.cubicTo(-far * 0.46f, -12f, -far * 0.34f, -24f, -far * 0.2f, 0f)
            shape.close()
            drawPath(shape, scene.solid(scene.shade(0.26f)))
            for (tree in 0 until 4) pine(far * (0.56f + 0.085f * tree), 20f + 7 * (tree * 5 % 3))
            house(-far * 0.77f)
        }
    }

    private fun Canvas.mountain(x: Float, high: Float, shade: Float) {
        shape.rewind()
        shape.moveTo(x - high * 1.15f, 0f)
        shape.lineTo(x - high * 0.32f, -high * 0.72f)
        shape.lineTo(x - high * 0.16f, -high * 0.64f)
        shape.lineTo(x + high * 0.1f, -high)
        shape.lineTo(x + high * 1.1f, 0f)
        shape.close()
        drawPath(shape, scene.solid(scene.shade(shade)))
        if (high < 60) return
        // Its snow
        shape.rewind()
        shape.moveTo(x + high * 0.1f, -high)
        shape.lineTo(x - high * 0.065f, -high * 0.77f)
        shape.lineTo(x + high * 0.04f, -high * 0.8f)
        shape.lineTo(x + high * 0.13f, -high * 0.7f)
        shape.lineTo(x + high * 0.2f, -high * 0.79f)
        shape.lineTo(x + high * 0.33f, -high * 0.77f)
        shape.close()
        drawPath(shape, scene.solid(scene.shade(0.42f + 0.4f * day)))
    }

    private fun Canvas.pine(x: Float, high: Float) {
        for (floor in 0..2) {
            val (wide, base) = high * (0.36f - floor * 0.08f) to -high * (0.18f + floor * 0.25f)
            shape.rewind()
            shape.moveTo(x - wide, base)
            shape.lineTo(x, base - high * 0.44f)
            shape.lineTo(x + wide, base)
            shape.close()
            drawPath(shape, scene.solid(scene.shade(0.42f)))
        }
        drawLine(x, -1f, x, -high * 0.2f, scene.line(scene.shade(0.42f), 3f))
    }

    private fun Canvas.house(x: Float) = withTranslation(x, -33f) {
        drawRect(7f, -26f, 12f, -12f, scene.solid(scene.shade(0.6f)))
        drawRect(-15f, -14f, 15f, 10f, scene.solid(scene.shade(0.6f)))
        shape.rewind()
        shape.moveTo(-20f, -13f)
        shape.lineTo(0f, -29f)
        shape.lineTo(20f, -13f)
        shape.close()
        drawPath(shape, scene.solid(scene.shade(0.8f)))
        // Somebody puts the light out once it is day
        drawRect(-9f, -8f, -1f, 1f, scene.solid(if (day < 0.8f) scene.fill else scene.shade(0.3f)))
        drawRect(4f, -7f, 11f, 10f, scene.solid(scene.shade(0.3f)))
    }

    private fun Canvas.water() {
        val low = scene.edges.bottom
        for (wave in 0 until 26) {
            val y = 30 + (wave * 53 % 190) / 190f * (low - 46)
            val x = (wave * 137 % 860) / 860f * 2 * scene.edges.right - scene.edges.right + sin(scene.time * 0.7f + wave) * 9
            val long = 8 + y * 0.1f
            drawLine(x - long, y, x + long, y, scene.line(scene.shade(0.2f + 0.14f * day), 3f))
        }
        // The path of light of the sun
        val seen = ((horizon + 26 - sunY) / 60).coerceIn(0f, 1f)
        for (strip in 0 until STRIPS) {
            val deep = strip / STRIPS.toFloat()
            val y = 25 + deep * (low - 34)
            val wide = (36 - 20 * deep + 9 * sin(scene.time * 2.1f + strip * 1.9f)) * (0.5f + 0.5f * day)
            val x = sunX + sin(scene.time * 1.4f + strip * 2.3f) * 7 * (0.4f + deep)
            drawLine(x - wide, y, x + wide, y, scene.line(scene.fill.faded(seen * (1 - 0.65f * deep)), 7f))
        }
        if (ripple < 1) for (ring in 1..2) {
            val wide = ripple * 48 * ring
            drawOval(ripplesFrom.x - wide, ripplesFrom.y - wide * 0.3f, ripplesFrom.x + wide, ripplesFrom.y + wide * 0.3f, scene.line(scene.ink.faded(0.6f * (1 - ripple)), 3f))
        }
    }

    private fun Canvas.boat() = withTranslation(boatX, boatY + sin(scene.time * 1.5f) * 2) {
        rotate(sin(scene.time * 1.1f) * 3 + sin(scene.time * 6) * 13 * rock)
        drawLine(0f, 0f, 0f, -66f, scene.line(scene.shade(0.7f), 3.5f))
        shape.rewind()
        shape.moveTo(5f, -62f)
        shape.quadTo(34f, -34f, 38f, -9f)
        shape.lineTo(5f, -9f)
        shape.close()
        drawPath(shape, scene.solid(scene.ink))
        shape.rewind()
        shape.moveTo(-5f, -52f)
        shape.quadTo(-22f, -30f, -26f, -9f)
        shape.lineTo(-5f, -9f)
        shape.close()
        drawPath(shape, scene.solid(scene.shade(0.65f)))
        shape.rewind()
        shape.moveTo(-34f, 0f)
        shape.lineTo(42f, 0f)
        shape.quadTo(34f, 17f, 20f, 17f)
        shape.lineTo(-20f, 17f)
        shape.quadTo(-30f, 15f, -34f, 0f)
        shape.close()
        drawPath(shape, scene.solid(scene.fill))
        rotate(-sin(scene.time * 1.1f) * 3)
        drawLine(-40f, 19f, 46f, 19f, scene.line(scene.ground, 6f))
        drawLine(-30f, 25f, 36f, 25f, scene.line(scene.shade(0.3f), 3f))
    }

    /** They only fly by day. */
    private fun Canvas.birds() {
        val seen = ((day - 0.55f) * 4).coerceIn(0f, 1f)
        if (seen == 0f) return
        for (bird in 0 until 3) {
            val x = -scene.reach * (0.92f - 0.11f * bird) + sin(scene.time * 0.5f + bird) * 12
            val y = -118 + 13 * (bird % 2) - 8 * bird + sin(scene.time * 1.3f + bird) * 4
            val flap = sin(scene.time * 9 + bird * 2) * 5
            shape.rewind()
            shape.moveTo(x - 11, y - 3 - flap)
            shape.quadTo(x - 5, y - 6, x, y)
            shape.quadTo(x + 5, y - 6, x + 11, y - 3 - flap)
            drawPath(shape, scene.line(scene.ink.faded(seen), 3f))
        }
    }

    private companion object {
        const val BRIGHTER = 1.5f

        /** Who starts in the dark has to go past this, which is beyond the middle of the slider. */
        const val BRIGHT = 30

        /** That much brighter is enough, whatever the phone tells: from one end of the slider to the other always wins. */
        const val FAR_BRIGHTER = 10
        const val HIGHEST = 250

        const val RAYS = 12
        const val STRIPS = 8
    }
}
