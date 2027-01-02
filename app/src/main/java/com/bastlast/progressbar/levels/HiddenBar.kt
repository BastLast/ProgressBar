package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.WindowManager
import androidx.annotation.VisibleForTesting
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import kotlin.math.abs

/**
 * There is no bar left, but for the one of Android, hidden since the first level: pull it down from the top. It brings
 * that of the game, the front of the awning of an ice cream stall: see [IceAwning].
 *
 * In the hard version the awning rolls up again, twice, and must never come down when the wind blows.
 */
class HiddenBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene42, behind = true, step = ::step, draw = { awning.draw(this) }, touch = ::touch) }
    private val awning by lazy { IceAwning(scene) }
    override val fuse = 30

    /** Bars that were never seen hidden have not been pulled down by the player. */
    private var hidden = false
    private var found = false

    /** In the hard version: how many times it was pulled, and for how long it has been down. */
    private var pulls = 0
    private var down = 0f
    private var weather = 0f

    /** Seconds before the wind blows again; less than 0, it does. */
    @VisibleForTesting
    internal val calmFor get() = CALM + WARNING - weather % WIND_EVERY

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        // On old phones this flag would keep the bar of the system from staying
        window.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.level)) { _, insets ->
            if (!insets.isVisible(WindowInsetsCompat.Type.statusBars())) {
                hidden = true
            } else if (hidden) {
                hidden = false
                find()
            }
            insets
        }
        scene.isVisible = true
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
        if (isHard && calmFor < 0) return fall()
        found = true
        pulls++
        if (isHard && pulls < PULLS) sendAway()
        bar.progress = FULL
        bar.translationY = -(bar.top + bar.height).toFloat()
        bar.isVisible = true
        bar.animate().translationY(0f).setDuration(COMING_MS).withEndAction { filled = if (isHard) pulls * FULL / PULLS else FULL }
    }

    /** Pulling on the place of the bar only makes its dashes wave. */
    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && abs(finger.y) < REACH) awning.tug = 1f
    }

    private fun step(elapsed: Float) {
        if (isHard) blow(elapsed)
        awning.edge = if (bar.isVisible) bar.translationY / scene.unit else scene.edges.top - 30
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
        if (found && !isFallen && filled < FULL) {
            down += elapsed
            if (down > STAYS) rollUp()
        }
    }

    /** The bar of the system, at once: pulled while it is there, it would open the notifications. */
    private fun sendAway() = scene.post { WindowCompat.getInsetsController(window, window.decorView).hide(WindowInsetsCompat.Type.systemBars()) }

    /** Its spring is worn out. */
    private fun rollUp() {
        down = 0f
        bar.animate().translationY(-(bar.top + bar.height).toFloat()).setDuration(ROLLING_MS).withEndAction {
            bar.isInvisible = true
            found = false
            // Pulled again meanwhile, for nothing
            sendAway()
        }
    }

    private companion object {
        const val REACH = 44f
        const val COMING_MS = 420L
        const val ROLLING_MS = 220L

        /** In the hard version: how many times it has to be pulled, and seconds before it rolls up. */
        const val PULLS = 3
        const val STAYS = 0.9f

        /** The wind: how often, and for how long it is calm, then about to blow. */
        const val WIND_EVERY = 4.2f
        const val CALM = 2.3f
        const val WARNING = 0.7f
    }
}
