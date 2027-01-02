package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.widget.ProgressBar
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.AroundTheScreen
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.Popcorn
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
        },
        56 to {
            // By small touches, the eyes on the dial: neither too cold to pop, nor over the mark
            val pan = this as Popcorn
            // On a busy machine the pan lives more slowly than the fuse: its twin on iPhone is the one that times it
            Level.haste = 0.3f
            while (!isOver && filled() < 99) {
                val down = holdTheFire()
                waitFor(12) { pan.heat > 0.88f || filledNow() >= 99 }
                send(MotionEvent.ACTION_UP, down, on(0f, 100f))
                waitFor(8) { pan.heat < 0.72f || filledNow() >= 99 }
            }
            waitUntil(5) { isOver }
            Level.haste = 1f
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        90 to {
            for (side in listOf(-1, 1, -1, 1)) {
                runTo(side)
                rest(1_800)
            }
        },
        56 to {
            val down = holdTheFire()
            val limit = down + 15_000
            while (!isOver && filled() < 99 && SystemClock.uptimeMillis() < limit) rest(20)
            send(MotionEvent.ACTION_UP, down, on(0f, 100f))
        }
    )

    private fun Activity.runTo(side: Int) {
        if (!isOver) glide(-side * 100f to -50f, side * 100f to -50f, during = 150)
    }

    @Test fun theCatSeesWhoRuns() {
        openHard(90).run {
            pastTheGrace()
            waitFor { (this as AroundTheScreen).isWatched }
            live(700)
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

    private fun Activity.holdTheFire() = SystemClock.uptimeMillis().also { send(MotionEvent.ACTION_DOWN, it, on(0f, 100f)) }

    private fun Activity.filledNow() = findViewById<ProgressBar>(R.id.bar).progress
}
