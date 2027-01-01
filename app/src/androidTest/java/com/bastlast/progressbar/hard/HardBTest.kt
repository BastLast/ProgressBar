package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.runner.RunWith

/** Lot B, what is dragged - 91 8 37 34 70 79 44 81 39 58 85 78 96 71 95 88 67 87. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardBTest : HardPlayer() {
    override val ways = emptyMap<Int, Activity.() -> Unit>()
}
