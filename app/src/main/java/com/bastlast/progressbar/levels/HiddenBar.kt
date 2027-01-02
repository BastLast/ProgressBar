package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.min

/**
 * The game has no bar left: it has been hiding one above the screen, which comes down with the finger. It is the front of
 * the awning of an ice cream stall: see [IceAwning]. The bars of Android have no part in it, which phones show when they
 * please.
 *
 * In the hard version the awning rolls up again, twice, and must never be down when the wind blows.
 */
class HiddenBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene42, behind = true, step = ::step, draw = { awning.draw(this) }, touch = ::touch) }
    private val awning by lazy { IceAwning(scene) }
    override val fuse = 30

    /** Where the finger took it, from the top of the screen, and how far it has come since. */
    private var from: Float? = null
    private var pulled = 0f

    /** In the hard version: how many times it was pulled, and when it rolls up. */
    private var pulls = 0
    private var isDown = false
    private var weather = 0f

    /** Seconds before the wind blows again; less than 0, it does. */
    @VisibleForTesting
    internal val calmFor get() = CALM + WARNING - weather % WIND_EVERY

    /** Where it hides. */
    private val home get() = scene.edges.top - ABOVE

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.progress = FULL
        // Once all of the screen has its place, and not the drawing alone: the bar would hang halfway, for all to see
        scene
        findViewById<View>(R.id.level).doOnLayout { place(home) }
    }

    /**
     * Android slides its own bars in as the finger comes from the edge, and keeps them for a few seconds: the next pull
     * would open its notifications over the level. They only go sooner if they are asked to come first.
     */
    private fun sendBackThoseOfAndroid() {
        val bars = WindowCompat.getInsetsController(window, window.decorView)
        bars.show(WindowInsetsCompat.Type.statusBars())
        after(ASKED_MS) { bars.hide(WindowInsetsCompat.Type.systemBars()) }
    }

    override fun onPause() {
        super.onPause()
        if (from != null) letGo(false)
    }

    private fun place(y: Float) {
        bar.animate().cancel()
        // That was its entrance too, where nobody sees it
        bar.scaleX = 1f
        bar.translationY = y * scene.unit
    }

    private fun slide(y: Float, lasts: Long) = bar.animate().translationY(y * scene.unit).setDuration(lasts).start()

    private fun touch(action: Int, finger: PointF) {
        val y = finger.y - scene.edges.top
        when (action) {
            MotionEvent.ACTION_DOWN -> if (!isDown) {
                pulled = 0f
                from = if (y < EDGE) y else null
                // Pulling on the place of the bar only makes its dashes wave
                if (from == null && abs(finger.y) < REACH) awning.tug = 1f
            }
            MotionEvent.ACTION_MOVE -> from?.let {
                pulled = y - it
                place(min(0f, home + pulled * FASTER))
                if (home + pulled * FASTER > scene.edges.top * NEARLY) land()
            }
            MotionEvent.ACTION_UP -> if (from != null) letGo(pulled > ENOUGH)
            // Android may take the finger for its own bar on the way: it was pulled all the same
            MotionEvent.ACTION_CANCEL -> if (from != null) letGo(pulled > STOLEN)
        }
    }

    private fun letGo(isFar: Boolean) {
        from = null
        if (isFar) land() else slide(home, ROLL_MS)
    }

    private fun land() {
        from = null
        isDown = true
        slide(0f, LAND_MS)
        if (isHard && calmFor < 0) return fall()
        pulls++
        after(ROLL_MS) {
            if (!isHard || pulls >= TIMES) {
                filled = FULL
            } else {
                filled = pulls * FULL / TIMES
                sendBackThoseOfAndroid()
                bar.progress = FULL
                // Its spring is worn out
                after(STAYS_MS) {
                    isDown = false
                    slide(home, ROLL_MS)
                }
            }
        }
    }

    private fun step(elapsed: Float) {
        if (isHard) blow(elapsed)
        awning.edge = bar.translationY / scene.unit
        awning.step(elapsed)
    }

    private fun blow(elapsed: Float) {
        weather += elapsed
        val now = weather % WIND_EVERY
        awning.wind = when {
            now < CALM -> 0f
            now < CALM + WARNING -> 0.35f
            else -> 1f
        }
    }

    private companion object {
        const val REACH = 44f

        /** How far above the screen it hides, how near the top it is taken, and how much faster than the finger it comes. */
        const val ABOVE = 30f
        const val EDGE = 56f
        const val FASTER = 1.2f

        /** From where it is down: what is left to go, and how far it was pulled when it is let go of, or taken by Android. */
        const val NEARLY = 0.2f
        const val ENOUGH = 60f
        const val STOLEN = 12f
        const val LAND_MS = 150L
        const val ROLL_MS = 200L
        const val STAYS_MS = 700L
        const val ASKED_MS = 60L
        const val TIMES = 3

        /** The wind: how often, and for how long it is calm, then about to blow. */
        const val WIND_EVERY = 4.2f
        const val CALM = 2.3f
        const val WARNING = 0.7f
    }
}
