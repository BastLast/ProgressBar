package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.BubbleWrap
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The great redraw, lot 4: 68 46 52 39 54 43 38, and 74 21 57 33 6. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot4Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // A slide along each row, then the one of the number
        68 to {
            react()
            slideAll()
            react()
            val hidden = onScreen { (this as BubbleWrap).hidden }
            tapHard(on(hidden.centerX(), hidden.centerY()))
        }
    )

    override val oldStillWins = mapOf(
        68 to "the hand of the tests taps nineteen bubbles in a second: that of a player has to slide"
    )

    private fun Activity.slideAll() {
        glide(-4.5f * BubbleWrap.PITCH to BubbleWrap.FIRST_ROW, 4.5f * BubbleWrap.PITCH to BubbleWrap.FIRST_ROW, during = 600)
        glide(4f * BubbleWrap.PITCH to BubbleWrap.SECOND_ROW, -4f * BubbleWrap.PITCH to BubbleWrap.SECOND_ROW, during = 600)
    }

    @Test fun theBubblesSwellAgain() {
        openHard(68).run {
            rest(500)
            for (x in -4..4) {
                press(on((x - 0.5f) * BubbleWrap.PITCH, BubbleWrap.FIRST_ROW))
                rest(300)
            }
            assertTrue("${filled()}", filled() < 45)
            live(3_500)
            assertEquals(0, filled())
        }
        assertEquals(0, falls)
    }
}
