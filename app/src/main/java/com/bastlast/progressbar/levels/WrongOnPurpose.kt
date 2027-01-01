package com.bastlast.progressbar.levels

import android.os.Bundle
import android.os.SystemClock
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import kotlin.random.Random

/**
 * For once, plus takes away: only the minus, dealt to one side or the other after each press, fills the bar.
 *
 * HARDCORE: the signs are dealt again all the time, pressed or not; and a plus is a fall.
 */
class WrongOnPurpose : Level(R.layout.two_buttons) {
    private val keys by lazy { listOf<Button>(findViewById(R.id.left), findViewById(R.id.right)) }

    /** Which button is the minus, and for how many deals in a row: pressing one side only leads nowhere. */
    private var minus = 1
    private var alike = 1

    /** In the hard version: when they were dealt, and where the minus was just before; the keys rest a little after a press. */
    private var dealtAt = 0L
    private var minusBefore = 1
    private var restsUntil = 0L

    /** Milliseconds, which wait for a phone that lags, as the fuse does. */
    private var clock = 0L
    private var tickedAt = 0L

    @VisibleForTesting
    internal val right get() = keys[minus]
    override val fuse = 25

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        filled = FULL / 2
        // All is in the sign: it is to be read at a glance
        keys.forEach { it.textSize = 34f }
        write()
        if (isHard) every(FRAME_MS) {
            val now = SystemClock.uptimeMillis()
            clock += (now - tickedAt).coerceAtMost(LONGEST_MS)
            tickedAt = now
            if (clock - dealtAt > DEALS_MS) deal()
            keys.forEach { it.alpha = if (clock < restsUntil) 0.35f else 1f }
        }
    }

    override fun press(view: View) {
        if (isHard && clock < restsUntil) return
        val index = keys.indexOf(view)
        // Under the finger as it came down, the sign may have only just changed
        if (index == minus || isHard && index == minusBefore && clock - dealtAt < LATE_MS) {
            shake()
            filled += GAIN
        } else {
            filled -= LOSS
            fall()
        }
        restsUntil = clock + REST_MS
        deal()
    }

    private fun deal() {
        dealtAt = clock
        minusBefore = minus
        val next = if (alike == 2) 1 - minus else Random.nextInt(2)
        alike = if (next == minus) alike + 1 else 1
        minus = next
        write()
    }

    private fun write() = keys.forEachIndexed { index, key -> if (index == minus) key.text = MINUS else key.setText(R.string.plus) }

    private companion object {
        const val GAIN = 10
        const val LOSS = 25
        const val DEALS_MS = 1_100L
        const val LATE_MS = 250L
        const val REST_MS = 350L
        const val LONGEST_MS = 50L
        const val MINUS = "\u2212"
    }
}
