package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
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
import android.view.MotionEvent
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
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.content.getSystemService
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.BreakSign
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.Hard
import com.bastlast.progressbar.HardSigns
import com.bastlast.progressbar.Hardcore
import com.bastlast.progressbar.Look
import com.bastlast.progressbar.Mode
import com.bastlast.progressbar.Patience
import com.bastlast.progressbar.Payment
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Run
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Screen
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import com.bastlast.progressbar.TheShop
import com.bastlast.progressbar.Tokens
import com.bastlast.progressbar.isCalm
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

    /** How it is played: the level of the game, or its version of the HARDCORE mode. */
    val mode by lazy { Mode.of(intent) }
    val isHard get() = mode.isHard

    /** Whether it has just been lost, in the HARDCORE mode: it is about to start again. */
    var isFallen = false
        private set

    /** Whether it starts again after a fall: nothing then comes in, all is already there. */
    val startsOver by lazy { intent.getBooleanExtra(STARTS_OVER, false) }

    /** Whether it is played against the clock, as part of a run. */
    protected val inRun by lazy { !isHard && Run.isPlaying(this, javaClass.id) }
    private val patience by lazy { Patience(this, javaClass.id, isHard) }
    private var moved: SensorEventListener? = null
    private val question: View by lazy { findViewById(R.id.question) }
    protected var clues = 0
        private set

    /** How many clues belong to the way of the level: reading them does not count as being helped. */
    protected open val freeClues = 0

    /** Whether it takes something the player may not have at hand: it can then be passed over soon, and for free. */
    protected open val needsAnObject = false

    /** While the player is being asked something, the level holds its breath. */
    internal val asking get() = question.isVisible

    /** What a level opens with is no step: it is neither sung nor felt. */
    private var isOpen = false

    protected val bar: ProgressBar by lazy { findViewById(R.id.bar) }
    private val curtain: View by lazy { findViewById(R.id.curtain) }
    protected val number: TextView by lazy { findViewById(R.id.number) }
    private val index by lazy { LEVELS.indexOf(javaClass) + 1 }

    override val palette get() = index

    override fun dress() = if (isHard) Hardcore.dress(theme, look, index) else super.dress()

    override val touchSound = Sound.PRESS

    /** What the bar sings when it goes up. */
    protected open val stepSound = Sound.STEP
    private val scale = Scale()

    /** Whether a step of the bar is felt: not where the hand has something else to feel, nor where the phone would feel itself. */
    protected open val isStepFelt = true

    /** How full the bar is; reaching 100 wins the level. */
    protected var filled = 0
        set(value) {
            if (won || isFallen || asking) {
                return
            }
            val before = field
            field = value.coerceIn(0, FULL)
            val loudness = scale.climb(before, field)
            if (isOpen && field - before >= Scale.LEAP) {
                swell()
            }
            if (isOpen && loudness != null && field < FULL) {
                play(stepSound, Scale.speed(field), loudness)
            }
            // Only a step is animated: what fills at each picture would start its animation again each time, and never be seen to move
            bar.setProgress(field, abs(field - before) >= Scale.LEAP)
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
        if (isHard) layFuse(savedInstanceState)
        if (savedInstanceState == null) {
            if (!isHard) Achievements.open(this, javaClass.id)
            if (!startsOver) findViewById<View>(R.id.level).doOnLayout { enter() }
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
        if (isHard) {
            fall()
            return
        }
        if (filled > 0) {
            shake()
        }
        filled = 0
    }

    /** What a mistake is: every one shakes the bar, once. */
    protected fun shake() {
        if (!won && !asking && !isHard) {
            Achievements.mistake(this)
            TheShop.count(this)
        }
        tremble()
        play(Sound.FAIL)
    }

    /** The shake of a mistake, for what is none. */
    protected fun tremble() {
        bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        bar.animate().translationX(SHAKE_PX).setInterpolator(CycleInterpolator(3f)).setDuration(SHAKE_MS)
            .withEndAction { bar.translationX = 0f }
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
                if (!asking) action()
                if (!won) {
                    handler.postDelayed(this, milliseconds)
                }
            }
        }
    }

    /** Later, unless the player leaves meanwhile; once what they are being asked is answered. */
    protected fun after(milliseconds: Long, action: () -> Unit) {
        handler.postDelayed({ if (asking) after(CLOCK_MS, action) else action() }, milliseconds)
    }

    override fun onResume() {
        super.onResume()
        isOpen = true
        if (won) {
            openNext()
            return
        }
        if (isFallen) {
            startOver()
            return
        }
        repeated.forEach(handler::post)
        if (isHard) {
            resumeHard()
            return
        }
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
        if (isNumberInTheCorner()) {
            findViewById<View>(R.id.clock).updateLayoutParams<ConstraintLayout.LayoutParams> {
                startToStart = ConstraintLayout.LayoutParams.UNSET
                endToEnd = ConstraintLayout.LayoutParams.PARENT_ID
                marginEnd = bar.left
            }
        }
    }

    private fun isNumberInTheCorner() = number.left < bar.left + bar.width / 4 && number.top < bar.height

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
        if (mode == Mode.CLIMB && !won) Hard.stopClock(this)
        if (!isHard) patience.save()
        // The screen under this one is shown before this one is stopped
        if (isFinishing) goAway()
        if (inRun && !won) {
            Run.stopClock(this)
        }
        moved?.let { getSystemService<SensorManager>()?.unregisterListener(it) }
    }

    /** What is told of this level, from where to look to what to think of. */
    protected open fun clues(): List<String> = javaClass.hints(this)

    /** A player who has searched for a while is offered a clue, then a plainer one, and the way out. */
    open fun help(view: View) {
        if (won || asking || clues >= clues().size) {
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
        if (isHeard && clues >= freeClues && !isHard) {
            Achievements.readHint(this)
            TheShop.count(this)
        }
        val hints = clues()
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
        clues = read.coerceAtMost(clues().size) - 1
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
        won || isFallen || asking -> Unit
        isHard -> ask(getString(R.string.hard_skip, Hard.cost(this, javaClass.id, isMissing)), ::passOverInClimb)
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
        if (isHard) {
            if (mode == Mode.CLIMB) Hard.passOver(this, javaClass.id, isMissing = true)
        } else if (inRun) {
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
        if (isHard) {
            winHard()
            return
        }
        if (inRun) {
            Run.leave(this, javaClass.id, isPassedOver = false)
        }
        Achievements.win(this, javaClass.id, look, clues > freeClues, patience.seconds)
        isNew = javaClass.id !in Progress.won(this)
        Progress.win(this, javaClass.id)
        val isTokenBack = Tokens.giveBack(this, javaClass.id)
        leave(Sound.WIN, if (isTokenBack) TOKEN_SHOWN_MS else 0) {
            if (isTokenBack) {
                after(TOKEN_AFTER_MS) {
                    play(Sound.TOKEN)
                    appear(findViewById(R.id.token_back))
                }
            }
        }
    }

    /** What comes over the win, [meanwhile], takes that much [longer]. */
    private fun leave(sound: Sound, longer: Long = 0, meanwhile: () -> Unit = {}) {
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
        overflow(longer, meanwhile)
    }

    /** Whether the win may leave the screen: a level whose screen nobody can see at that moment makes it wait. */
    protected open val isWinSeen = true

    private fun overflow(longer: Long, meanwhile: () -> Unit) {
        if (!isWinSeen) {
            after(FRAME_MS) { overflow(longer, meanwhile) }
            return
        }
        meanwhile()
        after(FILLING_MS) {
            curtain.isVisible = true
            curtain.animate().scaleX(1f).scaleY(1f).setDuration(CURTAIN_MS).setInterpolator(AccelerateInterpolator())
        }
        after(FILLING_MS + CURTAIN_MS + 40 + longer, ::openNext)
    }

    private fun openNext() {
        // The list of the levels to train on is under this screen
        if (mode != Mode.PRACTICE) {
            val next = if (isHard) Hard.goOn(this) else if (inRun) Run.after(this) else Progress.after(this, javaClass, isNew)
            startActivity(next.putExtra(FROM_A_WIN, true).putExtra(COLOUR_WON, if (isHeatNew) nextFill else paint(R.attr.fill)))
        }
        finish()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    // The HARDCORE mode, whatever the level

    /** A number of the level, as it is in the game and as it is in the HARDCORE mode. */
    protected fun <T> hard(base: T, hard: T): T = if (isHard) hard else base

    /** Seconds to win the hard version, once its fuse is lit. */
    protected open val fuse = Hardcore.FUSE_SECONDS

    /** A level where one counts in one's head has none: it would tell the time. What ends such a level is its own rule. */
    protected open val hasFuse = true

    /** What leaving the hard version does, once it was touched. */
    protected enum class WhenLeft { FALLS, BURNS, WAITS }

    /** Leaving is a fall; but where leaving is the level or its tool, the fuse only burns meanwhile, or waits. */
    protected open val whenLeft = WhenLeft.FALLS

    /** Whether the phone trembles at a fall: not where the hand is listening to it. */
    protected open val isFallFelt = true

    /** Where the level writes down what it has to remember: those of the two modes never mix. */
    protected fun keptIn(file: String): SharedPreferences = getSharedPreferences(if (isHard) "${Hard.FILE}_$file" else file, MODE_PRIVATE)

    /** An achievement won in the middle of a level; there is none in the HARDCORE mode. */
    protected fun earn(achievement: Achievement) {
        if (!isHard) Achievements.earn(this, achievement)
    }

    /**
     * The fault of a hard level: it starts again at once. The level is over from here on: whatever else goes wrong in the
     * same instant does not count. Does nothing in the game itself.
     */
    fun fall() {
        if (!asking) drop(counts = lived > Hardcore.GRACE_MS)
    }

    /** All has been done, and is only still to be seen: nothing can lose the level any more. */
    protected var isSettled = false

    private val signs by lazy { HardSigns(this) }
    private val fuseLasts by lazy { fuse * SECOND_MS * if (Hardcore.isPatient(this)) Hardcore.PATIENT else 1 }

    /** How long the level has been played and its fuse has burnt, in milliseconds. */
    @VisibleForTesting
    internal var lived = 0f
        private set
    private var burnt = 0f
    private var tickedAt = 0L

    /** Whether it was touched, or moved: until then it can be left for nothing. */
    private var isBegun = false
    private var isAway = false

    /** Whether what it takes is not at hand, rather than too hard. */
    private val isMissing get() = needsAnObject && Hard.fallsOn(this, javaClass.id) < Hardcore.CAP

    private fun layFuse(saved: Bundle?) {
        findViewById<ViewGroup>(R.id.level).addView(signs, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (SIGNS_DP * resources.displayMetrics.density).toInt()))
        signs.hasFuse = hasFuse
        // A screen made again goes on where it was; unless the game was killed meanwhile, which was a fall
        if (saved != null && (isChangingScreens || mode == Mode.PRACTICE)) {
            burnt = saved.getFloat(BURNT)
            lived = saved.getFloat(LIVED)
            isBegun = saved.getBoolean(BEGUN)
        }
        isChangingScreens = false
        if (mode != Mode.CLIMB) return
        signs.falls = Hard.total(this)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putFloat(BURNT, burnt)
        outState.putFloat(LIVED, lived)
        outState.putBoolean(BEGUN, isBegun)
    }

    override fun onStart() {
        super.onStart()
        isAway = false
        if (mode == Mode.CLIMB && whenLeft != WhenLeft.FALLS) {
            Hard.takeBurnt(this, javaClass.id, whenLeft == WhenLeft.BURNS)?.let { burnt = it.toFloat() }
        }
    }

    override fun onStop() {
        super.onStop()
        if (isHard && isChangingConfigurations) isChangingScreens = true else goAway()
    }

    /** Away from the level: that is a fall, once it was touched. */
    private fun goAway() {
        if (!isHard || won || isFallen || isAway) {
            return
        }
        isAway = true
        if (whenLeft != WhenLeft.FALLS) {
            if (mode == Mode.CLIMB) Hard.keep(this, javaClass.id, burnt.toLong())
        } else if (isBegun) {
            isFallen = true
            if (mode == Mode.CLIMB) Hard.fall(this, javaClass.id)
        }
    }

    private fun resumeHard() {
        if (mode == Mode.CLIMB) {
            Hard.startClock()
            handler.post(::showHardWayOut)
            findViewById<View>(R.id.level).doOnLayout { signs.isOnTheRight = isNumberInTheCorner() }
        }
        tickedAt = SystemClock.uptimeMillis()
        handler.post(::burn)
    }

    private fun burn() {
        val now = SystemClock.uptimeMillis()
        // A phone that lags draws more slowly than time goes: the fuse waits for the drawing, as on the iPhone
        val passed = (now - tickedAt).toFloat().coerceAtMost(LONGEST_FRAME_MS)
        tickedAt = now
        if (!asking && !isSettled) {
            lived += passed
            if (lived > Hardcore.GRACE_MS && hasFuse) burnt += passed * haste
        }
        signs.burn(1 - burnt / fuseLasts, passed / SECOND_MS)
        if (filled > 0) begin()
        when {
            burnt >= fuseLasts -> drop(counts = true)
            !won && !isFallen -> handler.postDelayed(::burn, FRAME_MS)
        }
    }

    private fun begin() {
        if (!isHard || isBegun || won || isFallen || lived <= Hardcore.GRACE_MS) {
            return
        }
        isBegun = true
        if (mode == Mode.CLIMB && whenLeft == WhenLeft.FALLS) Hard.begin(this, javaClass.id)
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (isFallen) {
            return true
        }
        // Not the finger on the way back, nor one that the system takes away
        if (isHard && event.actionMasked == MotionEvent.ACTION_UP) {
            val back = Rect().also { findViewById<View>(R.id.back)?.getGlobalVisibleRect(it) }
            if (!back.contains(event.x.toInt(), event.y.toInt())) begin()
        }
        return super.dispatchTouchEvent(event)
    }

    /** The bar sings lower there. */
    override fun play(sound: Sound, speed: Float, share: Float) =
        super.play(sound, if (isHard && (sound == Sound.STEP || sound == Sound.WIN)) speed * Hardcore.lower else speed, share)

    private fun drop(counts: Boolean) {
        if (!isHard || won || isFallen || isSettled) {
            return
        }
        handler.removeCallbacksAndMessages(null)
        isFallen = true
        question.isVisible = false
        drain()
        if (counts) {
            val sign = BreakSign(this)
            findViewById<ViewGroup>(android.R.id.content).addView(sign)
            sign.snap()
            Sounds.playShort(this, Sound.FAIL, Hardcore.fallLower, Hardcore.FALL_LASTS_MS)
            if (isFallFelt) bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            val low = SINK_DP * resources.displayMetrics.density
            ObjectAnimator.ofFloat(number, View.TRANSLATION_Y, 0f, low, low, 0f).setDuration(SINK_MS).start()
            if (mode == Mode.CLIMB) {
                Hard.fall(this, javaClass.id)
                signs.falls = Hard.total(this)
                @Suppress("DEPRECATION")
                signs.announceForAccessibility(signs.contentDescription)
            }
        }
        handler.postDelayed(::startOver, Hardcore.REST_MS - OPENING_MS)
    }

    /** The colour of the bar runs out of it, downwards. */
    private fun drain() {
        val share = bar.progress / FULL.toFloat()
        bar.progress = 0
        // Where the level draws its own, there is nothing to run out of this one
        if (share == 0f || bar.width == 0 || !bar.isVisible) return
        val drop = View(this).apply {
            background = GradientDrawable().apply { setColor(paint(R.attr.fill)); cornerRadius = bar.height / 2f }
            x = bar.x
            y = bar.y
            elevation = bar.elevation
        }
        // Right over the bar: what hides it goes on hiding it
        val level = findViewById<ViewGroup>(R.id.level)
        level.addView(drop, level.indexOfChild(bar) + 1, ViewGroup.LayoutParams((bar.width * share).toInt().coerceAtLeast(1), bar.height))
        drop.animate().translationYBy(if (isCalm) 0f else DRAINED_DP * resources.displayMetrics.density).alpha(0f).setDuration(DRAIN_MS).interpolator = AccelerateInterpolator()
    }

    private fun startOver() {
        startActivity(mode.open(this, javaClass).putExtra(STARTS_OVER, true))
        finish()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    /** After too many falls, or soon where something may be lacking. */
    private fun showHardWayOut() {
        if (Hard.fallsOn(this, javaClass.id) >= Hardcore.CAP && lived > ENTRANCE_MS || needsAnObject && lived > Hardcore.MISSING_AFTER_MS) {
            findViewById<View>(R.id.hint).isVisible = false
            findViewById<View>(R.id.more).isVisible = false
            appear(findViewById(R.id.hints))
        } else {
            handler.postDelayed(::showHardWayOut, CLOCK_MS)
        }
    }

    private fun passOverInClimb() {
        Hard.passOver(this, javaClass.id, isMissing)
        leave(Sound.SKIP)
    }

    private fun winHard() {
        if (mode == Mode.CLIMB) Hard.win(this, javaClass.id)
        signs.isVisible = false
        leave(Sound.WIN, if (isHeatNew) HEAT_MS else 0) { if (isHeatNew) after(FILLING_MS + CURTAIN_MS, ::showNextHeat) }
    }

    /** Whether the next level of the climb burns hotter. */
    private val isHeatNew get() = mode == Mode.CLIMB && index < LEVELS.size && Hardcore.heat(index) != Hardcore.heat(index + 1) && look != Look.MONO
    private val nextFill get() = Hardcore.painted(this, index + 1).paint(R.attr.fill)

    /** Over the colour of the win, that of the levels to come: the only reward on the way. */
    private fun showNextHeat() {
        val next = View(this).apply {
            setBackgroundColor(nextFill)
            elevation = curtain.elevation + 1
            outlineProvider = null
            pivotY = bar.y + bar.height / 2f
            scaleY = 0f
        }
        findViewById<ViewGroup>(R.id.level).addView(next, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        next.animate().scaleY(1f).duration = HEAT_MS - 120
        play(Sound.TOKEN)
        next.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
    }

    companion object {
        /** How many times faster fuses burn: nobody wants to wait for a hundred of them in the tests. */
        @VisibleForTesting
        internal var haste = 1f

        /** Whether the screen is being made again, folded or unfolded, by a game that was not killed. */
        private var isChangingScreens = false
        private const val STARTS_OVER = "startsOver"
        private const val BURNT = "burnt"
        private const val LIVED = "lived"
        private const val BEGUN = "begun"
        private const val SIGNS_DP = 32
        private const val SINK_DP = 10
        private const val SINK_MS = 400L
        private const val DRAINED_DP = 44
        private const val DRAIN_MS = 300L

        /** What Android takes to open a screen, more or less. */
        private const val OPENING_MS = 120L
        private const val HEAT_MS = 520L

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

        /** As in Scene: a longer one counts for no more. */
        private const val LONGEST_FRAME_MS = 50f
        private const val CALM_MS = 3_000L
        private const val MOVED = 0.5f
        private const val OFFER_AFTER_MS = 700L
        private val OFFER_PLACES = 2..5
    }
}
