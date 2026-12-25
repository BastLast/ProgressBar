package com.bastlast.progressbar.levels

import android.view.KeyEvent
import com.bastlast.progressbar.R

/** Turn the volume up, with the buttons on the side of the phone. */
class Level17 : Level(sign = R.string.sign17) {
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean = when (keyCode) {
        KeyEvent.KEYCODE_VOLUME_UP -> true.also { filled += 15 }
        KeyEvent.KEYCODE_VOLUME_DOWN -> true.also { filled -= 15 }
        else -> super.onKeyDown(keyCode, event)
    }
}
