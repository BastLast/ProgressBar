package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import androidx.core.view.isVisible
import androidx.activity.addCallback
import com.bastlast.progressbar.R

/** Go back, which nobody dares to do for fear of leaving. */
class GoBack : Level(sign = R.string.sign33) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Finding the way back is the level
        findViewById<View>(R.id.back).isVisible = false
        idleSign(View.TRANSLATION_X, 1_400, 0f, -18f, 0f)
        onBackPressedDispatcher.addCallback(this) { filled += 20 }
    }
}
