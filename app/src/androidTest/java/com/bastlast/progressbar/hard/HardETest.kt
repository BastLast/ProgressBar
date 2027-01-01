package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.runner.RunWith

/** Lot E, the phone and its system, and the finale - 17 16 14 6 33 30 69 29 31 83 49 64 32 56 90 92 75 65 100. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardETest : HardPlayer() {
    override val ways = emptyMap<Int, Activity.() -> Unit>()
}
