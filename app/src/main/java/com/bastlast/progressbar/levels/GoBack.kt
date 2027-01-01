package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.activity.addCallback
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.sin

/**
 * Go back, which nobody dares to do for fear of leaving: the bar is a road that ends at a wall, and a car has its
 * nose against it. Forwards it only bumps; each time one goes back, so does the car.
 */
class GoBack : Level() {
    private class Puff(val x: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene33, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How far the nose of the car is from the wall, and how fast it goes. */
    private var place = 0f
    private var pace = 0f

    /** Seconds since it last bumped into the wall, or hooted. */
    private var bumped = 0f
    private var hooted = 9f
    private val puffs = mutableListOf<Puff>()
    private var nextPuff = 0f
    private val path = Path()

    private val wall get() = -scene.reach + 6
    private val room get() = scene.reach * 2 - 6 - LONG - 6

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Finding the way back is the level
        findViewById<View>(R.id.back).isVisible = false
        scene.doOnLayout { bar.translationY = ROAD * scene.unit }
        onBackPressedDispatcher.addCallback(this) { filled += STEP }
    }

    private fun touch(action: Int, @Suppress("UNUSED_PARAMETER") finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN) {
            hooted = 0f
            bumped = EVERY
        }
    }

    private fun step(seconds: Float) {
        val before = place
        val goal = if (filled == FULL) room + 320 else room * filled / FULL
        place = place.towards(goal, if (filled == FULL) 5f else 7f, seconds)
        pace = (place - before) / seconds.coerceAtLeast(0.001f)
        hooted += seconds
        bumped += seconds
        if (bumped > EVERY + LUNGE) bumped = 0f
        nextPuff -= seconds
        if (nextPuff < 0) {
            nextPuff = if (abs(pace) > 20) 0.07f else 0.34f
            puffs += Puff(wall + place + LONG + 4)
        }
        puffs.forEach { it.age += seconds }
        puffs.removeAll { it.age > PUFF_SECONDS }
    }

    /** It takes a run of a few steps at the wall, then is thrown back by it. */
    private val lunge: Float
        get() = when {
            abs(pace) > 20 -> 0f
            bumped > EVERY -> -7 * sin((bumped - EVERY) / LUNGE * PI.toFloat() / 2)
            else -> -7 * exp(-9 * bumped) * cos(bumped * 24)
        }

    private fun Canvas.paint() {
        hills()
        dashes()
        wall()
        sign()
        puffs.forEach {
            val gone = it.age / PUFF_SECONDS
            drawCircle(it.x + gone * 26, ROAD - 21 - gone * 16, 4 + gone * 8, scene.solid(scene.ink.faded(0.4f * (1 - gone))))
        }
        withTranslation(wall + place + 7 + lunge, ROAD - 8) { car() }
    }

    private fun Canvas.hills() {
        val colour = scene.solid(scene.shade(0.1f))
        for ((x, wide, high) in HILLS) {
            path.rewind()
            path.moveTo(x - wide, ROAD - 8)
            path.cubicTo(x - wide * 0.4f, ROAD - 8 - high * 1.3f, x + wide * 0.4f, ROAD - 8 - high * 1.3f, x + wide, ROAD - 8)
            drawPath(path, colour)
        }
    }

    private fun Canvas.dashes() {
        val gap = scene.reach / 8
        for (dash in 0 until 16) {
            val x = -scene.reach + (dash + 0.5f) * gap
            drawLine(x - gap / 4, ROAD, x + gap / 4, ROAD, scene.line(scene.ground.faded(0.7f), 2.6f))
        }
    }

    /** Bricks, from the side of the screen to the end of the road. */
    private fun Canvas.wall() {
        val left = scene.edges.left - 20
        drawRect(left, TOP, wall, ROAD + 8, scene.solid(scene.ground))
        drawRect(left, TOP + 3, wall - 2, ROAD + 8, scene.solid(scene.shade(0.3f)))
        val lines = scene.line(scene.ground, 3f)
        val rows = 7
        val high = (ROAD + 8 - TOP) / rows
        for (row in 0 until rows) {
            val y = TOP + row * high
            if (row > 0) drawLine(left, y, wall, y, lines)
            var x = wall - if (row % 2 == 0) 46f else 23f
            while (x > left) {
                drawLine(x, y + 2, x, y + high, lines)
                x -= 46
            }
        }
        drawRoundRect(left, TOP - 7, wall + 5, TOP + 4, 4f, 4f, scene.solid(scene.shade(0.5f)))
    }

    /** The arrow everyone knows, on a road sign. */
    private fun Canvas.sign() = withTranslation(scene.reach * SIGN, 0f) {
        drawLine(0f, 20f, 0f, ROAD - 10, scene.line(scene.shade(0.45f), 7f))
        drawRoundRect(-44f, -38f, 44f, 50f, 18f, 18f, scene.solid(scene.fill))
        drawRoundRect(-38f, -32f, 38f, 44f, 13f, 13f, scene.line(scene.onFill, 3f))
        withTranslation(-abs(sin(scene.time * 2.2f)) * 5, 6f) {
            path.rewind()
            path.moveTo(-18f, -8f)
            path.lineTo(9f, -8f)
            path.cubicTo(28f, -8f, 28f, 20f, 9f, 20f)
            path.lineTo(-4f, 20f)
            path.moveTo(-7f, -20f)
            path.lineTo(-19f, -8f)
            path.lineTo(-7f, 4f)
            drawPath(path, scene.line(scene.onFill, 7.5f))
        }
    }

    /** From its nose, on the left, to its tail; 0 is the ground. */
    private fun Canvas.car() {
        val isBack = pace > 20
        if (isBack) {
            path.rewind()
            path.moveTo(LONG - 4, -34f)
            path.lineTo(LONG + 74, -52f)
            path.lineTo(LONG + 74, 0f)
            path.close()
            drawPath(path, scene.solid(scene.ink.faded(0.22f)))
        }
        withTranslation(0f, if (isBack) 0f else sin(scene.time * 38) * 0.7f) {
            path.rewind()
            path.moveTo(6f, -14f)
            path.cubicTo(-2f, -44f, 10f, -48f, 40f, -51f)
            path.cubicTo(56f, -82f, 62f, -86f, 84f, -86f)
            path.lineTo(106f, -86f)
            path.cubicTo(126f, -86f, 134f, -70f, 142f, -51f)
            path.cubicTo(156f, -49f, 156f, -30f, LONG - 4, -14f)
            path.close()
            drawPath(path, scene.line(scene.ground, 9f))
            drawPath(path, scene.solid(scene.fill))
            // Its windows, and who drives: eyes on the wall, or over the shoulder
            path.rewind()
            path.moveTo(53f, -51f)
            path.cubicTo(62f, -74f, 66f, -77f, 82f, -77f)
            path.lineTo(88f, -77f)
            path.lineTo(88f, -51f)
            path.close()
            path.moveTo(96f, -77f)
            path.lineTo(106f, -77f)
            path.cubicTo(118f, -77f, 124f, -66f, 130f, -51f)
            path.lineTo(96f, -51f)
            path.close()
            drawPath(path, scene.solid(scene.ground))
            drawCircle(76f, -59f, 9f, scene.solid(scene.ink))
            drawRect(66f, -51f, 88f, -48f, scene.solid(scene.fill))
            val eye = if (isBack) 80f else 71f
            drawCircle(eye, -61f, 1.9f, scene.solid(scene.ground))
            drawLine(96f, -40f, 104f, -40f, scene.line(scene.ground, 3f))
            drawLine(3f, -21f, 18f, -21f, scene.line(scene.shade(0.7f), 6f))
            drawLine(LONG - 15, -21f, LONG - 1, -21f, scene.line(scene.shade(0.7f), 6f))
            drawCircle(11f, -36f, 5f, scene.solid(if (hooted < 0.5f) scene.ink else scene.onFill))
            drawRoundRect(LONG - 13, -43f, LONG - 5, -31f, 3f, 3f, scene.solid(if (isBack) scene.ink else scene.onFill))
        }
        for (x in listOf(37f, 117f)) wheel(x)
        // It hoots at the wall
        if (hooted < HOOT_SECONDS) for (ring in 0..2) {
            val far = 16f + ring * 12
            drawArc(-4 - far, -58 - far, -4 + far, -58 + far, 195f, 62f, false, scene.line(scene.ink.faded((1 - hooted / HOOT_SECONDS) * (1 - ring * 0.25f)), 4f))
        }
    }

    private fun Canvas.wheel(x: Float) {
        drawCircle(x, -15f, 19f, scene.solid(scene.ground))
        drawCircle(x, -15f, 15f, scene.solid(scene.shade(0.5f)))
        drawCircle(x, -15f, 7.5f, scene.solid(scene.ink))
        val turned = (place + lunge) / 15
        for (spoke in 0..1) {
            val angle = turned + spoke * PI.toFloat() / 2
            drawLine(x - 11 * cos(angle), -15 - 11 * sin(angle), x + 11 * cos(angle), -15 + 11 * sin(angle), scene.line(scene.ground, 2f))
        }
    }

    private companion object {
        const val ROAD = 140f
        const val TOP = -20f
        const val LONG = 154f
        const val SIGN = 0.52f

        /** Three times: once to find out, twice to be sure. */
        const val STEP = 34

        /** Seconds between two runs at the wall, and how long one lasts. */
        const val EVERY = 1.9f
        const val LUNGE = 0.16f
        const val HOOT_SECONDS = 0.55f
        const val PUFF_SECONDS = 1f

        /** Where the top of each is, how far it spreads, and its height. */
        val HILLS = listOf(Triple(-170f, 190f, 96f), Triple(120f, 240f, 118f), Triple(350f, 170f, 74f))
    }
}
