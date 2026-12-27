package com.bastlast.progressbar.levels

import android.os.Bundle
import android.provider.Settings
import android.view.View
import com.bastlast.progressbar.R

/** Take off: switch airplane mode, whichever way it was. */
class Level30 : Level(sign = R.string.sign30) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.TRANSLATION_X, 3_600, 0f, 24f, 0f, -24f, 0f)
        val before = isFlying()
        every(100) {
            if (isFlying() != before) {
                filled += 5
            }
        }
    }

    private fun isFlying(): Boolean = Settings.Global.getInt(contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) != 0
}
