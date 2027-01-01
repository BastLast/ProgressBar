package com.bastlast.progressbar.levels

import android.os.Bundle
import android.provider.Settings
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.max
import kotlin.math.min

/**
 * Turn the brightness of the screen well up; who already has it high first turns it down. Nobody can be asked for the
 * highest value Android knows: with their slider at its end, some phones only tell 100 out of 255, the rest being kept
 * for the sun, and the brighter the sun they are made for, the less they tell: about 64 on a Pixel 11 Pro. What
 * counts is how much brighter it is than at its dimmest since the level opened.
 */
class Brightness : Level(sign = R.string.sign16) {
    private var dimmest = Int.MAX_VALUE

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.ROTATION, 12_000, 0f, 360f)
        every(100) {
            val brightness = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS, 0)
            dimmest = min(dimmest, brightness)
            val goal = min((dimmest * BRIGHTER).toInt().coerceIn(BRIGHT, HIGHEST), max(dimmest, 1) * FAR_BRIGHTER)
            // At its highest from the start, there is nothing to turn up yet
            filled = if (brightness >= goal && dimmest < goal) FULL else (brightness * FULL / goal).coerceAtMost(FULL - 1)
        }
    }

    private companion object {
        const val BRIGHTER = 1.5f

        /** Who starts in the dark has to go past this, which is beyond the middle of the slider. */
        const val BRIGHT = 30

        /** That much brighter is enough, whatever the phone tells: from one end of the slider to the other always wins. */
        const val FAR_BRIGHTER = 10
        const val HIGHEST = 250
    }
}
