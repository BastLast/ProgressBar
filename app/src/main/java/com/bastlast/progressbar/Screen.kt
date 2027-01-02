package com.bastlast.progressbar

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.util.DisplayMetrics
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.annotation.LayoutRes
import androidx.annotation.StringRes
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.getSystemService
import androidx.core.net.toUri
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.core.view.children
import androidx.core.view.isVisible
import kotlin.math.max
import kotlin.math.min

/** A screen of the game: painted from edge to edge, without the system bars. */
abstract class Screen(@LayoutRes private val layout: Int) : AppCompatActivity() {

    /** The look this screen is painted with. */
    protected lateinit var look: Look
        private set

    /** The look this screen has to be painted with: that of the player, but where the colours matter to what it shows. */
    protected open fun lookNow(): Look = Look.of(this)

    /** The level whose colour this screen wears; 0 is the menu. */
    protected open val palette = 0

    /** Puts on the colours of this screen. */
    protected open fun dress() = look.dress(theme, palette)

    /** Opens a screen of the shop over this one. */
    internal val visit = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {}

    /** On a small phone everything is a little smaller, rather than one thing over another: the drawings shrink, and so do the buttons on them. */
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        val whole = DisplayMetrics()
        @Suppress("DEPRECATION")
        base.getSystemService<WindowManager>()?.defaultDisplay?.getRealMetrics(whole) ?: return
        val share = min(max(whole.widthPixels, whole.heightPixels) / LEAST_WIDE, min(whole.widthPixels, whole.heightPixels) / LEAST_HIGH) / whole.density
        if (share >= 1) return
        applyOverrideConfiguration(Configuration().apply {
            // 0 leaves the size of the letters to the player
            fontScale = 0f
            densityDpi = (whole.densityDpi * share).toInt()
        })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        look = lookNow()
        dress()
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        setContentView(layout)
        // One screen takes the place of another at once: what moves between two levels is the colour of the win
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(OVERRIDE_TRANSITION_OPEN, 0, 0)
            overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, 0, 0)
        }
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

    /** Painted again when another look was chosen meanwhile. */
    override fun onResume() {
        super.onResume()
        isLeft = false
        if (look != lookNow()) {
            recreate()
        }
        TheShop.show(this)
    }

    /** The small arrow of the corner; who came straight here finds the menu. */
    fun goBack(@Suppress("UNUSED_PARAMETER") view: View) {
        if (isTaskRoot) {
            startActivity(Intent(this, MainActivity::class.java))
        }
        finish()
    }

    /** What a question is asked in, over a screen that has no place for one. */
    internal fun veil(): View = FrameLayout(this).apply {
        id = R.id.question
        setBackgroundColor(VEIL)
        isClickable = true
        layoutInflater.inflate(R.layout.question, this)
        addContentView(this, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
    }

    internal fun ask(box: View, @StringRes question: Int, agreed: () -> Unit) {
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

    internal fun surprise(surprise: Surprise) {
        play(Sound.TOKEN)
        when (surprise) {
            Surprise.BANANAS -> addContentView(BananaRain(this), ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            Surprise.CROWNICLES -> veil().let { box ->
                ask(box, R.string.code_crownicles) { openCrownicles(box) }
                box.findViewById<TextView>(R.id.yes).setText(R.string.crownicles_site)
                box.findViewById<TextView>(R.id.no).setText(R.string.back)
            }
        }
    }

    /** The card of the end screen: the menu, turned to the HARDCORE mode. */
    fun openHardcore(view: View) {
        Hard.show(this, true)
        startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
    }

    /** The card of the menu and of the end screen. */
    fun openCrownicles(view: View) = browse(R.string.crownicles_url)

    fun openDiscord(view: View) = browse(R.string.discord_url)

    private fun browse(@StringRes address: Int) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, getString(address).toUri()))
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
        /** In dp, what the screens are drawn for. */
        const val LEAST_WIDE = 820f
        const val LEAST_HIGH = 384f
        const val VEIL = 0x99000000.toInt()
    }
}
