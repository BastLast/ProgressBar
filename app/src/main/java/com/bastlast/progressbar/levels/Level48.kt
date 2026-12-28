package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PointF
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withScale
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.roundToInt
import kotlin.random.Random

/** The level is under a coat to scratch, and the bar there is already full. */
class Level48 : Level() {
    private class Crumb(var x: Float, var y: Float, val speedX: Float, var speedY: Float, val size: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene48, step = ::step, draw = { paint() }, touch = ::touch) }
    private var coat: Bitmap? = null
    private val image = Paint(Paint.FILTER_BITMAP_FLAG)
    private val scratch = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeWidth = WIDTH
        xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR)
    }

    /** The pieces of the bar already seen. */
    private val seen = mutableSetOf<Int>()
    private var finger: PointF? = null
    private val crumbs = mutableListOf<Crumb>()

    /** Once enough of the bar is out, the rest of the coat goes by itself. */
    private var left = 1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                rub(finger, finger)
                this.finger = PointF(finger.x, finger.y)
            }
            MotionEvent.ACTION_MOVE -> this.finger?.let {
                rub(it, finger)
                it.set(finger)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> this.finger = null
        }
    }

    private fun rub(from: PointF, to: PointF) {
        val coat = coat ?: return
        val edges = scene.edges
        Canvas(coat).apply {
            scale(scene.unit, scene.unit)
            translate(-edges.left, -edges.top)
            drawLine(from.x, from.y, to.x + 0.1f, to.y, scratch)
        }
        val length = hypot(to.x - from.x, to.y - from.y)
        val steps = (length / 8).toInt() + 1
        for (step in 0..steps) {
            val x = from.x + (to.x - from.x) * step / steps
            val y = from.y + (to.y - from.y) * step / steps
            if (abs(y) < WIDTH / 2) {
                val piece = ((x + scene.reach) / (2 * scene.reach) * PIECES).roundToInt()
                seen += (piece - 1..piece + 1).filter { it in 0..PIECES }
            }
        }
        if (crumbs.size < 40) {
            repeat((length / 14).toInt().coerceAtMost(4)) {
                crumbs += Crumb(to.x + Random.nextInt(-20, 20), to.y + Random.nextInt(-14, 20), Random.nextInt(-60, 60).toFloat(), Random.nextInt(-90, 0).toFloat(), 2f + Random.nextFloat() * 4)
            }
        }
    }

    private fun step(seconds: Float) {
        if (coat == null && scene.width > 0) {
            coat = newCoat()
            // A corner is already scratched, where the bar ends
            rub(PointF(scene.reach - 34, 24f), PointF(scene.reach, -10f))
            crumbs.clear()
        }
        for (crumb in crumbs) {
            crumb.speedY += 700 * seconds
            crumb.x += crumb.speedX * seconds
            crumb.y += crumb.speedY * seconds
        }
        crumbs.removeAll { it.y > scene.edges.bottom }
        val enough = (PIECES + 1) * ENOUGH
        if (seen.size >= enough) {
            left = (left - seconds * 3.5f).coerceAtLeast(0f)
        }
        filled = if (left == 0f) FULL else (seen.size / enough * FULL).toInt().coerceAtMost(FULL - 1)
    }

    private fun newCoat(): Bitmap {
        val edges = scene.edges
        val grains = Random(48)
        return createBitmap(scene.width, scene.height).also { coat ->
            Canvas(coat).withScale(scene.unit, scene.unit) {
                val width = edges.width()
                val height = edges.height()
                val paint = scene.solid(scene.shade(0.36f))
                drawRoundRect(MARGIN, MARGIN, width - MARGIN, height - MARGIN, 18f, 18f, paint)
                repeat(260) {
                    val size = 3 + grains.nextFloat() * 9
                    val x = MARGIN + size + grains.nextFloat() * (width - 2 * MARGIN - 2 * size)
                    val y = MARGIN + size + grains.nextFloat() * (height - 2 * MARGIN - 2 * size)
                    drawCircle(x, y, size, scene.solid(scene.shade(if (it % 2 == 0) 0.4f else 0.32f)))
                }
            }
        }
    }

    private fun Canvas.paint() {
        val half = scene.dp(8)
        drawRoundRect(-scene.reach, -half, scene.reach, half, half, half, scene.solid(scene.fill))
        val coat = coat ?: return
        val edges = scene.edges
        image.alpha = (left * 255).toInt()
        withScale(1 / scene.unit, 1 / scene.unit) { drawBitmap(coat, edges.left * scene.unit, edges.top * scene.unit, image) }
        for (crumb in crumbs) {
            drawCircle(crumb.x, crumb.y, crumb.size, scene.solid(scene.shade(0.45f)))
        }
    }

    private companion object {
        const val WIDTH = 54f
        const val PIECES = 30
        const val ENOUGH = 0.8f
        const val MARGIN = 14f
    }
}
