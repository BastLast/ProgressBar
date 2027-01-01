package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.runner.RunWith

/** Lot A, keys and codes - 1 2 4 19 7 9 10 13 12 20 15 24 26 52 40 73 98 47 84 99. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardATest : HardPlayer() {
    override val ways = emptyMap<Int, Activity.() -> Unit>()
}
