package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Property
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.ViewGroup
import android.view.animation.AccelerateInterpolator
import android.view.animation.CycleInterpolator
import android.view.animation.DecelerateInterpolator
import android.view.animation.LinearInterpolator
import android.widget.ProgressBar
import android.widget.TextView
import androidx.annotation.LayoutRes
import androidx.annotation.StringRes
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Screen
import com.bastlast.progressbar.paint

/**
 * A level: one progress bar, and its own way of filling it. Under the bar come its [controls], or a [sign]
 * hinting at what to do with the phone, or nothing at all.
 */
abstract class Level(@param:LayoutRes private val controls: Int = 0, @param:StringRes private val sign: Int = 0) : Screen(R.layout.activity_level) {
    private val handler = Handler(Looper.getMainLooper())
    private val repeated = mutableListOf<Runnable>()
    private val idles = mutableListOf<ObjectAnimator>()
    private var won = false

    protected val bar: ProgressBar by lazy { findViewById(R.id.bar) }
    private val curtain: View by lazy { findViewById(R.id.curtain) }
    protected val number: TextView by lazy { findViewById(R.id.number) }
    private val index by lazy { LEVELS.indexOf(javaClass) + 1 }

    override val palette get() = index

    /** How full the bar is; reaching 100 wins the level. */
    protected var filled = 0
        set(value) {
            if (won) {
                return
            }
            val before = field
            field = value.coerceIn(0, FULL)
            if (field - before >= FELT_STEP) {
                swell()
            }
            bar.setProgress(field, true)
            if (field == FULL) {
                win()
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.text = index.toString()
        if (controls != 0) {
            layoutInflater.inflate(controls, findViewById<ViewGroup>(R.id.controls))
        }
        if (sign != 0) {
            findViewById<TextView>(R.id.sign).setText(sign)
        }
        if (savedInstanceState == null) {
            findViewById<View>(R.id.level).doOnLayout { enter() }
        }
    }

    /** The colour of the level just won shrinks back into a bar, then the rest of the screen comes in. */
    private fun enter() {
        if (intent.getBooleanExtra(FROM_A_WIN, false)) {
            curtain.setBackgroundColor(intent.getIntExtra(COLOUR_WON, paint(R.attr.fill)))
            curtain.isVisible = true
            centreCurtainOnBar()
            curtain.animate().scaleX(bar.width.toFloat() / curtain.width).scaleY(0f).setDuration(CURTAIN_MS).setInterpolator(DecelerateInterpolator()).withEndAction { curtain.isVisible = false }
        } else {
            bar.scaleX = 0f
            bar.animate().scaleX(1f).duration = ENTRANCE_MS
        }
        number.alpha = 0f
        number.translationY = -ENTRANCE_PX
        number.animate().alpha(1f).translationY(0f).duration = ENTRANCE_MS
        listOf(R.id.controls, R.id.sign).map { findViewById<View>(it) }.forEach {
            it.alpha = 0f
            it.translationY = ENTRANCE_PX
            it.animate().alpha(1f).translationY(0f).duration = ENTRANCE_MS
        }
    }

    private fun centreCurtainOnBar() {
        curtain.pivotX = curtain.width / 2f
        curtain.pivotY = bar.y + bar.height / 2f
    }

    /** What the buttons of the level do: they all name it in their layout. */
    open fun press(view: View) = Unit

    /** Empties the bar with a shake, so a mistake is felt as one. */
    protected fun fail() {
        if (won) {
            return
        }
        if (filled > 0) {
            shake()
        }
        filled = 0
    }

    protected fun shake() {
        bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        bar.animate().translationX(SHAKE_PX).setInterpolator(CycleInterpolator(3f)).setDuration(SHAKE_MS)
            .withEndAction { bar.translationX = 0f }
    }

    /** The bar thickens for an instant when it takes a step; what fills it little by little leaves it still. */
    private fun swell() {
        ObjectAnimator.ofFloat(bar, View.SCALE_Y, 1f, SWOLLEN, 1f).setDuration(SWELL_MS).start()
    }

    /**
     * A slow movement repeated while the level is on screen, to hint at the gesture. The [values] start and end
     * at rest, so that it never jumps.
     */
    protected fun idle(view: View, property: Property<View, Float>, milliseconds: Long, vararg values: Float) {
        idles += ObjectAnimator.ofFloat(view, property, *values).apply {
            duration = milliseconds
            startDelay = ENTRANCE_MS
            interpolator = LinearInterpolator()
            repeatCount = ValueAnimator.INFINITE
        }
    }

    protected fun idleSign(property: Property<View, Float>, milliseconds: Long, vararg values: Float) =
        idle(findViewById(R.id.sign), property, milliseconds, *values)

    /** Runs an action regularly, only while the level is on screen. */
    protected fun every(milliseconds: Long, action: () -> Unit) {
        repeated += object : Runnable {
            override fun run() {
                action()
                if (!won) {
                    handler.postDelayed(this, milliseconds)
                }
            }
        }
    }

    protected fun after(milliseconds: Long, action: () -> Unit) {
        handler.postDelayed(action, milliseconds)
    }

    override fun onResume() {
        super.onResume()
        if (won) {
            openNext()
            return
        }
        repeated.forEach(handler::post)
        idles.forEach(ObjectAnimator::start)
        after(HELP_AFTER_MS) { appear(findViewById(R.id.help)) }
    }

    override fun onPause() {
        super.onPause()
        handler.removeCallbacksAndMessages(null)
        idles.forEach(ObjectAnimator::cancel)
    }

    /** A player who has searched for a while is offered a clue, then the way out. */
    fun help(view: View) {
        view.isVisible = false
        findViewById<TextView>(R.id.hint).text = resources.getStringArray(R.array.hints)[index - 1]
        appear(findViewById(R.id.hints))
    }

    private fun appear(view: View) {
        if (view.isVisible) {
            return
        }
        view.isVisible = true
        view.alpha = 0f
        view.translationY = -ENTRANCE_PX
        view.animate().alpha(1f).translationY(0f).duration = ENTRANCE_MS
    }

    fun skip(view: View) {
        filled = FULL
    }

    /** The full bar is the reward of the game: it is given time to be seen, then overflows. */
    private fun win() {
        won = true
        Progress.unlock(this, index + 1)
        bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        listOf(View.SCALE_X, View.SCALE_Y).forEach {
            val size = it.get(number)
            ObjectAnimator.ofFloat(number, it, size, size * HOP, size).setDuration(FILLING_MS).start()
        }
        curtain.setBackgroundColor(paint(R.attr.fill))
        centreCurtainOnBar()
        curtain.scaleX = bar.width.toFloat() / curtain.width.coerceAtLeast(1)
        curtain.scaleY = bar.height.toFloat() / curtain.height.coerceAtLeast(1)
        after(FILLING_MS) {
            curtain.isVisible = true
            curtain.animate().scaleX(1f).scaleY(1f).setDuration(CURTAIN_MS).setInterpolator(AccelerateInterpolator())
        }
        after(FILLING_MS + CURTAIN_MS + 40, ::openNext)
    }

    private fun openNext() {
        startActivity(Progress.screenOf(this, index + 1).putExtra(FROM_A_WIN, true).putExtra(COLOUR_WON, paint(R.attr.fill)))
        finish()
    }

    companion object {
        const val FULL = 100
        private const val FROM_A_WIN = "fromAWin"
        private const val COLOUR_WON = "colourWon"
        private const val FILLING_MS = 260L
        private const val CURTAIN_MS = 260L
        private const val ENTRANCE_MS = 320L
        private const val ENTRANCE_PX = 36f
        private const val SHAKE_PX = 24f
        private const val SHAKE_MS = 280L
        private const val FELT_STEP = 5
        private const val SWOLLEN = 2.2f
        private const val SWELL_MS = 200L
        private const val HOP = 1.15f
        private const val HELP_AFTER_MS = 30_000L
    }
}
