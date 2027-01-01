package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import android.widget.Button
import com.bastlast.progressbar.R
import kotlin.random.Random

/** For once, plus takes away: only the minus, dealt to one side or the other after each press, fills the bar. */
class WrongOnPurpose : Level(R.layout.two_buttons) {
    private val keys by lazy { listOf<Button>(findViewById(R.id.left), findViewById(R.id.right)) }

    /** Which button is the minus, and for how many deals in a row: pressing one side only leads nowhere. */
    private var minus = 1
    private var alike = 1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        filled = FULL / 2
        // All is in the sign: it is to be read at a glance
        keys.forEach { it.textSize = 34f }
        write()
    }

    override fun press(view: View) {
        if (keys.indexOf(view) == minus) {
            shake()
            filled += GAIN
        } else {
            filled -= LOSS
        }
        val next = if (alike == 2) 1 - minus else Random.nextInt(2)
        alike = if (next == minus) alike + 1 else 1
        minus = next
        write()
    }

    private fun write() = keys.forEachIndexed { index, key -> if (index == minus) key.text = MINUS else key.setText(R.string.plus) }

    private companion object {
        const val GAIN = 10
        const val LOSS = 25
        const val MINUS = "\u2212"
    }
}
