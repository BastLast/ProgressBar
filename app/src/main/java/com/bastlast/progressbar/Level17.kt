package com.bastlast.progressbar

import android.view.KeyEvent

/** Turn the volume up, with the buttons on the side of the phone. */
class Level17 : Level(R.layout.activity_level17) {
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean = when (keyCode) {
        KeyEvent.KEYCODE_VOLUME_UP -> true.also { filled += 10 }
        KeyEvent.KEYCODE_VOLUME_DOWN -> true.also { filled -= 10 }
        else -> super.onKeyDown(keyCode, event)
    }
}
