package com.bastlast.progressbar.workshop

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.RectF
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.FrameLayout
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import com.bastlast.progressbar.TheShop
import kotlin.math.min

/**
 * Plays a made level: one of the shelf, alone or in its chain, or the one being made. It is none of the hundred: it
 * counts for no token and no run. What it is won with is told to the screen it was opened from.
 */
class MadeLevel : LevelPage() {
    private val item by lazy { shelf.find(intent.getStringExtra(ITEM)) }
    private val draft by lazy { if (intent.hasExtra(ITEM)) null else Draft.now }
    private val recipe by lazy { (draft?.recipe ?: item?.next) ?: Recipe() }
    override val colour get() = recipe.colour

    @VisibleForTesting
    internal lateinit var game: Play
        private set

    @VisibleForTesting
    internal lateinit var stage: LevelStage
        private set
    private lateinit var senses: Senses
    private var backdrop: Backdrop? = null
    private val inks by lazy { Inks.of(this, recipe.colour) }

    /** The level whose colour still covers the screen. */
    private var curtain: Curtain? = null
    private var isHere = false
    private var isLeft = false
    private var last = 0L
    private var waited = 0.0
    private var wonFor = 0.0
    private var leftAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (draft == null && item == null) {
            // Android closed the game meanwhile, and the level being made with it
            finish()
            return
        }
        val over = findViewById<ViewGroup>(android.R.id.content)
        over.clipChildren = false
        if (intent.hasExtra(COLOUR)) curtain = Curtain(this, intent.getIntExtra(COLOUR, 0)).also(over::addView)
        // The very shape of the screen tells how large the board is
        over.doOnLayout { open(over) }
    }

    /** As in the levels of the game, the sides are the level's too: the signs alone keep away from the camera. */
    private fun open(over: ViewGroup) {
        val board = Board.of(over.width, over.height)
        game = Play(recipe, board.width, board.height)
        senses = Senses(this, game)
        stage = LevelStage(this, game, board, inks)
        stage.tellAloud(game::activate)
        game.onPress = { id ->
            play(Sound.PRESS)
            stage.beat(id, 0.92f, 180)
        }
        over.addView(stage, 0)
        if (recipe.decor.isNotEmpty()) backdrop = Backdrop(this, recipe.decor, board, inks).also { over.addView(it, 0) }
        stage.keepScreenOn = senses.usesMotion
        addSigns()
        // Comes in as the levels of the game do
        stage.alpha = 0f
        stage.animate().alpha(1f).duration = ENTRANCE_MS
        backdrop?.run {
            alpha = 0f
            animate().alpha(1f).duration = ENTRANCE_MS
        }
        val bar = recipe.things.firstOrNull { it.kind == Thing.Kind.BAR }
        curtain?.close((bar?.y ?: 500) / 1000f) { dropCurtain() }
        if (isHere) start()
    }

    private fun dropCurtain() {
        curtain?.let { (it.parent as? ViewGroup)?.removeView(it) }
        curtain = null
    }

    private fun sign(name: String, said: String, act: () -> Unit) = chip("", name, name, said = said) { act() }.apply {
        setBackgroundColor(Color.TRANSPARENT)
        alpha = 0.6f
        minimumHeight = dp(56)
        minimumWidth = dp(56)
        textSize = 17f
        label("", name)
    }

    private fun addSigns() {
        fun put(view: View, gravity: Int, start: Int = 0) = page.addView(
            view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, gravity).apply { marginStart = start }
        )
        put(sign("back", getString(R.string.back), ::leave), Gravity.TOP or Gravity.START)
        // A level may be spoilt for good, by who made it or by who plays it
        put(sign("again", getString(R.string.run_restart), ::restart), Gravity.TOP or Gravity.START, dp(50))
        if (recipe.clue.isNotEmpty()) put(sign("clue", words("w_clue")) { tell(read(recipe.clue)) }, Gravity.TOP or Gravity.END)
        val chain = item?.takeIf { it.isChain } ?: return
        put(lettering("${chain.reached + 1}/${chain.recipes.size}", 13f, isHeavy = true).apply {
            tag = "rank"
            alpha = 0.6f
            setPadding(0, dp(4), 0, 0)
        }, Gravity.TOP or Gravity.CENTER_HORIZONTAL)
    }

    // Time

    private val tick = object : Runnable {
        override fun run() {
            if (!isHere) return
            val now = SystemClock.uptimeMillis()
            val seconds = ((now - last) / 1000.0).coerceIn(0.0, LONGEST_STEP)
            last = now
            advance(seconds)
            stage.postOnAnimation(this)
        }
    }

    private fun start() {
        senses.start()
        last = SystemClock.uptimeMillis()
        stage.removeCallbacks(tick)
        stage.postOnAnimation(tick)
    }

    override fun onStart() {
        super.onStart()
        if (leftAt > 0 && ::game.isInitialized) game.comeBack((SystemClock.elapsedRealtime() - leftAt) / 1000.0)
        leftAt = 0
    }

    override fun onResume() {
        super.onResume()
        isHere = true
        if (::stage.isInitialized) start()
    }

    override fun onPause() {
        super.onPause()
        isHere = false
        if (!::stage.isInitialized) return
        senses.stop()
        stage.removeCallbacks(tick)
        game.cancel()
    }

    override fun onStop() {
        super.onStop()
        leftAt = SystemClock.elapsedRealtime()
    }

    private fun advance(seconds: Double) {
        if (isLeft) return
        backdrop?.advance(seconds)
        if (game.isOver) {
            val before = wonFor
            wonFor += seconds
            // The joy of a character goes on meanwhile
            stage.invalidate()
            if (before < OVERFLOW_AFTER && wonFor >= OVERFLOW_AFTER) overflow()
            if (before < END_AFTER && wonFor >= END_AFTER) end()
            return
        }
        waited += seconds
        if (!senses.isReady && waited < 0.5) return
        senses.look(seconds)
        // What the loudspeaker plays, the phone would feel as a knock
        if (Sounds.isEchoing) game.deafen()
        for (effect in game.advance(seconds)) feel(effect)
        game.sung?.let { play(Sound.STEP, Scale.speed(it.toInt())) }
        stage.invalidate()
        if (game.isOver) win()
    }

    // What is heard and felt

    /** Nobody wants a win at full volume, and where the volume is the level it says enough. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        val isLoud = recipe.uses(When.Kind.VOLUME_UP, When.Kind.LOUDEST)
        val isQuiet = recipe.uses(When.Kind.KNOCK) && !(::game.isInitialized && game.isOver)
        val loudness = if (isQuiet) 0f else if (!isLoud) 1f else if (sound == Sound.WIN) 0.25f else 0f
        if (loudness > 0) super.play(sound, speed, share * loudness)
    }

    private fun feel(effect: Machine.Effect) {
        when (effect.kind) {
            Machine.Effect.Kind.FAIL -> {
                play(Sound.FAIL)
                stage.shake()
                touch(HapticFeedbackConstants.LONG_PRESS)
            }
            Machine.Effect.Kind.BUZZ -> buzz()
            Machine.Effect.Kind.SOUND -> play(
                when (effect.tune ?: Step.Tune.HINT) {
                    Step.Tune.HINT -> Sound.HINT
                    Step.Tune.STEP -> Sound.STEP
                    Step.Tune.TOKEN -> Sound.TOKEN
                    Step.Tune.KNOCK -> Sound.KNOCK
                    Step.Tune.RING -> Sound.RING
                    Step.Tune.CLICK -> Sound.CLICK
                    Step.Tune.DROP -> Sound.DROP
                    Step.Tune.SLICE -> Sound.SLICE
                    Step.Tune.PEEL -> Sound.PEEL
                    Step.Tune.NET -> Sound.NET
                    Step.Tune.PURR -> Sound.PURR_ACTIVE
                }
            )
        }
    }

    private fun touch(kind: Int) {
        // The phone would take it for a knock
        game.deafen()
        stage.performHapticFeedback(kind)
    }

    /** As a game and not as a touch: phones often silence the vibrations of the touches. */
    private fun buzz() {
        game.deafen()
        val vibrator = getSystemService<Vibrator>() ?: return
        val game = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build()
        @Suppress("DEPRECATION")
        when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU ->
                vibrator.vibrate(VibrationEffect.createOneShot(BUZZ_MS, VibrationEffect.DEFAULT_AMPLITUDE), VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O -> vibrator.vibrate(VibrationEffect.createOneShot(BUZZ_MS, VibrationEffect.DEFAULT_AMPLITUDE), game)
            else -> vibrator.vibrate(BUZZ_MS, game)
        }
    }

    // How it ends

    private fun win() {
        dismiss()
        play(Sound.WIN)
        touch(HapticFeedbackConstants.LONG_PRESS)
        // As the game does: the bar swells, or all there is when there is none
        val seen = recipe.things.filter { stage.state(it.id)?.isHidden == false }
        for (thing in seen.filter { it.kind == Thing.Kind.BAR }.ifEmpty { seen }) stage.beat(thing.id, 1.12f, 260)
    }

    /** The colour of the level covers the screen: from its bar, or else from what made it won. */
    private fun overflow() {
        dropCurtain()
        val new = Curtain(this, inks.fill)
        findViewById<ViewGroup>(android.R.id.content).addView(new)
        curtain = new
        val seen = recipe.things.filter { stage.state(it.id)?.isHidden == false }.map { it.id to it.kind }
        val bar = seen.firstOrNull { it.second == Thing.Kind.BAR }?.first
        val winner = seen.firstOrNull { it.first == game.machine.winner }?.first
        if (bar != null) {
            val frame = game.machine.frame(bar)
            val (left, top) = stage.toView(Spot(frame.left, frame.top))
            val (right, bottom) = stage.toView(Spot(frame.right, frame.bottom))
            new.burst(RectF(left, top, right, bottom))
        } else {
            val (x, y) = stage.toView(winner?.let { game.machine.frame(it).middle } ?: Spot(game.width / 2, game.height / 2))
            new.burst(x, y)
        }
    }

    private fun end() {
        isLeft = true
        val made = draft
        if (made != null) {
            made.won()
            Achievements.wonOwn(this, made.item)
            finish(inks.fill, null)
            return
        }
        // It may have been won, changed or thrown away meanwhile
        val now = shelf.find(item?.id) ?: return finish()
        Achievements.wonOwn(this, now)
        shelf.save(now.won())
        if (now.isAtItsEnd) {
            if (now.isChain) Achievements.finishedChain(this, now.recipes.size)
            finish(inks.fill, now.id)
            return
        }
        // The colour goes on into the next one, as from a level of the game to the next
        startActivity(of(this, now).putExtra(COLOUR, inks.fill).addFlags(Intent.FLAG_ACTIVITY_FORWARD_RESULT))
        finish()
    }

    private fun finish(colour: Int, id: String?) {
        setResult(RESULT_OK, Intent().putExtra(COLOUR, colour).putExtra(ITEM, id))
        finish()
    }

    /** Before its end, whichever way. */
    override fun finish() {
        isLeft = true
        super.finish()
    }

    private fun leave() {
        if (!game.isOver) finish()
    }

    /** The same level from its beginning, without leaving it. */
    private fun restart() {
        if (game.isOver || game.isAsking) return
        game.startAgain()
        for (thing in recipe.things) stage.beat(thing.id, 1.06f, 200)
        touch(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    // What is asked over it holds it still

    override fun ask(text: String, vararg keys: Key, field: ((EditText) -> Unit)?) {
        if (game.isOver) return
        super.ask(text, *keys, field = field)
        game.isAsking = true
    }

    override fun dismiss() {
        super.dismiss()
        if (::game.isInitialized) game.isAsking = false
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val isUp = event.keyCode == KeyEvent.KEYCODE_VOLUME_UP
        if (!isUp && event.keyCode != KeyEvent.KEYCODE_VOLUME_DOWN || !::senses.isInitialized || !senses.usesVolume) return super.dispatchKeyEvent(event)
        if (event.action == KeyEvent.ACTION_DOWN && !game.isOver) senses.turnVolume(isUp)
        return true
    }

    companion object {
        const val ITEM = "item"
        const val COLOUR = "colour"
        private const val LONGEST_STEP = 0.05
        private const val ENTRANCE_MS = 320L
        private const val OVERFLOW_AFTER = 0.26
        private const val END_AFTER = 0.58
        private const val BUZZ_MS = 45L

        /** One of the shelf, or the next one of a chain. */
        fun of(context: Context, item: Shelf.Item): Intent = Intent(context, MadeLevel::class.java).putExtra(ITEM, item.id)

        /** The one being made, [Draft.now]. */
        fun of(context: Context): Intent = Intent(context, MadeLevel::class.java)
    }
}

/** What is behind a made level, up to the very edges of the screen. As large as that, it is not drawn again at each frame. */
@SuppressLint("ViewConstructor")
class Backdrop(context: Context, private val name: String, private val board: Board, inks: Inks) : View(context) {
    private val painter = Painter(inks, context)
    private var age = Painter.AWAKE
    private var drawn = 0f

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun advance(seconds: Double) {
        age += seconds.toFloat()
        if (age - drawn < BETWEEN) return
        drawn = age
        invalidate()
    }

    override fun onDraw(canvas: Canvas) = canvas.withTranslation(width / 2f, height / 2f) {
        val zoom = min(width / board.width, height / board.height).toFloat()
        scale(zoom, zoom)
        painter.backdrop(this, name, width / zoom, height / zoom, age)
    }

    private companion object {
        const val BETWEEN = 0.08f
    }
}

/** A made level, alive. */
@SuppressLint("ViewConstructor")
class LevelStage(context: Context, private val play: Play, board: Board, inks: Inks) : Stage(context, board, inks) {
    init {
        decor = play.recipe.decor
        show(play.recipe.things, play.machine.states)
    }

    override val life get() = play.machine

    /** It has a view of its own, [Backdrop]. */
    override fun drawBackdrop(canvas: Canvas) = Unit

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        fun spot(index: Int) = toBoard(event.getX(index), event.getY(index))
        val index = event.actionIndex
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> play.down(event.getPointerId(index), spot(index))
            MotionEvent.ACTION_MOVE -> for (finger in 0 until event.pointerCount) play.move(event.getPointerId(finger), spot(finger))
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> play.up(event.getPointerId(index), spot(index))
            MotionEvent.ACTION_CANCEL -> play.cancel()
        }
        return true
    }
}
