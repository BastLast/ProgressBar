package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

/** There is no bar: only its two ends. It is up to the player to draw it, in one go. */
class Level51 : Level() {
    /** A grain of chalk. */
    private class Dust(val x: Float, var y: Float, val speed: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene51, step = ::step, draw = { paint() }, touch = ::touch) }
    private var stroke = mutableListOf<PointF>()
    private val dust = mutableListOf<Dust>()
    private var drawing = false

    /** The end the stroke starts from, -1 or 1, and what is left of the swelling of a dot tapped. */
    private var start = -1
    private var swollen = 0f
    private var fading = 0f

    /** Joined, the stroke becomes straight, then it is the bar. */
    private var joined = false
    private var straight = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private val end get() = scene.reach - scene.dp(8)

    private fun touch(action: Int, finger: PointF) {
        if (joined) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val dot = listOf(-1, 1).firstOrNull { hypot(finger.x - it * end, finger.y) < scene.dp(48) } ?: return
                start = dot
                swollen = 1f
                drawing = true
                fading = 0f
                stroke = mutableListOf(PointF(dot * end, 0f))
            }
            MotionEvent.ACTION_MOVE -> if (drawing) draw(finger)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (drawing) {
                drawing = false
                fading = 1f
                stroke.forEach { if (Random.nextInt(3) == 0) dust += Dust(it.x + Random.nextInt(-6, 7), it.y, Random.nextInt(20, 110).toFloat()) }
                fail()
            }
        }
    }

    private fun draw(finger: PointF) {
        val tolerance = scene.dp(48)
        val last = stroke.last()
        val x = finger.x.coerceIn(-end, end)
        // It follows the height of the finger, but never leaves the place of the bar
        val y = finger.y.coerceIn(-tolerance, tolerance)
        if (hypot(x - last.x, y - last.y) > 3) {
            stroke += PointF(x, y)
        }
        val left = abs(x + start * end)
        filled = ((1 - left / (2 * end)) * FULL).toInt().coerceAtMost(FULL - 1)
        if (left < scene.dp(24)) {
            stroke += PointF(-start * end, 0f)
            drawing = false
            joined = true
        }
    }

    private fun step(seconds: Float) {
        swollen = (swollen - seconds * 2.2f).coerceAtLeast(0f)
        fading = (fading - seconds * 3).coerceAtLeast(0f)
        dust.forEach { it.y += it.speed * seconds }
        dust.removeAll { fading == 0f }
        if (joined) {
            straight = (straight + seconds * 4).coerceAtMost(1f)
            if (straight == 1f) {
                filled = FULL
            }
        } else if (!drawing && fading == 0f) {
            stroke.clear()
        }
    }

    private fun Canvas.paint() {
        val thick = scene.dp(16)
        for (side in listOf(-1, 1)) {
            val beat = if (side == -1 && !drawing && !joined) maxOf(0f, sin(scene.time * 4)) * 0.4f else 0f
            val tap = if (side == start) sin(swollen * PI.toFloat()) * 0.7f else 0f
            dot(side * end, thick * 0.75f * (1 + beat + tap), side == start && (drawing || joined) || side == -1)
        }
        if (stroke.size > 1) {
            val path = Path()
            stroke.forEachIndexed { index, point ->
                val y = point.y * (1 - straight)
                if (index == 0) path.moveTo(point.x, y) else path.lineTo(point.x, y)
            }
            drawPath(path, scene.line(scene.fill.faded(if (drawing || joined) 1f else fading), thick))
        }
        for (grain in dust) {
            drawCircle(grain.x, grain.y, 2.5f, scene.solid(scene.fill.faded(fading)))
        }
    }

    /** The bar starts from the full dot, and ends in the hollow one. */
    private fun Canvas.dot(x: Float, radius: Float, full: Boolean) {
        if (full) {
            drawCircle(x, 0f, radius, scene.solid(scene.fill))
        } else {
            drawCircle(x, 0f, radius - 2, scene.line(scene.shade(0.6f), 4f))
        }
    }
}
