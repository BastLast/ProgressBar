package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.random.Random

/** The bar fills by itself but leaks: keep a finger on each hole until a patch holds on it. */
class LeakyBar : Level() {
    private class Drop(var x: Float, var y: Float, var speedX: Float, var speedY: Float, val size: Float)

    private val sketch by lazy { Sketch(this, R.string.scene41, ::step) { drawLevel(it) } }
    private val drops = mutableListOf<Drop>()
    private var level = 0f
    private var patched = 0

    /** How long the finger has been on the leak, in seconds. */
    private var held = 0f
    private var sinceDrop = 0f
    private var finger: Pair<Float, Float>? = null

    private val leaking get() = patched < HOLES.size && level >= HOLES[patched]

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams { height = (THICKNESS_DP * sketch.dp).toInt() }
        sketch.show(over = true)
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val place = event.x to event.y
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                finger = place
                if (leaking && !isPlugged()) {
                    splash(event.x, event.y)
                }
            }
            MotionEvent.ACTION_MOVE -> finger = place
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> finger = null
        }
        return true
    }

    private fun holeX(hole: Int) = bar.x + bar.width * HOLES[hole] / FULL

    private val middle get() = bar.y + bar.height / 2f

    private fun isPlugged(): Boolean {
        val (x, y) = finger ?: return false
        val reach = REACH_DP * sketch.dp
        return abs(x - holeX(patched)) < reach && abs(y - middle) < reach
    }

    /** The drops touched burst, and nothing more: this is not where it leaks. */
    private fun splash(x: Float, y: Float) {
        val reach = REACH_DP * sketch.dp
        val touched = drops.filter { hypot(it.x - x, it.y - y) < reach && it.size > SPLASH_DP }
        drops -= touched.toSet()
        if (touched.isNotEmpty() || y > resources.displayMetrics.heightPixels * 0.75f) {
            repeat(8) { drops += Drop(x, y, (it - 3.5f) * 45 * sketch.dp, -Random.nextInt(90, 220) * sketch.dp, SPLASH_DP) }
        }
    }

    private fun step(elapsed: Float) {
        if (!leaking) {
            level = (level + SPEED * elapsed).coerceAtMost((HOLES.getOrNull(patched) ?: FULL).toFloat())
        } else if (isPlugged()) {
            held += elapsed
            if (held >= PATCH_S) {
                patched++
                held = 0f
            }
        } else {
            held = 0f
            sinceDrop += elapsed
            if (sinceDrop > BETWEEN_DROPS_S) {
                sinceDrop = 0f
                drops += Drop(holeX(patched) + Random.nextInt(-2, 3) * sketch.dp, bar.y + bar.height, 0f, 40 * sketch.dp, DROP_DP)
            }
        }
        for (drop in drops) {
            drop.speedY += GRAVITY * sketch.dp * elapsed
            drop.x += drop.speedX * elapsed
            drop.y += drop.speedY * elapsed
        }
        drops.removeAll { it.y > sketch.height + 20 * sketch.dp }
        filled = level.toInt()
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        for (drop in drops) {
            // Longer as it falls faster
            val stretch = (drop.speedY / (500 * dp)).coerceIn(0f, 1f) * drop.size
            canvas.drawRoundRect(
                drop.x - drop.size / 2 * dp, drop.y - (drop.size / 2 + stretch) * dp, drop.x + drop.size / 2 * dp, drop.y + drop.size / 2 * dp,
                drop.size / 2 * dp, drop.size / 2 * dp, solid(fill)
            )
        }
        HOLES.indices.forEach { if (it < patched) drawPatch(canvas, holeX(it)) else drawHole(canvas, holeX(it), it == patched) }
    }

    private fun Sketch.drawHole(canvas: Canvas, x: Float, next: Boolean) {
        val radius = 7 * dp
        canvas.drawCircle(x, middle, radius, solid(ground))
        canvas.drawCircle(x, middle, radius, stroke(ink, 2f))
        if (next && held > 0) {
            // The patch grows under the finger, wider than it to be seen
            val ring = REACH_DP * 0.8f * dp
            canvas.drawCircle(x, middle, ring, stroke(line, 3f))
            canvas.drawArc(x - ring, middle - ring, x + ring, middle + ring, -90f, 360 * held / PATCH_S, false, stroke(ink, 3f))
        }
    }

    private fun Sketch.drawPatch(canvas: Canvas, x: Float) {
        val half = 13 * dp
        val stitch = 6 * dp
        canvas.withRotation(12f, x, middle) {
            canvas.drawRoundRect(x - half, middle - half, x + half, middle + half, 5 * dp, 5 * dp, solid(fill))
            canvas.drawRoundRect(x - half, middle - half, x + half, middle + half, 5 * dp, 5 * dp, stroke(ground, 2.5f))
            for (side in listOf(-1, 1)) {
                canvas.drawLine(x - stitch, middle - side * stitch, x + stitch, middle + side * stitch, stroke(ground, 2.5f))
            }
        }
    }

    private companion object {
        val HOLES = listOf(35, 62, 86)
        const val THICKNESS_DP = 24
        const val REACH_DP = 44
        const val DROP_DP = 8f
        const val SPLASH_DP = 5f
        const val SPEED = 26
        const val GRAVITY = 700
        const val PATCH_S = 0.9f
        const val BETWEEN_DROPS_S = 0.14f
    }
}
