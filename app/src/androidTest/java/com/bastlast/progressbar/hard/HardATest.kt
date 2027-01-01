package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.ExactSum
import com.bastlast.progressbar.levels.Kind
import com.bastlast.progressbar.levels.Load
import org.junit.runner.RunWith

/** Lot A, keys and codes - 1 2 4 19 7 9 10 13 12 20 15 24 26 52 40 73 98 47 84 99. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardATest : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // The sums first, all of them; then everybody in before the lamps are out
        7 to {
            rest(1_500)
            val right = onScreen { (this as ExactSum).riders.let { all -> Load.exact(all.dropLast(1).map { it.weight }, all.last().weight)[0].map { weight -> all.first { it.weight == weight }.kind } } }
            for (kind in right) {
                react()
                tapHard(rider(kind))
                rest(350)
            }
            rest(2_500)
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        7 to { for (kind in listOf(Kind.HIPPO, Kind.GIRAFFE, Kind.NUMBER)) { if (!isOver) press(rider(kind)); rest(1_000) }; rest(1_500) }
    )
}
