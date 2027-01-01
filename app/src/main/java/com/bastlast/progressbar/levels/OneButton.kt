package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import kotlin.random.Random

/**
 * Press the button.
 *
 * HARDCORE: its sign changes, and nobody knows when: pressed on a minus, it is a fall.
 */
class OneButton : Level(R.layout.one_button) {
    private val button: Button by lazy { findViewById(R.id.button) }
    override val fuse = 20

    @VisibleForTesting
    internal var isPlus = true
        private set
    private var turns = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isHard) turnOver(true)
    }

    /** The other sign, for a while. */
    private fun turnOver(plus: Boolean) {
        isPlus = plus
        button.text = if (plus) getString(R.string.plus) else MINUS
        button.alpha = if (plus) 1f else 0.45f
        val turn = ++turns
        after(if (plus) Random.nextLong(900, 1_600) else Random.nextLong(600, 1_300)) { if (turn == turns) turnOver(!plus) }
    }

    override fun press(view: View) {
        if (!isPlus) {
            filled -= 20
            fall()
            return
        }
        filled += 20
        if (isHard) turnOver(false)
    }

    private companion object {
        const val MINUS = "−"
    }
}
