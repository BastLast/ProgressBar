package com.bastlast.progressbar.workshop

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Intent
import android.os.Bundle
import android.text.InputType
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.animation.CycleInterpolator
import android.view.inputmethod.EditorInfo
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.getSystemService
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.Look
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Screen
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Surprise
import com.bastlast.progressbar.TheMail
import com.bastlast.progressbar.TheShop
import com.bastlast.progressbar.Tokens
import com.bastlast.progressbar.paint
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

/** A screen of the workshop: what it asks, the levels it has played, and the codes it swaps them for. */
abstract class Page : Screen(R.layout.workshop) {
    /** The place of the level whose colour it wears. */
    open val colour = 0

    override val palette get() = colour

    /** What it holds, with nothing under the camera on either side: the phone may be turned round. */
    protected val page: FrameLayout by lazy { findViewById(R.id.page) }

    /** Over everything, even the sides. */
    private val over: ViewGroup by lazy { findViewById(android.R.id.content) }
    protected val shelf get() = Workshop.shelf(this)

    /** What the levels are drawn on, once the screen has its size. */
    val board get() = Board.of(over.width, over.height)

    /** What the way back of Android closes before the screen itself. */
    private val back = object : OnBackPressedCallback(false) {
        override fun handleOnBackPressed() {
            val pad = pad
            val gallery = gallery
            if (gallery != null) gallery.close() else if (pad != null) pad.close() else dismiss()
        }
    }
    private var pad: WordPad? = null
    private var gallery: Gallery? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        onBackPressedDispatcher.addCallback(this, back)
        ViewCompat.setOnApplyWindowInsetsListener(page) { view, insets ->
            val camera = insets.getInsets(WindowInsetsCompat.Type.displayCutout())
            max(max(camera.left, camera.right), dp(SIDE)).let { view.updatePadding(left = it, right = it) }
            insets
        }
    }

    fun dp(value: Int): Int = (value * resources.displayMetrics.density).roundToInt()

    fun lettering(text: String, size: Float, isHeavy: Boolean = false): TextView = TextView(this, null, 0, if (isHeavy) R.style.Heavy else 0).apply {
        this.text = text
        textSize = size
        letterSpacing = 0f
        setTextColor(paint(R.attr.ink))
    }

    fun row(vararg views: View): LinearLayout = LinearLayout(this).apply {
        gravity = Gravity.CENTER_VERTICAL
        for ((index, view) in views.withIndex()) addView(view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { if (index > 0) marginStart = dp(8) })
    }

    // Questions

    /** What can be answered: the question leaves, unless the answer [stays] to be seen. */
    class Key(val title: String, val name: String, val stays: Boolean = false, val act: (Button) -> Unit = {})

    val question: View? get() = over.findViewById(R.id.question)

    /** What is being waited for goes with the question that says so. */
    private var turn = 0

    /** Where the code is typed, or a number. */
    private fun write(hint: String, kind: Int, now: String, done: (EditText) -> Unit): (EditText) -> Unit = { field ->
        field.isVisible = true
        field.hint = hint
        val font = field.typeface
        field.inputType = kind
        // Android writes what looks like a password with letters of its own
        field.typeface = font
        field.setText(now)
        field.selectAll()
        field.setOnEditorActionListener { _, action, _ -> (action == EditorInfo.IME_ACTION_DONE || action == EditorInfo.IME_NULL).also { if (it) done(field) } }
        field.requestFocus()
        field.post { WindowCompat.getInsetsController(window, field).show(WindowInsetsCompat.Type.ime()) }
    }

    open fun ask(text: String, vararg keys: Key, field: ((EditText) -> Unit)? = null) {
        dismiss()
        layoutInflater.inflate(R.layout.workshop_question, over)
        val veil = question!!
        veil.findViewById<TextView>(R.id.question_text).text = text
        ViewCompat.setAccessibilityPaneTitle(veil, text)
        val row = veil.findViewById<LinearLayout>(R.id.keys)
        for (key in keys) {
            val button = layoutInflater.inflate(R.layout.workshop_key, row, false) as Button
            button.text = key.title
            button.tag = key.name
            button.setOnClickListener {
                if (!key.stays) dismiss()
                key.act(button)
            }
            row.addView(button)
        }
        val card = veil.findViewById<View>(R.id.question_card)
        if (field != null) {
            // Above the keyboard, which covers more than half of the screen
            (card.layoutParams as FrameLayout.LayoutParams).gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            card.updatePadding(top = dp(12), bottom = dp(14))
            // Between its two keys, for them to be seen on the smallest screen
            val place = veil.findViewById<EditText>(R.id.field)
            (place.parent as ViewGroup).removeView(place)
            row.addView(place, 1)
            (place.layoutParams as LinearLayout.LayoutParams).topMargin = 0
            (row.layoutParams as LinearLayout.LayoutParams).topMargin = dp(10)
            row.gravity = Gravity.CENTER_VERTICAL
            field(place)
        }
        veil.alpha = 0f
        card.translationY = dp(24).toFloat()
        veil.animate().alpha(1f).duration = ASK_MS
        card.animate().translationY(0f).duration = ASK_MS
        back.isEnabled = true
    }

    open fun dismiss() {
        turn++
        val veil = question ?: return
        WindowCompat.getInsetsController(window, veil).hide(WindowInsetsCompat.Type.ime())
        over.removeView(veil)
        back.isEnabled = pad != null
    }

    fun tell(text: String) = ask(text, Key("OK", "ok"))

    protected fun isWrong(field: View) {
        play(Sound.FAIL)
        field.animate().translationX(dp(9).toFloat()).setInterpolator(CycleInterpolator(3f)).setDuration(SHAKE_MS).withEndAction { field.translationX = 0f }
    }

    /** What is no code of a level may be the secret one, or a word that makes one smile. */
    private fun secret(typed: String, field: View) {
        val surprise = Surprise.of(typed)
        val answer = if (surprise == null) Tokens.enter(this, typed) else null
        if (answer == Tokens.Answer.WRONG) {
            isWrong(field)
            return
        }
        dismiss()
        when {
            surprise != null -> surprise(surprise)
            answer == Tokens.Answer.GOOD -> {
                play(Sound.TOKEN)
                TheShop.show(this)
                tell(getString(R.string.code_good))
            }
            else -> tell(getString(R.string.code_used))
        }
    }

    /** Where a code is typed. */
    protected fun askCode(done: (String) -> Unit) {
        lateinit var field: EditText
        fun go() {
            val typed = field.text.toString()
            val code = Post.read(typed)
            if (code == null) secret(typed, field) else done(code)
        }
        ask(getString(R.string.code), Key(getString(R.string.back), "close"), Key("OK", "ok", stays = true) { go() }) {
            field = it
            it.contentDescription = getString(R.string.code)
            write("K7Q-M2X", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD, "") { go() }(it)
        }
    }

    /** A few amounts, or another one typed in. */
    fun amounts(now: Int, some: List<Int>, unit: String = "", isInTenths: Boolean = false, done: (Int) -> Unit): List<Choice> =
        listOf(Choice(words("w_other"), "type") { type(now, isInTenths, done) }) +
            some.mapIndexed { index, one -> Choice(amount(one, unit, isInTenths), isOn = one == now, isApart = index == 0) { done(one) } }

    fun amount(amount: Int, unit: String = "", isInTenths: Boolean = false): String =
        (if (!isInTenths) "$amount" else if (amount % 10 == 0) "${amount / 10}" else String.format(Locale.getDefault(), "%.1f", amount / 10.0)) + unit

    private fun type(now: Int, isInTenths: Boolean, done: (Int) -> Unit) {
        lateinit var field: EditText
        fun go() {
            val value = field.text.toString().replace(',', '.').toDoubleOrNull()
            if (value == null || abs(value) >= 10_000) {
                isWrong(field)
                return
            }
            dismiss()
            done((value * if (isInTenths) 10 else 1).roundToInt())
        }
        ask(words("w_other"), Key(getString(R.string.back), "close"), Key("OK", "ok", stays = true) { go() }) {
            field = it
            val kind = InputType.TYPE_CLASS_NUMBER or if (isInTenths) InputType.TYPE_NUMBER_FLAG_DECIMAL else InputType.TYPE_NUMBER_FLAG_SIGNED
            write("", kind, amount(now, "", isInTenths)) { go() }(it)
        }
    }

    /** Every word a level can be written with, over the screen; [done] is given those chosen. */
    fun openWords(now: String, done: (String) -> Unit) {
        val new = WordPad(this, now) { words ->
            over.removeView(pad)
            pad = null
            back.isEnabled = question != null
            done(words)
        }
        pad = new
        back.isEnabled = true
        over.addView(new)
        ViewCompat.setAccessibilityPaneTitle(new, words("w_choose_words"))
    }

    /** Pictures over the screen; [done] is given what the one chosen stands for, if one is. */
    private fun openGallery(title: String, pictures: List<Gallery.Picture>, now: String?, done: (String) -> Unit) {
        val new = Gallery(this, title, pictures, now) { key ->
            over.removeView(gallery)
            gallery = null
            back.isEnabled = question != null
            if (key != null) done(key)
        }
        gallery = new
        back.isEnabled = true
        over.addView(new)
        ViewCompat.setAccessibilityPaneTitle(new, title)
    }

    /** Every character, by its picture. */
    protected fun pickActor(now: String? = null, done: (String) -> Unit) = openGallery(words("w_actor"), Thing.ACTORS.map { name ->
        val one = Thing.of(1, Thing.Kind.ACTOR).copy(words = name, x = 500, y = 500, w = 330, h = 330)
        Gallery.Picture(name, words("w_actor_$name"), Recipe(colour = colour, things = listOf(one)))
    }, now, done)

    /** Every backdrop, behind the level itself. */
    protected fun pickDecor(recipe: Recipe, done: (String) -> Unit) = openGallery(words("w_decor"), (listOf("") + Recipe.DECORS).map { name ->
        Gallery.Picture(name, words("w_decor_" + name.ifEmpty { "none" }), recipe.copy(decor = name))
    }, recipe.decor, done)

    // Levels played from here

    private val played = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        if (result.resultCode == RESULT_OK) result.data?.let { won(it.getStringExtra(MadeLevel.ITEM), it.getIntExtra(MadeLevel.COLOUR, 0)) }
    }

    /** A level played from here is won, whose colour still covers the screen. */
    protected open fun won(id: String?, colour: Int) = reveal(colour)

    /** The colour of a level just won, which covers everything, closes into a line and lets this screen be seen. */
    private fun reveal(colour: Int) {
        val curtain = Curtain(this, colour)
        over.addView(curtain)
        curtain.close(0.5f) { over.removeView(curtain) }
    }

    /** Plays a level, or a chain from where it was left; whoever lacks a sensor is told first. */
    fun play(item: Shelf.Item) {
        val lacks = item.recipes.flatMap { Play.lacks(it, Senses.of(this)) }.toSet()
        val start = { played.launch(MadeLevel.of(this, item)) }
        if (lacks.isEmpty()) {
            start()
            return
        }
        ask("${words("w_lacks")} (${lacks.joinToString(", ") { words("w_when_${it.key}") }})", Key(getString(R.string.back), "stay"), Key(words("w_play_anyway"), "anyway") { start() })
    }

    /** Tries the level being made, then comes back here. */
    protected fun tryOut(draft: Draft, isSure: Boolean = false) {
        val recipe = draft.recipe
        if (!isSure && recipe.does(Step.Kind.NOTHING)) {
            ask(
                words("w_unfinished"),
                Key(words("w_rules"), "see_rules") { if (this !is RulesPage) startActivity(Intent(this, RulesPage::class.java)) },
                Key(words("w_play_anyway"), "anyway") { tryOut(draft, isSure = true) }
            )
            return
        }
        if (recipe.isWinnable) {
            Draft.now = draft
            played.launch(MadeLevel.of(this))
            return
        }
        // The rule nearly always meant, offered rather than explained
        val bar = recipe.things.firstOrNull { it.kind == Thing.Kind.BAR }
        if (bar == null) {
            tell(words("w_no_win"))
            return
        }
        ask(words("w_no_win_bar"), Key(getString(R.string.back), "ok"), Key(words("w_add"), "add_win") {
            draft.change { it.copy(rules = it.rules + Rule(When(When.Kind.AT_LEAST, bar.id, amount = 100), then = listOf(Step(Step.Kind.WIN)))) }
            tryOut(draft)
        })
    }

    /** One's own level is won: it can be given. */
    protected fun tellWon(draft: Draft) = ask(
        words("w_won"), *listOfNotNull(Key("OK", "ok"), if (TheMail.isHere(this)) Key(words("w_share"), "share") { share(draft.item) } else null).toTypedArray()
    )

    // Codes

    /** Sends something, and waits for the answer over a screen that may be left meanwhile. */
    private fun send(errand: Errand) {
        ask(words("w_wait_server"), Key(getString(R.string.back), "stop"))
        val asked = turn
        TheMail.carry(this, errand) { answer ->
            // A level that was shared has its code to keep, even if Android has thrown this screen away meanwhile
            if (isDestroyed && !isFinishing) Workshop.late = errand to answer else if (asked == turn) settle(errand, answer)
        }
    }

    /** What comes of an errand, whoever carried it. */
    fun settle(errand: Errand, answer: Errand.Answer) {
        dismiss()
        if (answer is Errand.Answer.Trouble) {
            tell(words("w_trouble_${answer.kind.key}"))
            return
        }
        when (errand) {
            is Errand.Share -> {
                // It may have been changed since
                val now = shelf.find(errand.item.id)?.takeIf { it.recipes == errand.item.recipes } ?: return
                val receipt = (answer as Errand.Answer.Code).receipt
                shelf.save(now.shared(receipt.code, receipt.key))
                achieve { Achievements.shared(this, now) }
                changed()
                show(receipt.code)
            }
            is Errand.Fetch -> {
                val item = (answer as Errand.Answer.Level).item
                shelf.save(item)
                achieve { Achievements.received(this, item) }
                arrived(item)
            }
            is Errand.Report -> tell(words("w_reported"))
            is Errand.TakeBack -> {
                shelf.find(errand.item.id)?.let { shelf.save(it.copy(shares = emptyList(), isChanged = false)) }
                changed()
            }
        }
    }

    private fun achieve(earn: () -> Unit) {
        play(Sound.TOKEN)
        earn()
        TheShop.count(this)
    }

    /** A level of the shelf is not what it was. */
    protected open fun changed() = Unit

    /** A level came by its code, or was there already. */
    protected open fun arrived(item: Shelf.Item) = Unit

    /** Shows the code of a level, which is asked for the first time. */
    fun share(item: Shelf.Item) {
        val share = item.share
        when {
            !item.isWon || item.isChain && item.recipes.size < 2 -> tell(words("w_share_not_won"))
            share != null -> show(share.code)
            else -> send(Errand.Share(item))
        }
    }

    private fun show(code: String) {
        val written = Post.write(code)
        ask(
            "${words("w_code_is")}\n$written",
            Key(getString(R.string.back), "close"),
            Key(words("w_copy"), "copy", stays = true) { key ->
                getSystemService<ClipboardManager>()?.setPrimaryClip(ClipData.newPlainText(words("w_code_is"), written))
                key.text = words("w_copied")
            },
            Key(words("w_send"), "send") {
                try {
                    startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, words("w_send_words", written)), null))
                } catch (_: ActivityNotFoundException) {
                    // A phone that can send nothing
                }
            }
        )
    }

    fun receive(code: String) {
        val known = shelf.items.firstOrNull { it.code == code || it.share?.code == code }
        if (known == null) {
            send(Errand.Fetch(code))
        } else {
            dismiss()
            arrived(known)
        }
    }

    protected fun report(item: Shelf.Item) {
        val code = item.code ?: return
        ask(words("w_report_sure"), Key(getString(R.string.back), "stay"), Key(words("w_report"), "report") { send(Errand.Report(code)) })
    }

    /** Takes back every code ever given to it: those who have it already keep it. */
    protected fun takeBack(item: Shelf.Item) =
        ask(words("w_take_back_sure"), Key(getString(R.string.back), "stay"), Key(words("w_take_back"), "take_back") { send(Errand.TakeBack(item)) })

    protected companion object {
        const val SIDE = 12
        private const val ASK_MS = 200L
        private const val SHAKE_MS = 280L
    }
}

/** A page whose colours are those of the level it shows, whatever the look of the game. */
abstract class LevelPage : Page() {
    override fun lookNow() = Look.COLOUR
}

/** What the server is asked. */
sealed class Errand {
    class Share(val item: Shelf.Item) : Errand()
    class Fetch(val code: String) : Errand()
    class Report(val code: String) : Errand()
    class TakeBack(val item: Shelf.Item) : Errand()

    sealed class Answer {
        class Code(val receipt: Post.Receipt) : Answer()
        class Level(val item: Shelf.Item) : Answer()
        data object Done : Answer()
        class Trouble(val kind: Post.Trouble.Kind) : Answer()
    }

    /** Done by someone who can speak to the server, or has its answer already. */
    fun through(post: Post): Answer = try {
        when (this) {
            is Share -> Answer.Code(post.share(item))
            is Fetch -> Answer.Level(post.fetch(code))
            is Report -> Answer.Done.also { post.report(code) }
            is TakeBack -> Answer.Done.also { post.takeBack(item) }
        }
    } catch (trouble: Post.Trouble) {
        Answer.Trouble(trouble.kind)
    }
}

/**
 * How levels are swapped for codes. Each variant of the game has its own, the object `TheMail` of its folder: one speaks
 * to the server itself, the other may not use the internet and leaves it to the browser.
 */
interface Mail {
    /** Without it, all that is about codes is hidden. */
    fun isHere(context: android.content.Context): Boolean

    /** [done] is called on the thread of the screen, if the game itself hears of the answer. */
    fun carry(page: Page, errand: Errand, done: (Errand.Answer) -> Unit)
}
