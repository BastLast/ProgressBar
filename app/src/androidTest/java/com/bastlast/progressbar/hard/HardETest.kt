package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.AroundTheScreen
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** Lot E, the phone and its system, and the finale - 17 16 14 6 33 30 69 29 31 83 49 64 32 56 90 92 75 65 100. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardETest : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // As soon as the cat has shut its eye again
        90 to {
            for (side in listOf(-1, 1, -1, 1)) {
                waitFor { (this as AroundTheScreen).isWatched }
                waitFor { !(this as AroundTheScreen).isWatched }
                runTo(side)
            }
            rest(2_200)
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        90 to {
            for (side in listOf(-1, 1, -1, 1)) {
                runTo(side)
                rest(1_800)
            }
        }
    )

    private fun Activity.runTo(side: Int) {
        if (!isOver) glide(-side * 100f to -50f, side * 100f to -50f, during = 150)
    }

    @Test fun theCatSeesWhoRuns() {
        openHard(90).run {
            rest(1_600)
            waitFor { (this as AroundTheScreen).isWatched }
            runTo(-1)
            rest(1_500)
        }
        assertEquals("it was about to look", 1, falls)
        openHard(90).run {
            waitFor { (this as AroundTheScreen).isWatched }
            waitFor { !(this as AroundTheScreen).isWatched }
            runTo(1)
            rest(900)
        }
        assertEquals("into the cat", 1, falls)
    }
}
