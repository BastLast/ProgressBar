package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.KeyEvent
import android.view.View
import com.bastlast.progressbar.R

/** Turn the volume up, with the buttons on the side of the phone. */
class VolumeUp : Level(sign = R.string.sign17) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.TRANSLATION_Y, 1_200, 0f, -14f, 0f)
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean = when (keyCode) {
        KeyEvent.KEYCODE_VOLUME_UP -> true.also { filled += 15 }
        KeyEvent.KEYCODE_VOLUME_DOWN -> true.also { filled -= 15 }
        else -> super.onKeyDown(keyCode, event)
    }
}
