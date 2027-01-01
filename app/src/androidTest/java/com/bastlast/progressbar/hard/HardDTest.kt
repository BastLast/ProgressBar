package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.widget.ProgressBar
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** Lot D, the phone in the hand - 18 11 23 28 74 27 25 50 46 38 66 61 89 80 21 22 55 35. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardDTest : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        27 to {
            held(600, 0f, 5f, 8.4f)
            while (!isOver) {
                face(5_000) { filling == 33 || filling == 66 }
                // Rounded down, the bar may say so an instant before the buzz
                face(120)
                react()
                held(700, 0f, 5f, 8.4f)
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(27 to { held(3_500, 0f, 0f, -9.8f) })

    private val Activity.filling get() = (bar as ProgressBar).progress

    /** Face down for so long, or until something happens. */
    private fun Activity.face(milliseconds: Long, isDone: () -> Boolean = { false }) {
        val limit = SystemClock.uptimeMillis() + milliseconds
        // The hand before is seen on the bar until this one begins
        val before = onScreen { filling }
        while (SystemClock.uptimeMillis() < limit && !isOver) {
            feel(0f, 0f, -9.8f)
            rest(15)
            if (onScreen { filling != before && isDone() }) return
        }
    }

    @Test fun aHandShownTooSoonIsToBePlayedAgain() = openHard(27).run {
        held(1_600, 0f, 5f, 8.4f)
        face(600)
        held(1_500, 0f, 5f, 8.4f)
        assertEquals(0, onScreen { filling })
        face(10_000) { filling == 33 }
        face(120)
        held(3_000, 0f, 5f, 8.4f)
        assertEquals("a hand won is won", 33, onScreen { filling })
        assertEquals(0, falls)
        face(40_000)
        assertEquals("stolen", 1, falls)
    }
}
