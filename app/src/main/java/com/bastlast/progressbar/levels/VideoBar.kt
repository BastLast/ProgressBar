package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.PointF
import android.graphics.drawable.Drawable
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.view.doOnLayout
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import java.util.Locale
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.random.Random

/**
 * The bar is that of a video, a very long one: a plant that grows. Double tap its right side to skip ten seconds, as
 * anywhere else: each skip is a day of the plant.
 *
 * HARDCORE: the video loads, by fits and starts. Skipping beyond what has come is a fall.
 */
class VideoBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene64, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private val from = PointF()
    private var isPlaying = true
    private var watched = 0f

    /** What the plant shows, which catches up with the video. */
    private var grown = 0f

    /** The side of the last tap, when it was, and whether the taps are already skipping. */
    private var side = 0
    private var tappedAt = -1f
    private var skipping = false

    /** Seconds before a tap left alone pauses the video. */
    private var pausing = 0f

    /** The last skip fades out, on its side; and so does the sign in the middle, which stays at first. */
    private var skipped = 0f
    private var told = 3f
    private var grip: Float? = null

    /** How far the video has come, in the HARDCORE mode, and when more of it does. */
    internal var loaded = FIRST_LOADED
        private set
    private var nextLoad = 1.2f
    override val fuse = 45

    private val low get() = scene.edges.bottom

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        number.textSize = 60f
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = UNSET
            verticalBias = 0.2f
            marginStart = (10 * resources.displayMetrics.density).toInt()
        }
        if (isHard) bar.foreground = Loaded()
        findViewById<View>(R.id.level).doOnLayout { bar.translationY = (low - BAR_UP) * scene.unit }
    }

    /** What has come, on the bar itself, ahead of what was seen. */
    private inner class Loaded : Drawable() {
        override fun draw(canvas: Canvas) {
            val (wide, middle, half) = Triple(bounds.width() / 100f, bounds.exactCenterY(), 3 * scene.unit)
            if (loaded > filled + 1) canvas.drawRoundRect(wide * filled + half, middle - half, wide * loaded - half, middle + half, half, half, scene.solid(scene.shade(0.5f)))
        }

        override fun setAlpha(alpha: Int) = Unit
        override fun setColorFilter(filter: ColorFilter?) = Unit

        @Deprecated("Deprecated in Java")
        override fun getOpacity() = PixelFormat.TRANSLUCENT
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                from.set(finger)
                grip = finger.x.takeIf { abs(finger.y - low + BAR_UP) < GRIP && abs(finger.x) < scene.reach }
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

    private fun toggle() {
        isPlaying = !isPlaying
        told = 1f
    }

    private fun tap(finger: PointF) {
        if (hypot(finger.x, finger.y - BUTTON_Y) < BUTTON + 10) {
            toggle()
            return
        }
        val here = if (finger.x > 0) 1 else -1
        val isQuick = here == side && scene.time - tappedAt < if (skipping) SKIPPING else DOUBLE
        skipping = isQuick
        if (isQuick) {
            pausing = 0f
            skipped = 1f
            watched = (watched + here * SKIP).coerceAtLeast(0f)
            if (isHard && watched.coerceAtMost(100f) > loaded) fall()
        } else {
            pausing = DOUBLE
        }
        side = here
        tappedAt = scene.time
    }

    private fun step(seconds: Float) {
        if (pausing > 0) {
            pausing -= seconds
            if (pausing <= 0) toggle()
        }
        skipped = (skipped - seconds * 1.4f).coerceAtLeast(0f)
        if (isPlaying) told = (told - seconds * 1.6f).coerceAtLeast(0f)
        if (isHard) {
            load(seconds)
            bar.invalidate()
        }
        if (isPlaying) watched = if (isHard) minOf(watched + seconds, maxOf(watched, loaded)) else watched + seconds
        grown = grown.towards(watched.coerceAtMost(100f) / FULL, 5f, seconds)
        filled = watched.toInt()
    }

    /** By fits and starts, never much at once. */
    private fun load(seconds: Float) {
        nextLoad -= seconds
        if (nextLoad > 0) return
        nextLoad = 0.9f + Random.nextFloat()
        loaded = (loaded + 14 + Random.nextInt(13)).coerceAtMost(FULL.toFloat())
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val reach = scene.reach
        televisionSet(reach, low)
        window(reach, low, grown * 10 + 0.12f)
        plant(low - 86, grown, if (filled == FULL) 1f else 0f)
        time()
        if (isHard && watched >= loaded) loadingSign(0f, BUTTON_Y) else if (told > 0 && skipped == 0f || !isPlaying) playerSign(0f, BUTTON_Y, isPlaying, if (isPlaying) minOf(1f, told) else 1f)
        if (skipped > 0) skipSign(reach, low, side.toFloat(), skipped)
        // The corners of the glass
        frame(-reach - 9, -150f, reach + 9, low - 67, 15f, shade(0.2f), 6f)
    }

    private fun Canvas.time() {
        val now = "%d:%02d".format(Locale.ROOT, filled / 60, filled % 60)
        val writing = scene.lettering(scene.ink, 15f).apply { textAlign = Paint.Align.LEFT }
        drawText(now, -scene.reach, low - 19, writing)
        drawText(" / 1:40", -scene.reach + writing.measureText(now), low - 19, writing.apply { color = scene.shade(0.6f) })
    }

    private companion object {
        const val SKIP = 10
        const val DOUBLE = 0.36f

        /** Once it skips, every tap skips more, without hurry. */
        const val SKIPPING = 0.9f
        const val STILL = 24f
        const val GRIP = 30f
        const val GIVING = 0.06f
        const val BACK_MS = 220L
        const val BUTTON = 38f
        const val BUTTON_Y = 0f

        /** How far the bar is from the bottom of the screen. */
        const val BAR_UP = 50f
        const val FIRST_LOADED = 10f
    }
}
