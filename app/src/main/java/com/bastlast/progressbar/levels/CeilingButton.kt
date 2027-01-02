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
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The screen is a window on a room, where a teddy bear has let go of its balloon: only the end of the string still
 * hangs in sight. The button is the balloon, against the ceiling: raise the phone to see it, then press it. Who
 * already looks up when the level opens finds it on the floor.
 *
 * In the hard version there are three, on one side then on the other.
 */
class CeilingButton : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene74, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How high the back of the phone looks, in degrees from the horizon, now and when the level opened. */
    private val gravity = FloatArray(3)
    private var readings = 0
    private var height = 0f
    private var atFirst: Float? = null

    /** 1 when the button is on the ceiling, -1 on the floor. */
    private var way = 1

    /** How far down the room has slid, and how far a finger drags it. */
    private var slid = 0f
    private var dragged = 0f
    private var from: Float? = null
    private var isSeen = false

    /** How far the string is thrown aside, and how fast; seconds since the balloon burst. */
    private var swing = 0f
    private var swinging = 0f
    private var burst = -1f
    private var popped = 0
    override val fuse = 40
    private val path = Path()

    @VisibleForTesting
    internal val buttonY get() = slid + dragged - way * BUTTON_DEGREES * PER_DEGREE

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    /** Only up and down matter, along an axis across the screen: it is the same however the screen is turned. */
    override fun onSensorChanged(event: SensorEvent) {
        val kept = if (readings++ == 0) 0f else SMOOTHING
        gravity.indices.forEach { gravity[it] = gravity[it] * kept + event.values[it] * (1 - kept) }
        val weight = sqrt(gravity.fold(0f) { sum, side -> sum + side * side }).coerceAtLeast(0.01f)
        height = asin((-gravity[2] / weight).coerceIn(-1f, 1f)) * 180 / PI.toFloat()
        if (readings == SETTLED) {
            atFirst = height
            way = if (height > TOO_HIGH) -1 else 1
        }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (atFirst != null && abs(finger.x - BALLOON_X) < KEY_WIDTH / 2 + 16 && abs(finger.y - buttonY) < KEY_HEIGHT / 2 + 16) {
                pop()
            } else {
                from = finger.y
                // The string slips through the fingers
                if (abs(finger.x - BALLOON_X) < 60) swinging += if (finger.x < BALLOON_X) 190f else -190f
            }
            // It cannot be scrolled: it gives a little, then comes back
            MotionEvent.ACTION_MOVE -> from?.let { dragged = (finger.y - it) * GIVING }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> from = null
        }
    }

    private fun pop() {
        if (burst >= 0) return
        burst = 0f
        popped++
        if (popped < hard(1, HARD_BALLOONS)) filled = popped * FULL / HARD_BALLOONS
    }

    private fun step(seconds: Float) {
        // The next one is on the other side
        if (isHard && popped < HARD_BALLOONS && burst > NEXT_SECONDS) {
            burst = -1f
            // From how the phone is held now: looking down again is enough
            atFirst = height
            way = -way
        }
        val before = atFirst ?: return
        val wasAt = slid
        // However far the phone is raised, the balloon stays in sight. Once it is over, the room comes back, for the bar to be seen to fill
        val isOver = popped == hard(1, HARD_BALLOONS)
        slid = slid.towards(if (isOver) 0f else (height - before).coerceIn(-MOST_DEGREES, MOST_DEGREES) * PER_DEGREE, 14f, seconds)
        if (isOver && burst > BACK_SECONDS) filled = FULL
        swinging += (-swing * 30 - swinging * 2.2f) * seconds + (slid - wasAt) * 0.25f
        swing += swinging * seconds
        if (burst >= 0) burst += seconds
        if (from == null) dragged = dragged.towards(0f, 12f, seconds)
        val moved = (slid + dragged) * scene.unit
        bar.translationY = moved
        // Its entrance moves it too
        if (scene.time > 0.4f) number.translationY = moved
        val isIn = abs(buttonY) < IN_SIGHT
        if (isIn && !isSeen) scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        isSeen = isIn
    }

    private fun Canvas.paint() {
        withTranslation(0f, slid + dragged) {
            furniture()
            surface(1)
            withScale(1f, -1f) { surface(-1) }
            balloon()
            bear()
        }
    }

    /** The ceiling; the floor is the same upside down. The [side] with the balloon has a round of plaster, or a rug, under it. */
    private fun Canvas.surface(side: Int) {
        val edges = scene.edges
        drawRect(edges.left, -FURTHEST, edges.right, -CORNICE, scene.solid(scene.shade(0.1f)))
        for (beam in -4..4) {
            // They spread out as they come over the head
            drawLine(beam * 130f, -CORNICE, beam * 420f, -FURTHEST, scene.line(scene.shade(0.3f), 3f))
        }
        drawLine(edges.left, -CORNICE, edges.right, -CORNICE, scene.line(scene.ink, 5f))
        drawLine(edges.left, -CORNICE + 16, edges.right, -CORNICE + 16, scene.line(scene.shade(0.45f), 3f))
        if (side != way) {
            return
        }
        val y = -BUTTON_DEGREES * PER_DEGREE
        for ((wide, high) in listOf(190f to 104f, 128f to 68f)) {
            drawOval(BALLOON_X - wide, y - high, BALLOON_X + wide, y + high, scene.solid(scene.shade(0.1f)))
            drawOval(BALLOON_X - wide, y - high, BALLOON_X + wide, y + high, scene.line(scene.shade(0.55f), 3f))
        }
    }

    /** The bar is a shelf; under it an armchair, and a plant that grows towards the light. */
    private fun Canvas.furniture() {
        for (x in listOf(-250f, 250f)) {
            drawLine(x, 8f, x, 44f, scene.line(scene.shade(0.3f), 6f))
            drawLine(x, 38f, x + if (x < 0) 26 else -26, 10f, scene.line(scene.shade(0.3f), 6f))
        }
        withTranslation(112f, 0f) {
            drawRoundRect(-82f, 74f, 82f, 236f, 38f, 38f, scene.solid(scene.shade(0.26f)))
            drawLine(0f, 92f, 0f, 160f, scene.line(scene.ground, 3f))
            for (side in listOf(-1, 1)) drawLine(side * 70f, 240f, side * 74f, 258f, scene.line(scene.shade(0.5f), 9f))
            drawRoundRect(-76f, 170f, 76f, 206f, 14f, 14f, scene.solid(scene.fill))
            drawRoundRect(-90f, 204f, 90f, 242f, 12f, 12f, scene.solid(scene.shade(0.34f)))
            for (side in listOf(-1, 1)) {
                drawRoundRect(side * 86f - 25, 138f, side * 86f + 25, 244f, 22f, 22f, scene.solid(scene.ground))
                drawRoundRect(side * 86f - 21, 142f, side * 86f + 21, 242f, 19f, 19f, scene.solid(scene.shade(0.42f)))
            }
        }
        withTranslation(-150f, 0f) {
            for (leaf in LEAVES.indices) {
                val lean = LEAVES[leaf] + sin(scene.time * 1.3f + leaf) * 0.03f
                withRotation(lean * 57.3f, 0f, 200f) {
                    val tall = 104f - abs(LEAVES[leaf]) * 34
                    path.rewind()
                    path.moveTo(0f, 204f)
                    path.quadTo(-19f, 204 - tall * 0.6f, 0f, 204 - tall)
                    path.quadTo(19f, 204 - tall * 0.6f, 0f, 204f)
                    drawPath(path, scene.solid(scene.shade(if (leaf % 2 == 0) 0.45f else 0.34f)))
                    drawLine(0f, 196f, 0f, 214 - tall * 0.9f, scene.line(scene.ground.faded(0.6f), 2f))
                }
            }
            path.rewind()
            path.moveTo(-34f, 196f)
            path.lineTo(34f, 196f)
            path.lineTo(24f, 260f)
            path.lineTo(-24f, 260f)
            path.close()
            drawPath(path, scene.solid(scene.shade(0.62f)))
            drawRoundRect(-38f, 190f, 38f, 206f, 5f, 5f, scene.solid(scene.shade(0.75f)))
        }
    }

    /** With its string, down to just above the bear; from the shelf down to it when it is on the floor. */
    private fun Canvas.balloon() {
        val y = -way * BUTTON_DEGREES * PER_DEGREE
        val sway = swing + sin(scene.time * 1.5f) * 9
        path.rewind()
        path.moveTo(BALLOON_X, y + way * 64)
        if (way > 0) {
            val fallen = if (burst > 0) burst * 420 else 0f
            path.cubicTo(BALLOON_X + 20 + sway * 0.3f, y / 2, BALLOON_X - 22 + sway * 0.6f, y / 3, BALLOON_X + sway, STRING_Y + fallen)
        } else {
            path.cubicTo(BALLOON_X + 24 + sway, y * 0.7f, BALLOON_X - 24 - sway, y * 0.3f, BEAR_X + 30, -30f)
        }
        drawPath(path, scene.line(scene.ink, 3.5f))
        if (burst >= 0) {
            for (shred in 0 until 9) {
                val angle = shred * 0.698f + 0.3f
                val far = 46 + burst * 420
                val x = BALLOON_X + cos(angle) * far
                withRotation(angle * 57.3f + burst * 500, x, y + sin(angle) * far) {
                    drawOval(x - 15 * (1 - burst), y + sin(angle) * far - 6, x + 15 * (1 - burst), y + sin(angle) * far + 6, scene.solid(scene.fill))
                }
            }
            return
        }
        withRotation(sway * 0.25f, BALLOON_X, y - way * 60) {
            withScale(1f, way.toFloat(), 0f, y) {
                path.rewind()
                path.moveTo(BALLOON_X, y + 54)
                path.lineTo(BALLOON_X + 9, y + 68)
                path.lineTo(BALLOON_X - 9, y + 68)
                path.close()
                drawPath(path, scene.solid(scene.fill))
                path.rewind()
                path.moveTo(BALLOON_X, y + 60)
                path.cubicTo(BALLOON_X - 34, y + 44, BALLOON_X - 56, y + 18, BALLOON_X - 56, y - 8)
                path.cubicTo(BALLOON_X - 56, y - 76, BALLOON_X + 56, y - 76, BALLOON_X + 56, y - 8)
                path.cubicTo(BALLOON_X + 56, y + 18, BALLOON_X + 34, y + 44, BALLOON_X, y + 60)
                drawPath(path, scene.solid(scene.fill))
                drawArc(BALLOON_X - 42, y - 46, BALLOON_X + 42, y + 30, 190f, 50f, false, scene.line(scene.onFill.faded(0.45f), 5f))
            }
            drawText("+", BALLOON_X, y + 6, scene.lettering(scene.onFill, 32f))
        }
    }

    /** It sits on the shelf, never takes its eyes off its balloon, and reaches for it now and then. */
    private fun Canvas.bear() = withTranslation(BEAR_X, -8f) {
        val fur = scene.shade(0.72f)
        val edge = scene.ground
        val stretches = if (way > 0) (sin(scene.time * 2.1f).coerceAtLeast(0f)) else 0f
        fun round(x: Float, y: Float, wide: Float, high: Float, colour: Int = fur) {
            drawOval(x - wide - 2.5f, y - high - 2.5f, x + wide + 2.5f, y + high + 2.5f, scene.solid(edge))
            drawOval(x - wide, y - high, x + wide, y + high, scene.solid(colour))
        }
        fun arm(x: Float, y: Float, toX: Float, toY: Float) {
            drawLine(x, y, toX, toY, scene.line(edge, 20f))
            drawLine(x, y, toX, toY, scene.line(fur, 15f))
        }
        round(0f, -25f, 23f, 26f)
        round(0f, -21f, 13f, 15f, scene.shade(0.9f))
        arm(-18f, -38f, -29f, -17f)
        if (way > 0) arm(18f, -40f, 36f + stretches * 2, -62f - stretches * 9) else arm(18f, -38f, 30f, -26f)
        withTranslation(0f, -stretches * 3) {
            for (side in listOf(-1, 1)) round(side * 18f, -89f, 9f, 9f)
            round(0f, -70f, 25f, 22f)
            // Its eyes follow the balloon
            val (farX, farY) = BALLOON_X - BEAR_X to buttonY - slid - dragged + 78
            val far = sqrt(farX * farX + farY * farY)
            val (lookX, lookY) = farX / far to farY / far
            drawOval(lookX * 5 - 11, -64 + lookY * 5 - 8, lookX * 5 + 11, -64 + lookY * 5 + 8, scene.solid(scene.shade(0.95f)))
            drawOval(lookX * 7 - 4, -66 + lookY * 7 - 3, lookX * 7 + 4, -66 + lookY * 7 + 3, scene.solid(scene.ground))
            for (side in listOf(-1, 1)) drawCircle(side * 10 + lookX * 4, -74 + lookY * 5, 2.8f, scene.solid(scene.ground))
        }
        for (side in listOf(-1, 1)) round(side * 17f, -8f, 12f, 9f)
        path.rewind()
        path.moveTo(0f, -47f)
        for ((x, y) in BOW) path.lineTo(x, y)
        path.close()
        drawPath(path, scene.solid(scene.fill))
    }

    internal companion object {
        const val BUTTON_DEGREES = 50
        private const val PER_DEGREE = 9f
        private const val MOST_DEGREES = 50f
        private const val TOO_HIGH = 30f
        private const val HARD_BALLOONS = 3
        private const val NEXT_SECONDS = 0.5f
        private const val BACK_SECONDS = 0.42f
        private const val SMOOTHING = 0.85f
        private const val SETTLED = 10
        private const val GIVING = 0.18f
        private const val IN_SIGHT = 150f
        private const val CORNICE = 260f
        private const val FURTHEST = 1100f
        private const val KEY_WIDTH = 104f
        private const val KEY_HEIGHT = 64f

        /** Where the balloon is, its bear, and the end of its string. */
        private const val BALLOON_X = -186f
        private const val BEAR_X = -244f
        private const val STRING_Y = -84f
        private val LEAVES = listOf(-0.95f, 0.95f, -0.5f, 0.5f, 0f)
        private val BOW = listOf(14f to -54f, 14f to -40f, -14f to -54f, -14f to -40f).let { (a, b, c, d) -> listOf(a, b, 0f to -47f, c, d) }
    }
}
