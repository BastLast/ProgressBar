package com.bastlast.progressbar

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioManager
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.TextView
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.annotation.LayoutRes
import androidx.annotation.StringRes
import androidx.appcompat.app.AppCompatActivity
import androidx.core.net.toUri
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.core.view.children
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
        // The buttons of the phone turn the game up and down, even between two sounds
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    override fun onStart() {
        super.onStart()
        isLeft = false
        Sounds.enter(this)
    }

    override fun onPause() {
        super.onPause()
        isLeft = true
    }

    override fun onStop() {
        super.onStop()
        Sounds.leave()
    }

    /** What a button says when the finger lands on it. */
    protected open val touchSound = Sound.MENU

    /** Every sound of this screen goes through here: a level may keep some of them quiet. */
    open fun play(sound: Sound, speed: Float = 1f, share: Float = 1f) {
        if (!isLeft) {
            Sounds.play(this, sound, speed, share)
        }
    }

    /** Android may take a second to stop a screen that was left. */
    private var isLeft = false

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN || event.actionMasked == MotionEvent.ACTION_POINTER_DOWN) {
            val touched = window.decorView.clickableAt(event.getX(event.actionIndex).toInt(), event.getY(event.actionIndex).toInt())
            if (touched != null && touched.isEnabled && touched.hasOnClickListeners()) {
                play(touchSound)
            }
        }
        return super.dispatchTouchEvent(event)
    }

    /** The view a touch of the window would press. */
    private fun View.clickableAt(x: Int, y: Int): View? {
        val place = IntArray(2).also(::getLocationInWindow)
        if (!isVisible || x !in place[0] until place[0] + width || y !in place[1] until place[1] + height) {
            return null
        }
        return (this as? ViewGroup)?.children?.toList()?.asReversed()?.firstNotNullOfOrNull { it.clickableAt(x, y) } ?: takeIf { isClickable }
    }

    /** Painted again when another look was chosen meanwhile. What was achieved on the screen before is sent from here. */
    override fun onResume() {
        super.onResume()
        isLeft = false
        if (look != Look.of(this)) {
            recreate()
        }
        Achievements.send(this)
        countAchievements()
    }

    /** Tells of Google Play Games in this [box], once; nothing starts unless the player says yes. */
    protected fun offerAchievements(box: View) {
        Achievements.offered(this)
        ask(box, R.string.offer_achievements) {
            Achievements.turnOn(this) { connected ->
                if (connected) countAchievements() else sayGoogleIsSilent()
            }
        }
    }

    /** What a question is asked in, over a screen that has no place for one. */
    protected fun veil(): View = FrameLayout(this).apply {
        id = R.id.question
        setBackgroundColor(VEIL)
        isClickable = true
        layoutInflater.inflate(R.layout.question, this)
        addContentView(this, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
    }

    protected fun ask(box: View, @StringRes question: Int, agreed: () -> Unit) {
        box.findViewById<TextView>(R.id.question_text).setText(question)
        box.findViewById<TextView>(R.id.no).apply {
            setText(R.string.offer_no)
            setOnClickListener { box.isVisible = false }
        }
        box.findViewById<TextView>(R.id.yes).apply {
            setText(R.string.offer_yes)
            isVisible = true
            setOnClickListener {
                box.isVisible = false
                agreed()
            }
        }
        box.isVisible = true
    }

    /** The card of the menu and of the end screen; without the services of Google there is none. */
    private fun countAchievements() {
        findViewById<View>(R.id.achievements_card)?.isVisible = Achievements.canBeOn(this)
        findViewById<TextView>(R.id.achievements_count)?.text = getString(R.string.achievements_count, Achievements.countEarned(this), Achievement.entries.size)
    }

    /** The same card, and the button of the settings. */
    fun openAchievements(view: View) = openGames(view, Achievements::list)

    /** The button of the run. */
    fun openRanking(view: View) = openGames(view, Achievements::ranking)

    private fun openGames(view: View, find: (Activity, (Intent?) -> Unit) -> Unit) {
        view.isEnabled = false
        find(this) { screen ->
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

    private companion object {
        const val VEIL = 0x99000000.toInt()
    }
}
