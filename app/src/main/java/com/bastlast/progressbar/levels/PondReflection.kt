package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PointF
import android.graphics.Shader
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withSave
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin

/**
 * The bar is the surface of a pond. The button is only seen in it: press above the water, where the real one
 * should be. It moves after each press.
 */
class PondReflection : Level() {
    private class Ripple(val x: Float, val y: Float, val strength: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene62, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val figures by lazy { picture(number.width / scene.unit, number.height / scene.unit) { width, height ->
        drawText(number.text.toString(), width / 2, height + scene.baseline - scene.toY(number.bottom.toFloat()), scene.lettering(scene.ink))
    } }
    private val key by lazy { picture(KEY_WIDTH, KEY_HEIGHT) { width, height ->
        drawRoundRect(0f, 0f, width, height, 20f, 20f, scene.solid(scene.fill))
        drawText("+", width / 2, height / 2 + 8, scene.lettering(scene.onFill, 24f))
    } }
    private val image = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private val mesh = FloatArray((ROWS + 1) * 4)

    private var found = 0
    private var wave = 0f

    /** The last press in the right place: 1 when it lands, back to 0 when the button is gone. */
    private var pushed = 0f
    private var shown = 0f
    private val ripples = mutableListOf<Ripple>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun picture(width: Float, height: Float, draw: Canvas.(Float, Float) -> Unit): Bitmap {
        val unit = scene.unit
        val bitmap = createBitmap((width * unit).toInt().coerceAtLeast(1), (height * unit).toInt().coerceAtLeast(1))
        Canvas(bitmap).apply {
            scale(unit, unit)
            draw(width, height)
        }
        return bitmap
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN || pushed > 0) {
            return
        }
        val (x, y) = SPOTS[found]
        if (abs(finger.x - x) < REACH_X && abs(finger.y - y) < REACH_Y) {
            pushed = 1f
            ripples += Ripple(x, -y, 1f)
            filled += 34
        } else if (finger.y > 0) {
            wave = 1f
            ripples += Ripple(finger.x, finger.y, 1f)
        } else {
            // A touch above the water has its reflection too
            ripples += Ripple(finger.x, -finger.y, 0.5f)
        }
    }

    private fun step(seconds: Float) {
        wave *= exp(-seconds * 1.8f)
        shown = (shown + seconds * 4).coerceAtMost(1f)
        if (pushed > 0) {
            pushed -= seconds / PUSH_SECONDS
            if (pushed <= 0) {
                pushed = 0f
                shown = 0f
                found = (found + 1) % SPOTS.size
            }
        }
        ripples.forEach { it.age += seconds }
        ripples.removeAll { it.age > RIPPLE_SECONDS }
    }

    private fun Canvas.paint() {
        val pond = scene.edges
        drawRect(pond.left, 0f, pond.right, pond.bottom, scene.solid(scene.ink).apply {
            shader = LinearGradient(0f, 0f, 0f, pond.bottom, scene.shade(0.24f), scene.shade(0.04f), Shader.TileMode.CLAMP)
        })
        reflect(figures, scene.numberX, (scene.toY(number.top.toFloat()) + scene.toY(number.bottom.toFloat())) / 2, 0.5f, 1f)
        val (x, y) = SPOTS[found]
        val pressed = if (pushed > 0.5f) (1 - pushed) * 2 else pushed * 2
        reflect(key, x, y, shown * (0.75f - 0.75f * (0.5f - pushed).coerceAtLeast(0f) * if (pushed > 0) 2 else 0), 1 - 0.14f * pressed)
        glints()
        ripples.forEach { ripple(it) }
        if (pushed > 0) {
            // The real button, for an instant: it was there all along
            image.alpha = (pushed * 255).toInt()
            val half = 1 - 0.08f * pressed
            withSave {
                translate(x, y)
                scale(half / scene.unit, half / scene.unit)
                drawBitmap(key, -key.width / 2f, -key.height / 2f, image)
            }
        }
    }

    /** How far the water bends what it reflects, at a depth. */
    private fun bend(depth: Float) =
        sin(scene.time * 1.7f + depth * 0.075f) * (0.7f + depth * 0.018f) + sin(scene.time * 15 + depth * 0.16f) * wave * (2 + depth * 0.09f)

    private fun Canvas.reflect(picture: Bitmap, x: Float, y: Float, opacity: Float, size: Float) {
        val halfWidth = picture.width / 2f / scene.unit * size
        val height = picture.height / scene.unit * size
        for (row in 0..ROWS) {
            val depth = -(y - height / 2 + height * row / ROWS)
            val middle = x + bend(depth)
            mesh[row * 4] = middle - halfWidth
            mesh[row * 4 + 1] = depth
            mesh[row * 4 + 2] = middle + halfWidth
            mesh[row * 4 + 3] = depth
        }
        image.alpha = (opacity.coerceIn(0f, 1f) * 255).toInt()
        drawBitmapMesh(picture, 1, ROWS, mesh, 0, null, 0, image)
    }

    /** Short lines of light drifting on the water, wider when they are nearer. */
    private fun Canvas.glints() {
        val side = scene.edges.right
        for (glint in 0 until GLINTS) {
            val depth = 22f + glint * 31
            val x = (glint * 0.37f % 1 * 2 - 1) * side * 0.85f + sin(scene.time * 0.5f + glint * 2) * 14
            val half = 16 + depth * 0.16f
            drawLine(x - half, depth, x + half, depth, scene.line(scene.ink.faded(0.12f + 0.1f * sin(scene.time + glint)), 2f))
        }
    }

    private fun Canvas.ripple(ripple: Ripple) {
        for (ring in 0..1) {
            val size = (ripple.age - ring * 0.18f) * 95
            if (size > 0) {
                val fading = (1 - ripple.age / RIPPLE_SECONDS) * ripple.strength
                withSave {
                    clipRect(-scene.reach * 2, 0f, scene.reach * 2, scene.edges.bottom)
                    drawOval(ripple.x - size, ripple.y - size * 0.38f, ripple.x + size, ripple.y + size * 0.38f, scene.line(scene.ink.faded(fading * 0.8f), 3f))
                }
            }
        }
    }

    internal companion object {
        /** Away from the clue, which comes at the top right. */
        val SPOTS = listOf(200f to -62f, -270f to -92f, -165f to -56f)
        private const val KEY_WIDTH = 104f
        private const val KEY_HEIGHT = 60f
        private const val REACH_X = 66f
        private const val REACH_Y = 44f
        private const val ROWS = 24
        private const val GLINTS = 7
        private const val PUSH_SECONDS = 0.45f
        private const val RIPPLE_SECONDS = 1.1f
    }
}
