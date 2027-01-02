package com.bastlast.progressbar.levels

import android.os.Bundle
import android.util.TypedValue
import android.view.ViewGroup
import android.widget.TextView
import androidx.constraintlayout.widget.ConstraintLayout
import com.bastlast.progressbar.R

/**
 * There is no button: the number of the level is the button. It beats now and then to draw the eye.
 *
 * HARDCORE: two other numbers stand beside it, and they change places at each press. Another one is a fall.
 */
class NumberButton : Level() {
    /** The false ones, and how many places they are away from the middle. */
    private val others = mutableListOf<TextView>()
    override val fuse = 20

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.setOnClickListener {
            filled += 20
            beat()
            if (isHard) deal()
        }
        every(3_000, ::beat)
        if (isHard) {
            repeat(2) { others += other() }
            deal()
        }
    }

    private fun beat() = (others + number).forEach { one ->
        one.animate().scaleX(1.08f).scaleY(1.08f).setDuration(120).withEndAction {
            one.animate().scaleX(1f).scaleY(1f).duration = 120
        }
    }

    /** One more number, like that of the level. */
    private fun other() = TextView(this, null, 0, R.style.Heavy).apply {
        setTextSize(TypedValue.COMPLEX_UNIT_PX, number.textSize)
        setTextColor(number.textColors)
        typeface = number.typeface
        letterSpacing = number.letterSpacing
        setOnClickListener { fall() }
        val place = ConstraintLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            startToStart = R.id.number
            endToEnd = R.id.number
            topToTop = R.id.number
            bottomToBottom = R.id.number
        }
        val screen = number.parent as ViewGroup
        screen.addView(this, screen.indexOfChild(number), place)
        // It comes in as the true one does, which would be known by it
        if (!startsOver) {
            alpha = 0f
            animate().alpha(1f).duration = ENTERS_MS
        }
    }

    private fun deal() {
        val own = number.text.toString().toInt()
        val values = (own - 3..own + 4).filter { it != own && it > 0 }.shuffled()
        val places = listOf(-1, 0, 1).shuffled()
        val apart = resources.displayMetrics.density * APART_DP
        number.translationX = places[0] * apart
        others.forEachIndexed { index, one ->
            one.text = values[index].toString()
            one.translationX = places[index + 1] * apart
        }
    }

    private companion object {
        const val APART_DP = 190
        const val ENTERS_MS = 320L
    }
}
