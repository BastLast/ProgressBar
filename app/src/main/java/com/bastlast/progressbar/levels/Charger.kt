package com.bastlast.progressbar.levels

import android.content.Intent
import android.content.IntentFilter
import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.BatteryManager
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.sin
import kotlin.random.Random

/**
 * Plug the phone in, then unplug it. The bar is a battery, at the end of the cable of a plug that is looking for its
 * socket. Once in, it only fills a half: the plug pulls to get out, and the other half waits.
 */
class Charger : Level() {
    override val whenLeft = WhenLeft.BURNS

    /** A charger, with its cable. */
    override val needsAnObject = true

    /** Nothing harder there: a charger is told late, and is no toy. Only the time to fetch one. */
    override val fuse = 120

    private class Spark(var x: Float, var y: Float, val speedX: Float, var speedY: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene14, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var isIn = false

    /** From 0, out of the socket, to 1, in it; and how far a finger pulls the plug. */
    private var inside = 0f
    private var pulled = 0f
    private var held: Float? = null
    private val sparks = mutableListOf<Spark>()
    private var current = 0f

    private val middle get() = scene.edges.bottom / 2 + 4
    private val face get() = scene.reach * 0.42f
    private val shape = Path()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        every(100) {
            if (isPlugged()) {
                filled = HALF
            } else if (filled == HALF) {
                filled = FULL
            }
        }
    }

    private fun isPlugged(): Boolean =
        (registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) > 0

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (finger.x in front - 130..front + 50 && finger.y in middle - 60..middle + 60) held = finger.x - pulled
            MotionEvent.ACTION_MOVE -> held?.let {
                // It follows the finger less and less: this is not the one to plug in
                val far = finger.x - it
                pulled = if (far > 0) 26 * (1 - exp(-far / 40)) else -60 * (1 - exp(far / 90))
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> held = null
        }
    }

    /** Where the front of the plug is. */
    private val front: Float
        get() {
            val search = 9 - 9 * cos(scene.time * 4.5f)
            // Two tugs, then a rest
            val tug = max(0f, sin(scene.time * 7)) * (if (scene.time % 2.7f < 1.8f) 9 else 0)
            return face - (APART - search) * (1 - inside) - tug * inside + pulled * (1 - 0.7f * inside)
        }

    private fun step(seconds: Float) {
        val wasIn = isIn
        isIn = filled == HALF
        if (isIn != wasIn) {
            repeat(12) {
                val turn = Random.nextFloat() * 2 - 1
                sparks += Spark(face - 4, middle + turn * 30, -60 - Random.nextFloat() * 240, turn * 260 - 60)
            }
        }
        inside = inside.towards(if (isIn) 1f else 0f, 16f, seconds)
        if (held == null) pulled = pulled.towards(0f, 9f, seconds)
        current = (current + seconds * 0.55f) % 1
        sparks.forEach {
            it.age += seconds
            it.x += it.speedX * seconds
            it.y += it.speedY * seconds
            it.speedY += 620 * seconds
        }
        sparks.removeAll { it.age > SPARK_SECONDS }
    }

    private fun Canvas.paint() {
        cable()
        battery()
        socket()
        prongs()
        plug()
        sparks.forEach {
            val left = 1 - it.age / SPARK_SECONDS
            drawLine(it.x, it.y, it.x - it.speedX * 0.05f * left, it.y - it.speedY * 0.05f * left, scene.line(scene.fill, 1 + 3 * left))
        }
    }

    /** Around the bar; its empty half calls once the other one is full. */
    private fun Canvas.battery() {
        val (far, half) = scene.reach + 9 to scene.dp(8) + 9
        drawRoundRect(far, -9f, far + 13, 9f, 5f, 5f, scene.solid(scene.shade(0.55f)))
        drawRoundRect(-far, -half, far, half, 15f, 15f, scene.solid(scene.ground))
        drawRoundRect(-far, -half, far, half, 15f, 15f, scene.line(scene.shade(0.55f), 4f))
        if (isIn) {
            val call = 0.5f - 0.5f * cos(scene.time * 7)
            shape.rewind()
            shape.moveTo(4f, -half)
            shape.lineTo(far - 15, -half)
            shape.quadTo(far, -half, far, 0f)
            shape.quadTo(far, half, far - 15, half)
            shape.lineTo(4f, half)
            drawPath(shape, scene.line(scene.fill.faded(call), 4.5f))
        }
    }

    private fun Canvas.cable() {
        val (fromX, fromY) = -scene.reach * 0.78f to scene.dp(8) + 9
        val back = front - LONG - 22
        val low = scene.edges.bottom
        fun x(t: Float) = bend(t, fromX, fromX - 30, back - 130, back)
        fun y(t: Float) = bend(t, fromY, low + 60, middle + 24, middle)
        shape.rewind()
        shape.moveTo(fromX, fromY)
        shape.cubicTo(fromX - 30, low + 60, back - 130, middle + 24, back, middle)
        drawPath(shape, scene.line(scene.shade(0.42f), 9f))
        drawRoundRect(fromX - 11, fromY - 2, fromX + 11, fromY + 16, 4f, 4f, scene.solid(scene.shade(0.55f)))
        // What the socket gives
        if (inside > 0.5f) for (drop in 0 until DROPS) {
            val t = 1 - (current + drop / DROPS.toFloat()) % 1
            drawCircle(x(t), y(t), 5.5f, scene.solid(scene.fill))
        }
    }

    private fun bend(t: Float, a: Float, b: Float, c: Float, d: Float): Float {
        val s = 1 - t
        return s * s * s * a + 3 * s * s * t * b + 3 * s * t * t * c + t * t * t * d
    }

    /** On the wall, seen from its side and a little in front. */
    private fun Canvas.socket() = withTranslation(face, middle) {
        // The corner of the wall it is fixed on
        val high = -middle + scene.dp(8) + 26
        drawRect(-6f, high, WALL, scene.edges.bottom, scene.solid(scene.shade(0.17f)))
        drawRect(WALL, high, scene.edges.right - face + 4, scene.edges.bottom, scene.solid(scene.shade(0.1f)))
        plate(30f, 8f, 27f, 84f, 0.36f, 0.5f)
        plate(0f, 24f, 22f, 62f, 0.62f, 0.85f)
        drawOval(-17f, -50f, 17f, 50f, scene.solid(scene.shade(0.3f)))
        drawOval(-11f, -44f, 17f, 44f, scene.solid(scene.shade(0.18f)))
        for (hole in HOLES) drawOval(-2f, hole - 7, 8f, hole + 7, scene.solid(scene.ground))
    }

    /** A round plate: its edge, then its face. */
    private fun Canvas.plate(x: Float, deep: Float, wide: Float, high: Float, edge: Float, front: Float) {
        drawOval(x + deep - wide, -high, x + deep + wide, high, scene.solid(scene.shade(edge)))
        drawRect(x, -high, x + deep, high, scene.solid(scene.shade(edge)))
        drawOval(x - wide, -high, x + wide, high, scene.solid(scene.shade(front)))
    }

    private fun Canvas.prongs() {
        save()
        clipRect(scene.edges.left, 0f, face + 3, scene.edges.bottom)
        for (hole in HOLES) {
            drawLine(front, middle + hole, front + 44, middle + hole, scene.line(scene.shade(0.8f), 9f))
            drawLine(front, middle + hole, front + 20, middle + hole, scene.line(scene.shade(0.3f), 9f))
        }
        restore()
    }

    private fun Canvas.plug() = withTranslation(front, middle) {
        // What keeps the cable from breaking
        for (ring in 0 until 4) {
            val x = -LONG - 4 - ring * 6f
            drawLine(x, -11f + ring * 1.5f, x, 11f - ring * 1.5f, scene.line(scene.shade(0.6f), 4f))
        }
        shape.rewind()
        shape.moveTo(0f, -40f)
        shape.cubicTo(-34f, -40f, -44f, -20f, -LONG, -16f)
        shape.lineTo(-LONG, 16f)
        shape.cubicTo(-44f, 20f, -34f, 40f, 0f, 40f)
        shape.close()
        drawPath(shape, scene.line(scene.ground, 7f))
        drawOval(-14f, -40f, 14f, 40f, scene.line(scene.ground, 7f))
        drawPath(shape, scene.solid(scene.fill))
        drawOval(-14f, -40f, 14f, 40f, scene.solid(scene.fill))
        drawOval(-9f, -33f, 11f, 33f, scene.line(scene.onFill.faded(0.3f), 3f))
        withRotation(8f, -32f, 0f) {
            shape.rewind()
            shape.moveTo(-28f, -17f)
            shape.lineTo(-41f, 3f)
            shape.lineTo(-33f, 3f)
            shape.lineTo(-37f, 17f)
            shape.lineTo(-23f, -4f)
            shape.lineTo(-31f, -4f)
            shape.close()
            drawPath(shape, scene.solid(scene.onFill))
        }
    }

    private companion object {
        const val HALF = 50

        /** From the socket to the plug that looks for it, and from the front of the plug to its cable. */
        const val APART = 92f
        const val LONG = 66f

        /** How much of the side of the wall is seen. */
        const val WALL = 74f
        const val DROPS = 5
        const val SPARK_SECONDS = 0.45f
        val HOLES = floatArrayOf(-17f, 17f)
    }
}
