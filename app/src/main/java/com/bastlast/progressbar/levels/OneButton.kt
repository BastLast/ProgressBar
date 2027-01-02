package com.bastlast.progressbar.levels

import android.os.SystemClock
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
    private var turnedAt = 0L

    /** What waits is forgotten when the level is left: the sign starts turning again. */
    override fun onResume() {
        super.onResume()
        if (isHard) turnOver(true)
    }

    /** The other sign, for a while. */
    private fun turnOver(plus: Boolean) {
        isPlus = plus
        button.text = if (plus) getString(R.string.plus) else MINUS
        button.alpha = if (plus) 1f else 0.45f
        val turn = ++turns
        turnedAt = SystemClock.uptimeMillis()
        after(if (plus) Random.nextLong(1_100, 1_900) + (if (turn == 1) 800 else 0) else Random.nextLong(600, 1_300)) { if (turn == turns) turnOver(!plus) }
    }

    override fun press(view: View) {
        if (!isPlus) {
            // A finger already on its way when the sign turned is no mistake
            if (SystemClock.uptimeMillis() - turnedAt < ON_ITS_WAY_MS) return
            filled -= 20
            fall()
            return
        }
        filled += 20
        if (isHard) turnOver(false)
    }

    private companion object {
        const val MINUS = "−"
        const val ON_ITS_WAY_MS = 150L
    }
}
