package com.bastlast.progressbar

import android.graphics.Rect
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.lifecycle.Lifecycle

/**
 * Tells of an achievement for a few seconds, each only once, over a corner of the screen where it hides neither the bar
 * nor the number. Touches go through it: the level under it is not disturbed.
 */
object Banner {
    private const val START_MS = 900L
    private const val STAY_MS = 3_000L
    private const val MOVE_MS = 220L
    private const val SIDE = 0.07f
    private const val EDGE = 0.03f

    /** What it must not hide, the most important first. */
    private val AVOIDED = listOf(R.id.bar, R.id.number, R.id.clock, R.id.help, R.id.hints, R.id.controls, R.id.hard_signs)

    /** One after the other; those there is no time for wait for the next screen. */
    fun announce(screen: Screen) {
        if (Trophies.untold(screen) != null) {
            screen.window.decorView.postDelayed({ if (canShow(screen)) Trophies.untold(screen)?.let { show(screen, it) } }, START_MS)
        }
    }

    private fun canShow(screen: Screen) =
        screen.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED) && !screen.isFinishing && screen.findViewById<View>(R.id.banner) == null

    private fun show(screen: Screen, achievement: Achievement) {
        Trophies.tell(screen, achievement)
        val root = screen.findViewById<ViewGroup>(android.R.id.content)
        val banner = screen.layoutInflater.inflate(R.layout.achievement_banner, root, false)
        Trophies.paint(banner.findViewById(R.id.banner_icon), achievement, screen.isGrey)
        root.addView(banner)
        // Written once it is there, for screen readers to say it
        banner.findViewById<TextView>(R.id.banner_name).text = Trophies.name(screen, achievement)
        banner.doOnLayout { place(it, root) }
        banner.alpha = 0f
        banner.animate().alpha(1f).setDuration(MOVE_MS).withEndAction {
            banner.animate().alpha(0f).setStartDelay(STAY_MS).setDuration(MOVE_MS).withEndAction {
                root.removeView(banner)
                announce(screen)
            }
        }
        screen.play(Sound.ACHIEVEMENT)
        // The card of this very screen, if it has one
        screen.findViewById<TextView>(R.id.achievements_count)?.text =
            screen.getString(R.string.achievements_count, Trophies.countEarned(screen), Achievements.all(screen).size)
    }

    /** In the first corner where it hides nothing, or else where it hides what matters least. */
    private fun place(banner: View, root: ViewGroup) {
        val side = root.width * SIDE
        val edge = root.height * EDGE
        val hidden = AVOIDED.mapNotNull { root.findViewById<View>(it)?.takeIf(View::isVisible) }.map { view -> Rect().also(view::getGlobalVisibleRect) }
        val corners = listOf(edge, root.height - banner.height - edge).flatMap { y -> listOf(side, root.width - banner.width - side).map { x -> x to y } }
        val (x, y) = corners.maxBy { (x, y) ->
            val area = Rect(x.toInt(), y.toInt(), x.toInt() + banner.width, y.toInt() + banner.height)
            hidden.indexOfFirst { Rect.intersects(it, area) }.let { if (it < 0) hidden.size else it }
        }
        banner.x = x
        banner.y = y
    }
}

/** The drawings of the achievements follow the look in black and white. */
val Screen.isGrey: Boolean get() = Look.of(this) == Look.MONO
