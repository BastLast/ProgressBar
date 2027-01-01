package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.runner.RunWith

/** Lot D, the phone in the hand - 18 11 23 28 74 27 25 50 46 38 66 61 89 80 21 22 55 35. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardDTest : HardPlayer() {
    override val ways = emptyMap<Int, Activity.() -> Unit>()
}
