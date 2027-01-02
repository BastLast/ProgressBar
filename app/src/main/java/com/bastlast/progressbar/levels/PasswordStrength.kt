package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Rect
import android.os.Bundle
import android.text.Spanned
import android.text.style.BackgroundColorSpan
import android.text.style.ForegroundColorSpan
import android.util.TypedValue
import android.view.View
import android.view.WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING
import android.view.WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE
import android.widget.EditText
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.MATCH_CONSTRAINT_SPREAD
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.PARENT_ID
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updateLayoutParams
import androidx.core.widget.doAfterTextChanged
import com.bastlast.progressbar.R
import kotlin.math.min

/**
 * The bar everyone knows: the one that judges passwords. What is written here is shown, and kept nowhere.
 * Lying down, a phone leaves little room above its keyboard: everything is at the top of the screen. The padlock works
 * out as the word gets stronger, and the bar is its barbell.
 *
 * HARDCORE: no sign may be used twice. Those already typed are written on the bar; one of them again
 * lights up wherever it is, then is a fall.
 */
class PasswordStrength : Level(R.layout.level49_field) {
    private val scene: Scene by lazy { Scene(this, R.string.scene49, behind = true, step = ::step, draw = { paint() }) }
    private var strength = 0
    private var refusal = 0f
    private var open = 0f
    private var muscle = 0f
    private val crayon by lazy { Crayon(scene) }

    /** The signs of what is typed, once each. */
    private var typed = emptyList<String>()

    /** The one that came twice: it is shown for a while, and nothing more is typed. */
    private var twice: String? = null
    override val fuse = 75

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setSoftInputMode(SOFT_INPUT_ADJUST_NOTHING or SOFT_INPUT_STATE_ALWAYS_VISIBLE)
        scene
        moveUp()
        if (isHard) bar.foreground = OverTheBar { used(it) }
        findViewById<EditText>(R.id.secret).run {
            requestFocus()
            doAfterTextChanged { judge(it.toString()) }
            // Sent as it is, it is not strong enough
            setOnEditorActionListener { _, _, _ -> true.also { if (strength < FULL) refuse() } }
        }
    }

    private fun moveUp() {
        val dp = resources.displayMetrics.density
        val side = (resources.displayMetrics.widthPixels * 0.07f).toInt()
        // The clues keep their place, and the bar stops before them
        for (id in listOf(R.id.help, R.id.hints)) {
            findViewById<View>(id).updateLayoutParams<ConstraintLayout.LayoutParams> {
                endToEnd = PARENT_ID
                marginEnd = side
            }
        }
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            matchConstraintPercentWidth = 1f
            matchConstraintDefaultWidth = MATCH_CONSTRAINT_SPREAD
            bottomToBottom = UNSET
            topMargin = (BAR_TOP_DP * dp).toInt()
            marginStart = side
            marginEnd = side + (CLUES_DP * dp).toInt()
        }
        number.setTextSize(TypedValue.COMPLEX_UNIT_SP, 48f)
        number.updateLayoutParams<ConstraintLayout.LayoutParams> { endToEnd = UNSET; startToStart = R.id.bar }
        findViewById<View>(R.id.controls).updateLayoutParams<ConstraintLayout.LayoutParams> {
            topToBottom = UNSET
            topToTop = PARENT_ID
            bottomToBottom = UNSET
            bottomToTop = R.id.bar
            startToStart = UNSET
            startToEnd = R.id.number
        }
    }

    private fun judge(password: String) {
        if (twice != null) return
        val before = strength
        val signs = password.codePoints().toArray()
        val different = signs.distinct().size
        if (isHard) {
            typed = signs.distinct().map { String(Character.toChars(it)) }
            bar.invalidate()
            if (signs.size > different) {
                expose(typed.first { sign -> password.indexOf(sign) != password.lastIndexOf(sign) })
                return
            }
        }
        val kinds = signs.map(::kind).distinct().size
        // A long sentence is strong too, the same letter again and again is not
        strength = 3 * different + 2 * min(signs.size, 3 * different) + 15 * kinds
        if (strength >= FULL) {
            WindowCompat.getInsetsController(window, bar).hide(WindowInsetsCompat.Type.ime())
        } else if (signs.size > 5 && strength < STARTS_TO_BE && strength <= before + 2) {
            refuse()
        }
        filled = strength
    }

    /** It shakes its head. */
    private fun refuse() {
        refusal = 1f
        shake()
    }

    /** Lit in the field and on the bar, for long enough to be seen. */
    private fun expose(sign: String) {
        twice = sign
        bar.invalidate()
        val written = findViewById<EditText>(R.id.secret).text
        var at = written.indexOf(sign)
        while (at >= 0) {
            for (colour in listOf(BackgroundColorSpan(scene.ink), ForegroundColorSpan(scene.ground))) {
                written.setSpan(colour, at, at + sign.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
            at = written.indexOf(sign, at + sign.length)
        }
        after(SHOWN_MS, ::fall)
    }

    /** Capitals do not count apart: several languages of the game have none. */
    private fun kind(sign: Int) = when {
        Character.isLetter(sign) -> 0
        Character.isDigit(sign) -> 1
        Character.isWhitespace(sign) || Character.getType(sign).toByte() in SIGNS -> 2
        else -> 3
    }

    private fun step(seconds: Float) {
        refusal = (refusal - seconds * 1.8f).coerceAtLeast(0f)
        muscle = muscle.towards((strength / 100f).coerceIn(0f, 1f), 9f, seconds)
        open = open.towards(if (strength >= FULL) 1f else 0f, 18f, seconds)
    }

    /** The padlock stands between the number and the field, and the bar is its barbell. */
    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val field = findViewById<View>(R.id.secret)
        val controls = findViewById<View>(R.id.controls)
        val (left, right) = scene.toX(bar.left.toFloat()) to scene.toX(bar.right.toFloat())
        plates(left, right, 0f, muscle)
        strongLock(scene.toX(controls.left + field.left - LOCK_DP * resources.displayMetrics.density), scene.toY(controls.top + field.bottom.toFloat()) + 2, muscle, refusal, open)
    }

    /** What has been typed already, written on the bar: never again. */
    private fun Canvas.used(box: Rect) {
        val size = box.height() * 0.8f
        typed.forEachIndexed { index, sign ->
            val x = box.height() * (0.7f + index * 0.92f)
            val isLit = sign == twice
            if (isLit) drawRect(x - size * 0.55f, box.top.toFloat(), x + size * 0.55f, box.bottom.toFloat(), scene.solid(scene.ink))
            drawText(sign, x, box.exactCenterY() + size * 0.36f, if (isLit) scene.lettering(scene.ground, size) else scene.lettering(scene.onFill, size))
        }
    }

    private companion object {
        const val BAR_TOP_DP = 77

        /** From there on, what hardly helps is no mistake. */
        const val STARTS_TO_BE = 60

        /** The width of the clues and a gap. */
        const val CLUES_DP = 232
        const val LOCK_DP = 42
        const val SHOWN_MS = 900L

        val SIGNS = listOf(
            Character.CONNECTOR_PUNCTUATION, Character.DASH_PUNCTUATION, Character.START_PUNCTUATION, Character.END_PUNCTUATION,
            Character.INITIAL_QUOTE_PUNCTUATION, Character.FINAL_QUOTE_PUNCTUATION, Character.OTHER_PUNCTUATION,
            Character.MATH_SYMBOL, Character.CURRENCY_SYMBOL, Character.MODIFIER_SYMBOL, Character.OTHER_SYMBOL
        )
    }
}
