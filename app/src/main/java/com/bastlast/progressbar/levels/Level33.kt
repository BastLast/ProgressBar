package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import androidx.activity.addCallback
import com.bastlast.progressbar.R

/** Go back, which nobody dares to do for fear of leaving. The way out is written on the screen instead. */
class Level33 : Level(R.layout.way_out, R.string.sign33) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.TRANSLATION_X, 1_400, 0f, -18f, 0f)
        onBackPressedDispatcher.addCallback(this) { filled += 20 }
    }

    override fun press(view: View) {
        finish()
    }
}
