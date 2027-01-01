package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.widget.ProgressBar
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.Popcorn
import org.junit.runner.RunWith

/** Lot E, the phone and its system, and the finale - 17 16 14 6 33 30 69 29 31 83 49 64 32 56 90 92 75 65 100. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardETest : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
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
        56 to {
            val down = holdTheFire()
            val limit = down + 15_000
            while (!isOver && filled() < 99 && SystemClock.uptimeMillis() < limit) rest(20)
            send(MotionEvent.ACTION_UP, down, on(0f, 100f))
        }
    )

    private fun Activity.holdTheFire() = SystemClock.uptimeMillis().also { send(MotionEvent.ACTION_DOWN, it, on(0f, 100f)) }

    private fun Activity.filledNow() = findViewById<ProgressBar>(R.id.bar).progress
}
