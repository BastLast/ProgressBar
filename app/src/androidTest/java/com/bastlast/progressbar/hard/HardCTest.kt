package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.LeakyBar
import com.bastlast.progressbar.levels.Umbrella
import org.junit.runner.RunWith

/** Lot C, strokes and patience - 45 42 53 62 57 41 51 59 43 68 60 72 48 82 93 94 77 97 54 63. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardCTest : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        53 to {
            val umbrella = this as Umbrella
            while (!isOver) {
                if (!onScreen { umbrella.isBowl }) {
                    react()
                    if (!isOver) drag(0f to 40f, 0f to -130f, steps = 30, settle = 300)
                    continue
                }
                waitFor { umbrella.isWarned || !umbrella.isBowl }
                if (isOver || !onScreen { umbrella.isWarned }) continue
                // Into the wind, until it has gone by
                val down = SystemClock.uptimeMillis()
                val from = near(on(0f, 40f))
                send(MotionEvent.ACTION_DOWN, down, from)
                send(MotionEvent.ACTION_MOVE, down, from.first + onScreen { umbrella.wind } * 75 * unit to from.second)
                waitFor { !umbrella.isWarned }
                send(MotionEvent.ACTION_UP, down, from)
            }
        },
        41 to {
            val pipe = this as LeakyBar
            while (!isOver) {
                waitFor { pipe.trouble != null }
                val hole = onScreen { pipe.trouble }
                if (isOver || hole == null) continue
                val down = SystemClock.uptimeMillis()
                val place = near(on((hole / 50f - 1) * reach, 0f))
                send(MotionEvent.ACTION_DOWN, down, place)
                waitFor { pipe.isMended(hole) }
                send(MotionEvent.ACTION_UP, down, place)
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        53 to {
            drag(0f to 40f, 0f to -130f, steps = 30, settle = 500)
            rest(9_000)
        },
        41 to {
            for (hole in listOf(35, 62, 86)) {
                rest(2_000)
                if (!isOver) press(on((hole / 50f - 1) * reach, 0f), heldFor = 1_200)
            }
            rest(2_000)
        }
    )
}
