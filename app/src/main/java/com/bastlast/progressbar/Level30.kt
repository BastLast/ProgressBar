package com.bastlast.progressbar

import android.os.Bundle
import android.provider.Settings

/** Take off: switch airplane mode, whichever way it was. */
class Level30 : Level(R.layout.activity_level30) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val before = isFlying()
        every(100) {
            if (isFlying() != before) {
                filled += 5
            }
        }
    }

    private fun isFlying(): Boolean = Settings.Global.getInt(contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) != 0
}
