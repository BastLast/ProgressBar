package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.view.WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING
import android.view.WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE
import android.widget.EditText
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.MATCH_CONSTRAINT_SPREAD
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.PARENT_ID
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updateLayoutParams
import androidx.core.widget.doAfterTextChanged
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

/**
 * The bar everyone knows: the one that judges passwords. What is written here is shown, and kept nowhere.
 * Lying down, a phone leaves little room above its keyboard: everything is at the top of the screen.
 */
class PasswordStrength : Level(R.layout.level49_field) {
    private val scene: Scene by lazy { Scene(this, R.string.scene49, behind = true, step = ::step, draw = { paint() }) }
    private var strength = 0
    private var refusal = 0f
    private var open = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setSoftInputMode(SOFT_INPUT_ADJUST_NOTHING or SOFT_INPUT_STATE_ALWAYS_VISIBLE)
        scene
        moveUp()
        findViewById<EditText>(R.id.secret).run {
            requestFocus()
            doAfterTextChanged { judge(it.toString()) }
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
        val before = strength
        val signs = password.codePoints().toArray()
        val different = signs.distinct().size
        val kinds = signs.map(::kind).distinct().size
        // A long sentence is strong too, the same letter again and again is not
        strength = 3 * different + 2 * min(signs.size, 3 * different) + 15 * kinds
        if (strength >= FULL) {
            WindowCompat.getInsetsController(window, bar).hide(WindowInsetsCompat.Type.ime())
        } else if (signs.size > 5 && strength in before..before + 2) {
            refusal = 1f
        }
        filled = strength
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
        open = open.towards(if (strength >= FULL) 1f else 0f, 18f, seconds)
    }

    /** The padlock stands between the number and the field, and shakes its head at a weak password. */
    private fun Canvas.paint() {
        val field = findViewById<View>(R.id.secret)
        val controls = findViewById<View>(R.id.controls)
        val x = scene.toX(controls.left + field.left - LOCK_DP * resources.displayMetrics.density)
        val y = scene.toY(controls.top + field.top + field.height / 2f)
        withTranslation(x + sin(refusal * 6 * PI.toFloat()) * refusal * 8, y + 7) {
            withRotation(-28 * open, 11f, -8f) {
                drawArc(-11f, -27f - 5 * open, 11f, -5f - 5 * open, 180f, 180f, false, scene.line(scene.ink, 5f))
                drawLine(11f, -16 - 5 * open, 11f, -4f, scene.line(scene.ink, 5f))
                drawLine(-11f, -16 - 5 * open, -11f, -8 - 4 * open, scene.line(scene.ink, 5f))
            }
            drawRoundRect(-19f, -7f, 19f, 21f, 7f, 7f, scene.solid(scene.fill))
            drawCircle(0f, 5f, 4f, scene.solid(scene.onFill))
            drawLine(0f, 6f, 0f, 12f, scene.line(scene.onFill, 3.5f))
        }
    }

    private companion object {
        const val BAR_TOP_DP = 77

        /** The width of the clues and a gap. */
        const val CLUES_DP = 232
        const val LOCK_DP = 28

        val SIGNS = listOf(
            Character.CONNECTOR_PUNCTUATION, Character.DASH_PUNCTUATION, Character.START_PUNCTUATION, Character.END_PUNCTUATION,
            Character.INITIAL_QUOTE_PUNCTUATION, Character.FINAL_QUOTE_PUNCTUATION, Character.OTHER_PUNCTUATION,
            Character.MATH_SYMBOL, Character.CURRENCY_SYMBOL, Character.MODIFIER_SYMBOL, Character.OTHER_SYMBOL
        )
    }
}
