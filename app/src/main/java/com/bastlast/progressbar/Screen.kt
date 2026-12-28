package com.bastlast.progressbar

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.TextView
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.annotation.LayoutRes
import androidx.appcompat.app.AppCompatActivity
import androidx.core.net.toUri
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.core.view.isVisible

/** A screen of the game: painted from edge to edge, without the system bars. */
abstract class Screen(@LayoutRes private val layout: Int) : AppCompatActivity() {

    /** The look this screen is painted with. */
    protected lateinit var look: Look
        private set

    /** The level whose colour this screen wears; 0 is the menu. */
    protected open val palette = 0

    private val list = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {}

    override fun onCreate(savedInstanceState: Bundle?) {
        look = Look.of(this)
        look.dress(theme, palette)
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        setContentView(layout)
    }

    /** Painted again when another look was chosen meanwhile. What was achieved on the screen before is sent from here. */
    override fun onResume() {
        super.onResume()
        if (look != Look.of(this)) {
            recreate()
        }
        Achievements.send(this)
        countAchievements()
    }

    /** The card of the menu and of the end screen; without the services of Google there is none. */
    private fun countAchievements() {
        findViewById<View>(R.id.achievements_card)?.isVisible = Achievements.canBeOn(this)
        findViewById<TextView>(R.id.achievements_count)?.text = getString(R.string.achievements_count, Achievements.countEarned(this), Achievement.entries.size)
    }

    /** The same card, and the button of the settings. */
    fun openAchievements(view: View) {
        view.isEnabled = false
        Achievements.list(this) { screen ->
            view.isEnabled = true
            when {
                isDestroyed -> Unit
                screen == null -> sayGoogleIsSilent()
                else -> list.launch(screen)
            }
        }
    }

    protected fun sayGoogleIsSilent() = Toast.makeText(this, R.string.play_games_silent, Toast.LENGTH_SHORT).show()

    /** The card of the menu and of the end screen. */
    fun openCrownicles(view: View) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, getString(R.string.crownicles_url).toUri()))
        } catch (_: ActivityNotFoundException) {
            // A phone without any browser: there is nowhere to go
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            WindowCompat.getInsetsController(window, window.decorView).apply {
                systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                hide(WindowInsetsCompat.Type.systemBars())
            }
        }
    }
}
