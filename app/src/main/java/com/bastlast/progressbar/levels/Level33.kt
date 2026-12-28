package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import androidx.activity.addCallback
import com.bastlast.progressbar.R

/** Go back, which nobody dares to do for fear of leaving. */
class Level33 : Level(sign = R.string.sign33) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.TRANSLATION_X, 1_400, 0f, -18f, 0f)
        onBackPressedDispatcher.addCallback(this) { filled += 20 }
    }
}
