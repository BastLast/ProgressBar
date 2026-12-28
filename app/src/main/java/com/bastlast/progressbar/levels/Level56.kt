package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

/** The fire burns as long as a finger is down. Let go once the corn stops popping: neither before nor long after. */
class Level56 : Level() {
    private class Popped(var x: Float, val rest: Float, val angle: Float) {
        var y = FLOOR - 8
        var speedX = Random.nextInt(-60, 60).toFloat()
        var speedY = Random.nextInt(-330, -250).toFloat()
        var age = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene56, step = ::step, draw = { paint() }, touch = ::touch) }
    private val corn = mutableListOf<Popped>()
    private var holding = false
    private var heat = 0f
    private var nextPop = 0f

    /** Seconds on the fire since the last one popped, then since everything burnt. */
    private var quiet = 0f
    private var burnt = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onPause() {
        super.onPause()
        holding = false
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> holding = burnt == 0f
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> holding = false
        }
    }

    private fun step(seconds: Float) {
        // It cools down fast: letting go too soon has to be seen
        heat = (heat + if (holding) seconds * 0.5f else -seconds * 1.4f).coerceIn(0f, 1.4f)
        if (heat > POPPING && corn.size < GRAINS && burnt == 0f) {
            nextPop -= seconds
            if (nextPop <= 0) pop()
        }
        for (one in corn) {
            one.age += seconds
            one.speedY += 900 * seconds
            one.y += one.speedY * seconds
            one.x = (one.x + one.speedX * seconds).coerceIn(-92f, 92f)
            if (one.y > one.rest && one.speedY > 0) {
                one.y = one.rest
                one.speedX = 0f
                one.speedY = 0f
            }
        }
        if (burnt > 0) {
            burnt += seconds
            if (burnt > BURNT_SECONDS) startAgain()
        } else if (corn.size == GRAINS) {
            if (holding) quiet += seconds else filled = FULL
            if (quiet > MARGIN_SECONDS) {
                burnt = seconds
                holding = false
                shake()
            }
        }
    }

    private fun pop() {
        val done = corn.size.toFloat() / GRAINS
        // One, then all of them, then one
        nextPop = 0.42f - 0.36f * sin(PI.toFloat() * (done * 1.05f).coerceAtMost(1f))
        corn += Popped(Random.nextInt(-85, 85).toFloat(), FLOOR - 13 - corn.size / 9 * 15 - Random.nextInt(8), Random.nextInt(360).toFloat())
        scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        filled = corn.size * (FULL - 1) / GRAINS
    }

    private fun startAgain() {
        corn.clear()
        heat = 0f
        nextPop = 0f
        quiet = 0f
        burnt = 0f
        filled = 0
    }

    private fun Canvas.paint() {
        // The pan is cut open, to see what is in it
        drawPath(PAN, scene.solid(scene.track))
        for (grain in 0 until SEEDS) {
            if (corn.size * SEEDS < GRAINS * (grain + 0.5f)) seed(grain)
        }
        corn.forEach { popped(it) }
        drawPath(PAN, scene.line(scene.ink, 5f))
        drawLine(122f, PAN_TOP + 10, 262f, PAN_TOP - 6, scene.line(scene.ink, 5f))
        drawLine(168f, PAN_TOP + 4.7f, 262f, PAN_TOP - 6, scene.line(scene.ink, 13f))
        if (heat > 0.02f) {
            for (flame in 0..4) flame((flame - 2) * 42f, flame * 1.7f)
        }
        if (burnt > 0) {
            for (wisp in -1..1) smoke(wisp * 52f, wisp + 1f)
        }
    }

    private fun Canvas.seed(grain: Int) {
        // Those that are hot shiver
        val shiver = if (heat > 0.25f) sin(scene.time * 60 + grain * 2) * heat * 1.5f else 0f
        withTranslation((grain - SEEDS / 2) * 20f + shiver, FLOOR - 9) {
            withRotation(grain * 47f % 50 - 25) {
                drawPath(SEED, scene.solid(scene.fill))
                drawPath(SEED, scene.line(scene.ground, 2f))
            }
        }
    }

    /** Four white lobes around the skin of the grain; burnt, a shrivelled one with a cross in it. */
    private fun Canvas.popped(one: Popped) = withTranslation(one.x, one.y) {
        val size = if (burnt > 0) 0.8f else (one.age * 8 + 0.4f).coerceAtMost(1f)
        withScale(size, size) {
            withRotation(one.angle + if (one.speedY != 0f) one.age * 400 else 0f) {
                for ((x, y) in LOBES) drawCircle(x, y, 9f, scene.line(scene.ground, 5f))
                for ((x, y) in LOBES) drawCircle(x, y, 9f, scene.solid(if (burnt > 0) scene.shade(0.45f) else scene.ink))
                if (burnt > 0) {
                    drawLine(-5f, -5f, 5f, 5f, scene.line(scene.ground, 3f))
                    drawLine(-5f, 5f, 5f, -5f, scene.line(scene.ground, 3f))
                } else {
                    drawArc(-5f, -4f, 5f, 6f, 20f, 140f, false, scene.line(scene.ground, 2.5f))
                }
            }
        }
    }

    private fun Canvas.flame(x: Float, phase: Float) {
        val high = (34 + sin(scene.time * 11 + phase) * 6 + sin(scene.time * 17 + phase * 2) * 3) * heat.coerceAtMost(1f)
        val lean = sin(scene.time * 7 + phase) * 4
        for ((size, colour) in listOf(1f to scene.fill, 0.45f to scene.ground)) {
            drawPath(Path().apply {
                moveTo(x, FIRE)
                cubicTo(x - 15 * size, FIRE - 2, x - 13 * size, FIRE - high * size * 0.5f, x + lean * size, FIRE - high * size)
                cubicTo(x + 13 * size, FIRE - high * size * 0.5f, x + 15 * size, FIRE - 2, x, FIRE)
            }, scene.solid(colour))
        }
    }

    private fun Canvas.smoke(x: Float, phase: Float) {
        val away = burnt * 22
        val opacity = sin(burnt / BURNT_SECONDS * PI.toFloat())
        drawPath(Path().apply {
            moveTo(x, PAN_TOP - 8 - away)
            for (bend in 0..2) {
                val side = if (bend % 2 == 0) 9f else -9f
                rQuadTo(side + sin(burnt * 5 + phase) * 3, -7f, 0f, -14f)
            }
        }, scene.line(scene.shade(0.7f).faded(opacity), 4f))
    }

    private companion object {
        const val GRAINS = 26
        const val SEEDS = 9
        const val POPPING = 0.55f
        const val MARGIN_SECONDS = 1.7f
        const val BURNT_SECONDS = 1.2f
        const val PAN_TOP = 76f
        const val FLOOR = 134f
        const val FIRE = 178f

        val PAN = Path().apply {
            moveTo(-124f, PAN_TOP)
            lineTo(-110f, FLOOR - 10)
            quadTo(-107f, FLOOR, -96f, FLOOR)
            lineTo(96f, FLOOR)
            quadTo(107f, FLOOR, 110f, FLOOR - 10)
            lineTo(124f, PAN_TOP)
        }
        val SEED = Path().apply {
            moveTo(0f, -9f)
            cubicTo(5f, -6f, 9f, 0f, 7f, 5f)
            quadTo(0f, 10f, -7f, 5f)
            cubicTo(-9f, 0f, -5f, -6f, 0f, -9f)
            close()
        }
        val LOBES = listOf(-6f to -5f, 7f to -6f, 7f to 6f, -7f to 6f)
    }
}
