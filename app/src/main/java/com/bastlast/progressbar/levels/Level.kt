package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Property
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.ViewGroup
import android.view.animation.AccelerateInterpolator
import android.view.animation.CycleInterpolator
import android.view.animation.DecelerateInterpolator
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.annotation.LayoutRes
import androidx.annotation.StringRes
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.content.getSystemService
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.Patience
import com.bastlast.progressbar.Payment
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Run
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Screen
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.TheShop
import com.bastlast.progressbar.Tokens
import com.bastlast.progressbar.paint
import kotlin.math.abs

/**
 * A level: one progress bar, and its own way of filling it. Under the bar come its [controls], or a [sign]
 * hinting at what to do with the phone, or nothing at all.
 */
abstract class Level(@param:LayoutRes private val controls: Int = 0, @param:StringRes private val sign: Int = 0) : Screen(R.layout.activity_level) {
    private val handler = Handler(Looper.getMainLooper())
    private val repeated = mutableListOf<Runnable>()
    private var won = false

    /** Whether this level has just been won, or passed over, for the first time. */
    private var isNew = false

    /** Whether it is played against the clock, as part of a run. */
    private val inRun by lazy { Run.isPlaying(this, javaClass.id) }
    private val patience by lazy { Patience(this, javaClass.id) }
    private var moved: SensorEventListener? = null
    private val question: View by lazy { findViewById(R.id.question) }
    protected var clues = 0
        private set

    /** How many clues belong to the way of the level: reading them does not count as being helped. */
    protected open val freeClues = 0

    /** Whether it takes something the player may not have at hand: it can then be passed over soon, and for free. */
    protected open val needsAnObject = false

    /** While the player is being asked something, the level holds its breath. */
    private val asking get() = question.isVisible

    protected val bar: ProgressBar by lazy { findViewById(R.id.bar) }
    private val curtain: View by lazy { findViewById(R.id.curtain) }
    protected val number: TextView by lazy { findViewById(R.id.number) }
    private val index by lazy { LEVELS.indexOf(javaClass) + 1 }

    override val palette get() = index

    override val touchSound = Sound.PRESS

    /** What the bar sings when it goes up. */
    protected open val stepSound = Sound.STEP
    private val scale = Scale()

    /** Whether a step of the bar is felt: not where the hand has something else to feel, nor where the phone would feel itself. */
    protected open val isStepFelt = true

    /** How full the bar is; reaching 100 wins the level. */
    protected var filled = 0
        set(value) {
            if (won || asking) {
                return
            }
            val before = field
            field = value.coerceIn(0, FULL)
            if (field - before >= Scale.LEAP) {
                swell()
            }
            val loudness = scale.climb(before, field)
            if (loudness != null && field < FULL) {
                play(stepSound, Scale.speed(field), loudness)
            }
            bar.setProgress(field, true)
            if (field == FULL) {
                win()
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.text = index.toString()
        findViewById<View>(R.id.clock).isVisible = inRun
        if (controls != 0) {
            layoutInflater.inflate(controls, findViewById<ViewGroup>(R.id.controls))
        }
        if (sign != 0) {
            findViewById<TextView>(R.id.sign).setText(sign)
        }
        if (savedInstanceState == null) {
            Achievements.open(this, javaClass.id)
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
        if (won || asking) {
            return
        }
        if (filled > 0) {
            shake()
        }
        filled = 0
    }

    /** What a mistake is: every one shakes the bar, once. */
    protected fun shake() {
        if (!won && !asking) {
            Achievements.mistake(this)
            TheShop.count(this)
        }
        bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        bar.animate().translationX(SHAKE_PX).setInterpolator(CycleInterpolator(3f)).setDuration(SHAKE_MS)
            .withEndAction { bar.translationX = 0f }
        play(Sound.FAIL)
    }

    /** The bar thickens for an instant when it takes a step; what fills it little by little leaves it still. */
    private fun swell() {
        if (isStepFelt) {
            bar.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        }
        ObjectAnimator.ofFloat(bar, View.SCALE_Y, 1f, SWOLLEN, 1f).setDuration(SWELL_MS).start()
    }

    /**
     * A slow movement repeated while the level is on screen, to hint at the gesture. The [values] start and end
     * at rest, so that it never jumps. Not an animation of Android: it would stand still for who turned those off,
     * and the hint with it.
     */
    protected fun idle(view: View, property: Property<View, Float>, milliseconds: Long, vararg values: Float) {
        val start by lazy { SystemClock.uptimeMillis() + ENTRANCE_MS }
        every(FRAME_MS) {
            val time = SystemClock.uptimeMillis() - start
            if (time >= 0) {
                val place = time % milliseconds * (values.size - 1f) / milliseconds
                val step = place.toInt().coerceAtMost(values.size - 2)
                property.set(view, values[step] + (values[step + 1] - values[step]) * (place - step))
            }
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
        if (inRun) {
            Run.startClock()
            showClock()
            findViewById<View>(R.id.level).doOnLayout { placeClock() }
        }
        if (needsAnObject) after(WAY_OUT_MS, ::showWayOut)
        after(if (inRun) HELP_IN_RUN_MS else helpDelay()) { if (clues == 0 && !needsAnObject) callAttention(findViewById(R.id.help)) }
        after(ENTRANCE_MS + 100, ::showCluesAgain)
        patience.stir()
        after(SECOND_MS, ::waitWithThem)
        listenToMoves()
        // Only in the first levels, where nothing depends on the bars of Android nor on staying in the game
        if (!inRun && index in OFFER_PLACES && TheShop.hasAnOffer(this)) {
            after(OFFER_AFTER_MS) { if (!won && !asking) TheShop.offer(this, question) }
        }
    }

    /** Who comes back to a level does not wait for its clues all over again. */
    private fun helpDelay() = if (javaClass.id in Progress.won(this)) HELP_AFTER_MS else (HELP_AFTER_MS - patience.seconds * SECOND_MS).coerceAtLeast(HELP_BACK_MS)

    /** On the left, but where a level has its number up there: then it is on the right of all, beyond a bar cut short. */
    private fun placeClock() {
        if (number.left < bar.left + bar.width / 4 && number.top < bar.height) {
            findViewById<View>(R.id.clock).updateLayoutParams<ConstraintLayout.LayoutParams> {
                startToStart = ConstraintLayout.LayoutParams.UNSET
                endToEnd = ConstraintLayout.LayoutParams.PARENT_ID
                marginEnd = bar.left
            }
        }
    }

    private fun showClock() {
        findViewById<TextView>(R.id.clock).text = Run.write(Run.elapsed(this))
        if (!won) {
            after(CLOCK_MS, ::showClock)
        }
    }

    private fun waitWithThem() {
        patience.tick()
        if (patience.isOver && !patience.asked && patience.untouchedFor > CALM_MS && hasWindowFocus() && !isBehind()) {
            patience.asked = true
            ask(getString(R.string.stuck) + "\n" + skipQuestion(), ::passOver)
        }
        if (!won) {
            after(SECOND_MS, ::waitWithThem)
        }
    }

    /** A phone held in the hand never lies perfectly still. */
    private fun listenToMoves() {
        val sensors = getSystemService<SensorManager>() ?: return
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        moved = object : SensorEventListener {
            private var last = FloatArray(3)

            override fun onSensorChanged(event: SensorEvent) {
                if (last.indices.any { abs(event.values[it] - last[it]) > MOVED }) {
                    last = event.values.clone()
                    patience.move()
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
        }.also { sensors.registerListener(it, sensor, SensorManager.SENSOR_DELAY_NORMAL) }
    }

    override fun onUserInteraction() {
        super.onUserInteraction()
        patience.stir()
    }

    override fun onPause() {
        super.onPause()
        handler.removeCallbacksAndMessages(null)
        patience.save()
        if (inRun && !won) {
            Run.stopClock(this)
        }
        moved?.let { getSystemService<SensorManager>()?.unregisterListener(it) }
    }

    /** A player who has searched for a while is offered a clue, then a plainer one, and the way out. */
    open fun help(view: View) {
        if (won || asking) {
            return
        }
        // One read already is shown again at once
        if (clues < patience.cluesRead) {
            showHint()
            return
        }
        ask(getString(if (clues == 0) R.string.hint_sure else R.string.hint_sure_again), ::showHint, getString(R.string.hint_yes))
    }

    protected open fun showHint() = showHint(isHeard = true)

    private fun showHint(isHeard: Boolean) {
        if (isHeard && clues >= freeClues) {
            Achievements.readHint(this)
            TheShop.count(this)
        }
        val hints = javaClass.hints(this)
        // The bar of a few levels is higher than elsewhere: less is written, side by side
        val isCramped = bar.top < findViewById<View>(R.id.level).height / 3
        findViewById<LinearLayout>(R.id.ways).run {
            orientation = if (isCramped) LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
            showDividers = if (isCramped) LinearLayout.SHOW_DIVIDER_MIDDLE else LinearLayout.SHOW_DIVIDER_NONE
        }
        // The one before stays in sight, paler: each clue follows from the last
        findViewById<TextView>(R.id.hint_before).run {
            text = hints.getOrNull(clues - 1)
            isVisible = clues > 0 && !isCramped
        }
        findViewById<TextView>(R.id.hint).run {
            text = hints[clues++]
            isVisible = true
        }
        patience.cluesRead = clues
        findViewById<TextView>(R.id.more).run {
            setText(R.string.more_help)
            isVisible = clues < hints.size
        }
        findViewById<View>(R.id.help).isVisible = false
        appear(findViewById(R.id.hints))
        if (isHeard) {
            play(Sound.HINT)
        }
    }

    /** Who comes back to a level finds the clues read there as they were left. */
    private fun showCluesAgain() {
        val read = patience.cluesRead
        if (won || inRun || clues > 0 || read == 0 || freeClues > 0 || javaClass.id in Progress.won(this)) {
            return
        }
        clues = read.coerceAtMost(javaClass.hints(this).size) - 1
        showHint(isHeard = false)
    }

    /** The way out alone, with the clue still to be asked for. */
    private fun showWayOut() {
        if (won || clues > 0) {
            return
        }
        findViewById<View>(R.id.hint).isVisible = false
        findViewById<TextView>(R.id.more).setText(R.string.help)
        appear(findViewById(R.id.hints))
    }

    /** Small and in a corner, the "?" says that it has come. */
    private fun callAttention(help: View) {
        if (help.isVisible) {
            return
        }
        appear(help)
        after(ENTRANCE_MS + 80) { ObjectAnimator.ofFloat(help, View.TRANSLATION_Y, 0f, -ENTRANCE_PX, 0f, -ENTRANCE_PX / 3, 0f).setDuration(CALL_MS).start() }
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

    /** Won or passed over already: there is nothing left to pay. */
    private fun isBehind() = javaClass.id in Progress.won(this) || javaClass.id in Progress.skipped(this)

    fun skip(view: View) = when {
        won || asking -> Unit
        inRun -> ask(getString(R.string.run_skip, Run.write(Run.PENALTY_MS).substringBefore('.')), ::passOverInRun)
        isBehind() -> leave(Sound.SKIP)
        needsAnObject || Tokens.left(this) > 0 || patience.isOver -> ask(skipQuestion(), ::passOver)
        else -> askToWinOneBack()
    }

    /** No token left: the way to the first level that holds one. */
    private fun askToWinOneBack() {
        val lent = Progress.skipped(this).filterValues { it == Payment.TOKEN }.keys - Progress.won(this)
        val place = LEVELS.indexOfFirst { it.id in lent }
        if (place < 0) {
            ask(getString(R.string.no_token), null)
            return
        }
        ask(getString(R.string.no_token), {
            startActivity(Intent(this, LEVELS[place]))
            finish()
        }, getString(R.string.go_to_level, place + 1))
    }

    private fun skipQuestion() = Tokens.left(this).let { if (it > 0 && !needsAnObject) getString(R.string.skip_for_a_token, it) else getString(R.string.skip_for_free) }

    private fun passOver() {
        val payment = if (Tokens.left(this) > 0 && !needsAnObject) Payment.TOKEN else Payment.FREE
        if (payment == Payment.TOKEN) {
            Tokens.spend(this)
        }
        isNew = true
        Progress.skip(this, javaClass.id, payment)
        leave(Sound.SKIP)
    }

    private fun passOverInRun() {
        Run.leave(this, javaClass.id, isPassedOver = true)
        leave(Sound.SKIP)
    }

    /** What the level needs is missing after all: it gives way to the next one, at no cost. */
    protected fun giveWay() {
        if (inRun) {
            Run.leave(this, javaClass.id, isPassedOver = false)
        } else if (!isBehind()) {
            isNew = true
            Progress.skip(this, javaClass.id, Payment.FREE)
        }
        openNext()
    }

    /** Asked within the level: a window of its own would bring the bars of Android back. */
    private fun ask(text: String, yes: (() -> Unit)?, yesLabel: String = getString(R.string.skip_yes)) {
        currentFocus?.let {
            it.clearFocus()
            WindowCompat.getInsetsController(window, it).hide(WindowInsetsCompat.Type.ime())
        }
        findViewById<TextView>(R.id.question_text).text = text
        findViewById<TextView>(R.id.yes).apply {
            this.text = yesLabel
            isVisible = yes != null
            setOnClickListener {
                question.isVisible = false
                yes?.invoke()
            }
        }
        findViewById<TextView>(R.id.no).apply {
            setText(R.string.keep_searching)
            setOnClickListener { question.isVisible = false }
        }
        appear(question)
    }

    /** The full bar is the reward of the game: it is given time to be seen, then overflows. */
    private fun win() {
        if (inRun) {
            Run.leave(this, javaClass.id, isPassedOver = false)
        }
        Achievements.win(this, javaClass.id, look, clues > freeClues, patience.seconds)
        isNew = javaClass.id !in Progress.won(this)
        Progress.win(this, javaClass.id)
        val isTokenBack = Tokens.giveBack(this, javaClass.id)
        leave(Sound.WIN, if (isTokenBack) TOKEN_SHOWN_MS else 0)
        if (isTokenBack) {
            after(TOKEN_AFTER_MS) {
                play(Sound.TOKEN)
                appear(findViewById(R.id.token_back))
            }
        }
    }

    private fun leave(sound: Sound, longer: Long = 0) {
        won = true
        play(sound)
        bar.setProgress(FULL, true)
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
        after(FILLING_MS + CURTAIN_MS + 40 + longer, ::openNext)
    }

    private fun openNext() {
        val next = if (inRun) Run.after(this) else Progress.after(this, javaClass, isNew)
        startActivity(next.putExtra(FROM_A_WIN, true).putExtra(COLOUR_WON, paint(R.attr.fill)))
        finish()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    companion object {
        const val FULL = 100

        /** Between two pictures of what moves by the clock of the level. */
        const val FRAME_MS = 16L
        private const val FROM_A_WIN = "fromAWin"
        private const val COLOUR_WON = "colourWon"
        private const val FILLING_MS = 260L
        private const val CURTAIN_MS = 260L
        private const val ENTRANCE_MS = 320L
        private const val ENTRANCE_PX = 36f
        private const val CALL_MS = 500L
        private const val SHAKE_PX = 24f
        private const val SHAKE_MS = 280L
        private const val SWOLLEN = 2.2f
        private const val SWELL_MS = 200L
        private const val HOP = 1.15f
        private const val TOKEN_AFTER_MS = 480L
        private const val TOKEN_SHOWN_MS = 1_000L
        private const val HELP_AFTER_MS = 60_000L
        private const val HELP_BACK_MS = 3_000L
        private const val WAY_OUT_MS = 15_000L
        private const val HELP_IN_RUN_MS = 15_000L
        private const val CLOCK_MS = 100L
        private const val SECOND_MS = 1_000L
        private const val CALM_MS = 3_000L
        private const val MOVED = 0.5f
        private const val OFFER_AFTER_MS = 700L
        private val OFFER_PLACES = 2..5
    }
}
