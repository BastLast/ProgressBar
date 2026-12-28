package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.graphics.withTranslation
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Water and a stone, each on its pin, above a floor that slopes down to the bar but has a hole in it. Pull the pin of
 * the stone first: it plugs the hole.
 */
class Level78 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene78, step = ::step, draw = { paint() }, touch = ::touch) }

    private var waterFree = false
    private var stoneFree = false

    /** How far each pin is out, from 0 to 1. */
    private var waterPin = 0f
    private var stonePin = 0f
    private var stoneY = STONE_Y
    private var stoneSpeed = 0f

    /** How far the head and the tail of the water have run, and how much is left above. */
    private var head = 0f
    private var tail = 0f
    private var tank = 1f

    /** Whether the hole was plugged when the water was let go. */
    private var plugged = false
    private val course by lazy { PathMeasure(Path().apply {
        moveTo(-10f, WATER_PIN)
        lineTo(-10f, -165f)
        quadTo(-22f, -146f, -70f, floor(-70f) - 9)
        lineTo(-292f, floor(-292f) - 9)
        quadTo(-318f, floor(-292f) - 2, -322f, 0f)
    }, false) }
    private val drain by lazy { PathMeasure(Path().apply {
        moveTo(-10f, WATER_PIN)
        // Around the stone, still on its pin
        cubicTo(-10f, -225f, 54f, -240f, 54f, -190f)
        cubicTo(54f, -130f, -10f, -130f, -10f, -80f)
        lineTo(-10f, -62f)
        quadTo(-10f, -42f, 14f, -42f)
        lineTo(scene.edges.right + 20, -42f)
    }, false) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val dp = resources.displayMetrics.density
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            topToTop = UNSET
            bottomMargin = (52 * dp).toInt()
        }
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = UNSET
            verticalBias = 0.08f
        }
        scene
    }

    /** The height of the sloping floor. */
    private fun floor(x: Float) = -112 + (WALL_RIGHT - x) * 0.22f

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN || waterFree || abs(finger.x - RING_X) > GRIP_X) {
            return
        }
        if (abs(finger.y - WATER_PIN) < GRIP_Y) {
            waterFree = true
            plugged = stoneFree
        } else if (abs(finger.y - STONE_PIN) < GRIP_Y) {
            stoneFree = true
        }
    }

    private fun step(seconds: Float) {
        waterPin = waterPin.towards(if (waterFree) 1f else 0f, 12f, seconds)
        stonePin = stonePin.towards(if (stoneFree) 1f else 0f, 12f, seconds)
        if (stoneFree && stoneY < PLUG_Y) {
            stoneSpeed += 1_500 * seconds
            stoneY += stoneSpeed * seconds
            if (stoneY >= PLUG_Y) {
                stoneY = PLUG_Y
                // One small bounce
                if (stoneSpeed > 200) {
                    stoneSpeed *= -0.2f
                    stoneY -= 1
                }
            }
        }
        if (waterFree) {
            run(seconds)
        } else {
            tank = min(1f, tank + seconds * 2.5f)
        }
    }

    private fun run(seconds: Float) {
        val way = if (plugged) course else drain
        head = min(way.length, head + SPEED * seconds)
        tank = max(0f, tank - seconds / EMPTYING_SECONDS)
        if (tank == 0f) tail += SPEED * seconds
        val isOver = tail >= way.length
        if (plugged && head == way.length) {
            // The bar rises with what reaches it, however much is still on its way
            val before = way.length / SPEED - 0.05f
            val poured = (1 - tank) * EMPTYING_SECONDS + tail / SPEED - before
            filled = if (isOver) FULL else (poured / EMPTYING_SECONDS * FULL).toInt().coerceIn(0, FULL - 1)
        }
        if (!plugged && isOver) {
            shake()
            waterFree = false
            head = 0f
            tail = 0f
        }
    }

    private fun Canvas.paint() {
        water()
        stone()
        walls()
        pin(WATER_PIN, waterPin)
        pin(STONE_PIN, stonePin)
    }

    private fun Canvas.water() {
        if (tank > 0) {
            val top = WATER_PIN - 8 - 56 * tank
            val surface = Path().apply {
                moveTo(WALL_LEFT, WATER_PIN)
                lineTo(WALL_LEFT, top)
                for (i in 0..8) {
                    val x = WALL_LEFT + (WALL_RIGHT - WALL_LEFT) * i / 8
                    lineTo(x, top + sin(scene.time * 3 + i * 1.1f) * 3)
                }
                lineTo(WALL_RIGHT, WATER_PIN)
                close()
            }
            drawPath(surface, scene.solid(scene.fill))
        }
        if (head > tail) {
            val stream = Path()
            (if (plugged) course else drain).getSegment(tail, head, stream, true)
            drawPath(stream, scene.line(scene.fill, 16f + sin(scene.time * 30) * 1.5f))
        }
    }

    private fun Canvas.stone() = withTranslation(-10f, stoneY) {
        val shape = Path().apply {
            moveTo(-40f, 12f)
            lineTo(-45f, -8f)
            lineTo(-26f, -29f)
            lineTo(8f, -32f)
            lineTo(37f, -20f)
            lineTo(45f, 6f)
            lineTo(30f, 28f)
            lineTo(-22f, 30f)
            close()
        }
        drawPath(shape, scene.line(scene.ground, 12f))
        drawPath(shape, scene.solid(scene.shade(0.5f)))
        drawPath(shape, scene.line(scene.shade(0.5f), 5f))
        val edges = Path().apply {
            moveTo(-24f, -27f)
            lineTo(-12f, -6f)
            lineTo(10f, -2f)
            lineTo(36f, -18f)
            moveTo(-12f, -6f)
            lineTo(-20f, 28f)
        }
        drawPath(edges, scene.line(scene.shade(0.25f), 3f))
    }

    private fun Canvas.walls() {
        val wall = scene.shade(0.62f)
        val lines = Path().apply {
            // The well, open below on the left
            moveTo(WALL_LEFT, scene.edges.top)
            lineTo(WALL_LEFT, -138f)
            lineTo(-250f, -104f)
            moveTo(WALL_RIGHT, scene.edges.top)
            lineTo(WALL_RIGHT, floor(WALL_RIGHT))
            // The floor on each side of the hole, then the sewer
            lineTo(HOLE_RIGHT, floor(HOLE_RIGHT))
            lineTo(HOLE_RIGHT, -60f)
            lineTo(scene.edges.right, -60f)
            moveTo(-300f, floor(-300f))
            lineTo(HOLE_LEFT, floor(HOLE_LEFT))
            lineTo(HOLE_LEFT, -24f)
            lineTo(scene.edges.right, -24f)
        }
        drawPath(lines, scene.line(wall, 5f))
        // Its grate
        drawLine(HOLE_LEFT, -60f, HOLE_RIGHT, -60f, scene.line(wall, 4f))
        for (i in 1..4) {
            val x = HOLE_LEFT + (HOLE_RIGHT - HOLE_LEFT) * i / 5
            drawLine(x, -66f, x, -54f, scene.line(wall, 4f))
        }
    }

    /** Its ring stands out of the well on the left, away from the clues. */
    private fun Canvas.pin(y: Float, out: Float) {
        if (out > 0.98f) {
            return
        }
        withTranslation(-out * 260, y) {
            for ((colour, more) in listOf(scene.ground to 8f, scene.ink to 0f)) {
                drawLine(RING_X + 20, 0f, WALL_RIGHT + 12, 0f, scene.line(colour.faded(1 - out), 11 + more))
                drawCircle(RING_X, 0f, 20f, scene.line(colour.faded(1 - out), 7 + more))
            }
        }
    }

    private companion object {
        const val WALL_LEFT = -90f
        const val WALL_RIGHT = 70f
        const val WATER_PIN = -262f
        const val STONE_PIN = -152f
        const val STONE_Y = -194f
        const val PLUG_Y = -112f
        const val HOLE_LEFT = -46f
        const val HOLE_RIGHT = 26f
        const val RING_X = -132f
        const val GRIP_X = 62f
        const val GRIP_Y = 52f
        const val SPEED = 800f
        const val EMPTYING_SECONDS = 0.9f
    }
}
