package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Path
import android.os.Bundle
import android.view.MotionEvent
import android.view.WindowManager
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.sin

/** There is no bar left, but for the one of Android, hidden since the first level: pull it down from the top. */
class HiddenBar : Level() {
    private val sketch by lazy { Sketch(this, R.string.scene42, ::step) { drawLevel(it) } }
    private var seconds = 0f
    private var wave = 0f
    private var arrow = 0f
    private var pulled = false

    /** Bars that were never seen hidden have not been pulled down by the player. */
    private var hidden = false
    private var found = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        // On old phones this flag would keep the bar of the system from staying
        window.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.level)) { _, insets ->
            if (!insets.isVisible(WindowInsetsCompat.Type.statusBars())) {
                hidden = true
            } else if (hidden) {
                find()
            }
            insets
        }
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    /** The other levels show the bars of the system for a while without knowing it: this one has to be told. */
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            WindowCompat.getInsetsController(window, window.decorView).systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_DEFAULT
        }
    }

    /** Leaving the game shows the bars too, and is no answer. */
    override fun onPause() {
        super.onPause()
        hidden = false
    }

    /** The bar of the game comes down with that of the system. */
    private fun find() {
        if (found) {
            return
        }
        found = true
        bar.progress = FULL
        bar.translationY = -(bar.top + bar.height).toFloat()
        bar.isVisible = true
        bar.animate().translationY(0f).setDuration(COMING_MS).withEndAction { filled = FULL }
    }

    /** Pulling on the dashes only makes them wave, and sends the arrow back to its edge. */
    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> pulled = abs(event.y - bar.y - bar.height / 2f) < REACH_DP * sketch.dp
            MotionEvent.ACTION_UP -> pulled = false
        }
        if (pulled && wave < 0.5f) {
            wave = 1f
            arrow = 0f
        }
        return true
    }

    private fun step(elapsed: Float) {
        seconds += elapsed
        wave = (wave - elapsed / WAVE_S).coerceAtLeast(0f)
        arrow = (arrow + elapsed / ARROW_S) % 1f
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        drawDashes(canvas)
        val x = width / 2f
        val y = (bar.bottom + height) / 2f
        val half = 72 * dp
        val tall = 40 * dp
        canvas.drawRoundRect(x - half, y - tall, x + half, y + tall, 12 * dp, 12 * dp, stroke(ink, 3f))

        // Out of the top edge, where it starts and where it is seen the longest
        val shown = if (arrow < 0.8f) 1f else (1 - arrow) * 5
        val tip = y - tall + (10 + 40 * (arrow / 0.6f).coerceAtMost(1f)) * dp
        val paint = stroke(fill, 5f, shown)
        canvas.drawLine(x, y - tall + 5 * dp, x, tip, paint)
        canvas.drawLine(x - 9 * dp, tip - 9 * dp, x, tip, paint)
        canvas.drawLine(x + 9 * dp, tip - 9 * dp, x, tip, paint)
    }

    private fun Sketch.drawDashes(canvas: Canvas) {
        val path = Path()
        val radius = bar.height / 2f
        val steps = 60
        fun sway(x: Float) = sin(x / (34 * dp) + seconds * 14) * wave * 9 * dp
        for (side in listOf(-1, 1)) {
            for (i in 0..steps) {
                val x = bar.left + radius + (bar.width - 2 * radius) * i / steps
                val y = bar.top + radius + side * radius + sway(x)
                if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
            }
        }
        for ((x, start) in listOf(bar.left.toFloat() to 90f, bar.right - 2 * radius to -90f)) {
            val top = bar.top + sway(x + radius)
            path.addArc(x, top, x + 2 * radius, top + 2 * radius, start, 180f)
        }
        val paint = stroke(ink, 2f)
        paint.pathEffect = DashPathEffect(floatArrayOf(7 * dp, 7 * dp), 0f)
        canvas.drawPath(path, paint)
        paint.pathEffect = null
    }

    private companion object {
        const val REACH_DP = 40
        const val COMING_MS = 420L
        const val WAVE_S = 0.9f
        const val ARROW_S = 1.8f
    }
}
