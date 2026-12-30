package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withClip
import androidx.core.graphics.withScale
import com.bastlast.progressbar.R
import java.util.Locale
import kotlin.math.abs
import kotlin.math.hypot

/** The bar is that of a video, a very long one. Double tap its right side to skip ten seconds, as anywhere else. */
class VideoBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene64, step = ::step, draw = { paint() }, touch = ::touch) }
    private val from = PointF()
    private var isPlaying = true
    private var watched = 0f

    /** The side of the last tap, when it was, and whether the taps are already skipping. */
    private var side = 0
    private var tappedAt = -1f
    private var skipping = false

    /** Seconds before a tap left alone pauses the video. */
    private var pausing = 0f

    /** The last skip fades out, on its side. */
    private var skipped = 0f
    private var grip: Float? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                from.set(finger)
                grip = finger.x.takeIf { abs(finger.y) < GRIP && abs(finger.x) < scene.reach }
            }
            // It has no handle: it gives a little, and comes back
            MotionEvent.ACTION_MOVE -> grip?.let { bar.translationX = (finger.x - it) * GIVING * scene.unit }
            MotionEvent.ACTION_UP -> {
                letGo()
                if (hypot(finger.x - from.x, finger.y - from.y) < STILL) tap(finger)
            }
            MotionEvent.ACTION_CANCEL -> letGo()
        }
    }

    private fun letGo() {
        if (grip != null) {
            bar.animate().translationX(0f).duration = BACK_MS
        }
        grip = null
    }

    private fun tap(finger: PointF) {
        if (hypot(finger.x, finger.y - BUTTON_Y) < BUTTON + 10) {
            isPlaying = !isPlaying
            return
        }
        val here = if (finger.x > 0) 1 else -1
        val isQuick = here == side && scene.time - tappedAt < if (skipping) SKIPPING else DOUBLE
        skipping = isQuick
        if (isQuick) {
            pausing = 0f
            skipped = 1f
            watched = (watched + here * SKIP).coerceAtLeast(0f)
        } else {
            pausing = DOUBLE
        }
        side = here
        tappedAt = scene.time
    }

    private fun step(seconds: Float) {
        if (pausing > 0) {
            pausing -= seconds
            if (pausing <= 0) isPlaying = !isPlaying
        }
        skipped = (skipped - seconds * 1.4f).coerceAtLeast(0f)
        if (isPlaying) {
            watched += seconds
        }
        filled = watched.toInt()
    }

    private fun Canvas.paint() {
        time()
        button()
        if (skipped > 0) skip()
    }

    private fun Canvas.time() {
        val now = "%d:%02d".format(Locale.ROOT, filled / 60, filled % 60)
        val writing = scene.lettering(scene.ink, 20f).apply { textAlign = Paint.Align.LEFT }
        drawText(now, -scene.reach, 40f, writing)
        val wide = writing.measureText(now)
        drawText(" / 1:40", -scene.reach + wide, 40f, writing.apply { color = scene.shade(0.65f) })
    }

    private fun Canvas.button() {
        drawCircle(0f, BUTTON_Y, BUTTON, scene.line(scene.ink, 4f))
        if (isPlaying) {
            for (way in listOf(-1, 1)) {
                drawLine(way * 8f, BUTTON_Y - 12, way * 8f, BUTTON_Y + 12, scene.line(scene.ink, 7f))
            }
        } else {
            drawPath(triangle(3f, BUTTON_Y, 15f), scene.solid(scene.ink))
        }
    }

    private fun triangle(x: Float, y: Float, size: Float) = Path().apply {
        moveTo(x - size * 0.7f, y - size)
        lineTo(x + size, y)
        lineTo(x - size * 0.7f, y + size)
        close()
    }

    /** What every player of videos shows: a bulge of light, three arrows and the seconds. */
    private fun Canvas.skip() {
        val edges = scene.edges
        val middle = (edges.top + edges.bottom) / 2
        val bulge = Path().apply { addCircle(side * (edges.right * 0.36f + edges.height()), middle, edges.height(), Path.Direction.CW) }
        withClip(bulge) { drawRect(edges, scene.solid(scene.ink.faded(0.16f * skipped))) }
        val x = side * edges.right * 0.7f
        for (arrow in -1..1) {
            // One after the other, the way the video goes
            val lit = if (abs((1 - skipped) * 6 % 3 - 1 - arrow * side) < 0.7f) 1f else 0.4f
            withScale(side.toFloat(), 1f, x + arrow * 24, BUTTON_Y - 14) {
                drawPath(triangle(x + arrow * 24, BUTTON_Y - 14, 10f), scene.solid(scene.ink.faded(skipped * 2 * lit)))
            }
        }
        drawText(if (side > 0) "+10" else "\u221210", x, BUTTON_Y + 26, scene.lettering(scene.ink.faded(skipped * 2), 24f))
    }

    private companion object {
        const val SKIP = 10
        const val DOUBLE = 0.36f

        /** Once it skips, every tap skips more, without hurry. */
        const val SKIPPING = 0.9f
        const val STILL = 24f
        const val GRIP = 36f
        const val GIVING = 0.12f
        const val BACK_MS = 220L
        const val BUTTON = 34f
        const val BUTTON_Y = 106f
    }
}
