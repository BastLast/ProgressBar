package com.bastlast.progressbar.levels

import android.os.Bundle
import android.widget.SeekBar
import com.bastlast.progressbar.R

/** Let go of the slider where the bar is full, which is not at its end. */
class SliderStop : Level(R.layout.slider) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        findViewById<SeekBar>(R.id.slider).setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
            private var value = 0

            override fun onProgressChanged(seekBar: SeekBar, position: Int, fromUser: Boolean) {
                value = if (position > PEAK) FULL - 2 * (position - PEAK) else FULL * position / PEAK
                bar.setProgress(value, true)
            }

            override fun onStartTrackingTouch(seekBar: SeekBar) = Unit

            override fun onStopTrackingTouch(seekBar: SeekBar) {
                // A finger is not that precise: almost full is full
                filled = if (value >= ALMOST_FULL) FULL else value
            }
        })
    }

    private companion object {
        const val PEAK = 40
        const val ALMOST_FULL = 97
    }
}
