package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.widget.SeekBar
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

/**
 * Let go of the slide where the bar is full, which is not at its end: it is that of a trombone, and only one place gives the
 * right note.
 *
 * HARDCORE: the right note wanders, and has to be held for two seconds. Letting go is a fall.
 */
class SliderStop : Level(R.layout.slider) {
    private val scene: Scene by lazy { Scene(this, R.string.scene8, behind = true, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    private val slider: SeekBar by lazy { findViewById(R.id.slider) }
    override val fuse = 30

    /** Where the slide is and looks to be, from 0 to 1, and how right that is, from 0 to 100. */
    private var position = 0f
    private var shown = 0f
    private var value = 0f

    /** How right it was lately, and when: a finger slips as it is lifted. */
    private val lately = ArrayDeque<Pair<Float, Float>>()
    private var isHeld = false
    private var takenAt = 0f
    private var blow = 0f
    private var right = 0f

    /** How long the right note has been held, in the HARDCORE mode. */
    private var held = 0f

    /** Where the right note is. */
    @VisibleForTesting
    internal val peak get() = hard(PEAK, PEAK + 0.13f * sin(scene.time * 0.45f))

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        slider.max = STEPS
        slider.alpha = 0f
        findViewById<View>(R.id.level).doOnLayout { place() }
        // It is taken by its slide, which does not jump under a finger that comes down elsewhere
        slider.setOnTouchListener { _, event -> event.actionMasked == MotionEvent.ACTION_DOWN && abs(event.x - slider.paddingLeft - position * TRAVEL * scene.unit) > GRIP * scene.unit }
        slider.setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
            override fun onProgressChanged(seekBar: SeekBar, position: Int, fromUser: Boolean) {
                this@SliderStop.position = position / STEPS.toFloat()
                listen()
            }

            override fun onStartTrackingTouch(seekBar: SeekBar) {
                isHeld = true
                takenAt = position
            }

            override fun onStopTrackingTouch(seekBar: SeekBar) {
                isHeld = false
                Sounds.stop(Sound.TROMBONE)
                if (isHard) {
                    // Only touched, it was not played
                    if (abs(position - takenAt) > MOVED) fall()
                    return
                }
                // A finger is not that precise: almost full is full, were it just before it was lifted
                val best = lately.filter { scene.time - it.first < LIFTING_S }.maxOfOrNull { it.second } ?: 0f
                filled = if (max(best, value) >= ALMOST_FULL) FULL else value.toInt()
            }
        })
    }

    override fun onPause() {
        super.onPause()
        isHeld = false
        Sounds.stop(Sound.TROMBONE)
    }

    /** Under the finger, the slider of the phone is the slide of the trombone. */
    private fun place() {
        val padding = slider.paddingLeft + slider.paddingRight
        slider.updateLayoutParams {
            width = (TRAVEL * scene.unit).toInt() + padding
            height = (HEIGHT * scene.unit).toInt()
        }
        slider.doOnLayout { scene.put(slider, FIRST + TRAVEL / 2, SLIDE) }
    }

    private fun listen() {
        value = (if (position > peak) FULL - FULL * (position - peak) else FULL * position / peak).coerceIn(0f, FULL.toFloat())
        bar.setProgress(value.toInt(), true)
    }

    private fun step(seconds: Float) {
        if (isHeld) lately += scene.time to value
        while (lately.size > 30) lately.removeFirst()
        shown = shown.towards(position, 26f, seconds)
        blow = blow.towards(if (isHeld || filled == FULL) 1f else 0f, 12f, seconds)
        right = right.towards(if (value >= ALMOST_FULL) 1f else value / 160, 14f, seconds)
        // The longer its slide, the lower it goes
        Sounds.loop(this, Sound.TROMBONE, if (isHeld) blow * (0.6f + 0.4f * right) else 0f, 2f.pow(-7 * shown / 12))
        if (!isHard || !isHeld || filled == FULL) return
        listen()
        held = if (value >= GOOD) held + seconds else (held - seconds).coerceAtLeast(0f)
        if (held > HOLDING) filled = FULL
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val idle = if (isHeld || position > 0) 0f else 3 * sin(time * 3)
        trombone(FIRST + TRAVEL * shown + idle, blow, right, if (isHeld) 1f else 0f)
        soundOf(205f, 78f, blow, right, scene.reach + 20)
        // How long it has been held
        if (isHard && held > 0) arc(FIRST + TRAVEL * shown, SLIDE, 27f, -90f, 360 * min(1f, held / HOLDING), ink, 4f)
    }

    private companion object {
        const val PEAK = 0.62f
        const val ALMOST_FULL = 92
        const val GOOD = 93
        const val LIFTING_S = 0.15f
        const val HOLDING = 2f
        const val STEPS = 1_000

        /** How far from its middle the slide can be taken, and how little it moves under a finger that only touches it. */
        const val GRIP = 42f
        const val MOVED = 0.03f

        /** Where the slide is at first, how far it goes, and how high it is. */
        const val FIRST = -130f
        const val TRAVEL = 220f
        const val SLIDE = 156f
        const val HEIGHT = 80f
    }
}
