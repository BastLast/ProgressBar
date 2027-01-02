package com.bastlast.progressbar.levels

import android.content.Intent
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.random.Random

/**
 * Press the button.
 *
 * The last percent of [NinetyNine] hides on its bar, as long as it is lost: touched, it goes back there.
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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!isHard && !inRun && LostPercent.of(this) == LostPercent.FLED) guest = LostGuest(this, ::caught)
    }

    @VisibleForTesting
    internal var guest: LostGuest? = null
        private set

    private fun caught() {
        LostPercent.write(this, LostPercent.CAUGHT)
        // From here on, the button would only be in the way
        button.isClickable = false
        play(Sound.POP)
        button.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        // Leaving this level so is no defeat
        Achievements.leave(this, javaClass.id)
        goBackWithIt()
    }

    private fun goBackWithIt() = after((LostGuest.SURPRISE * 1_000).toLong()) {
        startActivity(Intent(this, NinetyNine::class.java))
        finish()
    }

    /** What was to come is forgotten by a screen that was covered meanwhile. */
    override fun onResume() {
        super.onResume()
        // The sign starts turning again
        if (isHard) turnOver(true)
        if (guest?.isCaught == true) goBackWithIt()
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
        guest?.let {
            if (filled + 20 > it.stop) return bump(it)
        }
        filled += 20
        if (isHard) turnOver(false)
    }

    /** The bar runs into who sits at its end, which finds it funny, and keeps it from being full. */
    private fun bump(guest: LostGuest) {
        if (guest.isCaught) return
        filled = guest.stop - 7
        after(120) { filled = guest.stop }
        guest.bump()
        play(Sound.KNOCK, share = 0.5f)
        NinetyNine.GIGGLE.forEachIndexed { index, high -> after(200L + index * 130) { play(Sound.CLICK, Scale.higher(high)) } }
    }

    /** While it is there, the clues are about it. */
    override fun clues(): List<String> =
        if (guest?.isCaught == false) listOf(getString(R.string.lost_hint_1), getString(R.string.lost_hint_2)) else super.clues()

    private companion object {
        const val MINUS = "−"
        const val ON_ITS_WAY_MS = 150L
    }
}
