package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.runner.RunWith

/** Lot C, strokes and patience - 45 42 53 62 57 41 51 59 43 68 60 72 48 82 93 94 77 97 54 63. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardCTest : HardPlayer() {
    override val ways = emptyMap<Int, Activity.() -> Unit>()
}
