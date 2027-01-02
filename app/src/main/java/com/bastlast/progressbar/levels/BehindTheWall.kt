package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.min
import kotlin.random.Random

/**
 * Somebody unrolls a carpet, which is the bar, and goes on behind a house: open its door when they get there. They never
 * slow down, and light a lamp at each of the four beats before the house; the four behind it are for the player to count.
 * Opened in time, the door is all that is left standing around them.
 *
 * HARDCORE: they never walk twice at the same pace. Opened at the wrong time, the door is a fall.
 */
class BehindTheWall : Level(R.layout.one_button) {
    private enum class State { RUNNING, SEEN, WON }

    private val scene: Scene by lazy { Scene(this, R.string.scene92, behind = true, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    private var state = State.RUNNING

    /** How far the bar is, 1 being its end, which it may pass unseen. */
    @VisibleForTesting
    internal var way = 0f
        private set
    private var seen = 0f
    private var clear = 0f
    private var open = 0f
    private var misses = 0
    private var fingerDown = false

    /** Seconds from one end to the other. */
    private val lasts by lazy { hard(FILLING_SECONDS, 100 / (18 + Random.nextFloat() * 14)) }
    override val fuse = 30

    /** How lit each lamp is. */
    private val beats = FloatArray(BEATS)

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        val button = findViewById<View>(R.id.button)
        findViewById<View>(R.id.level).doOnLayout {
            bar.translationY = GROUND * scene.unit
            button.translationY = bar.top + bar.height / 2f + (GROUND + KEY_UNDER) * scene.unit - (scene.height + bar.bottom) / 2f
        }
        // The instant that counts is when the finger lands, not when it leaves
        button.setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) {
                fingerDown = true
                stop()
            }
            false
        }
    }

    /** Without a finger: a keyboard, or TalkBack. */
    override fun press(view: View) {
        if (!fingerDown) stop()
        fingerDown = false
    }

    private fun stop() {
        if (state != State.RUNNING) {
            return
        }
        seen = 0f
        if (abs(way - 1) <= hard(if (misses == 0) STRICT else LENIENT, WINDOW_SECONDS / lasts)) {
            state = State.WON
            play(Sound.CLICK)
        } else {
            if (isHard) fall() else miss()
        }
    }

    private fun miss() {
        state = State.SEEN
        misses++
        shake()
    }

    private fun step(seconds: Float) {
        beats.indices.forEach { beats[it] = (beats[it] - seconds * 1.6f).coerceAtLeast(0f) }
        clear = clear.towards(if (state == State.SEEN) 1f else 0f, 14f, seconds)
        open = open.towards(if (state == State.RUNNING) 0f else 1f, 20f, seconds)
        when (state) {
            State.RUNNING -> run(seconds)
            State.SEEN -> {
                seen += seconds
                if (seen > SEEN_SECONDS) {
                    way = 0f
                    state = State.RUNNING
                }
            }
            State.WON -> {
                seen += seconds
                way = way.towards(1f, 20f, seconds)
                if (seen > FALL_SECONDS) filled = FULL
            }
        }
    }

    private fun run(seconds: Float) {
        val before = (way * 2 * BEATS).toInt()
        way += seconds / lasts
        val beat = (way * 2 * BEATS).toInt()
        if (beat > before && beat <= BEATS) {
            beats[beat - 1] = 1f
            play(Sound.STEP, Scale.speed(beat * 12), 0.6f)
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        if (way > 1 + TOO_LATE) {
            miss()
        }
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val reach = scene.reach
        val floor = GROUND - THICK
        val end = -reach + 2 * reach * min(way, 1f)
        box(-reach, floor, reach, GROUND + THICK, THICK, track)
        if (way > 0.01f) box(-reach, floor, maxOf(end, -reach + 2 * THICK), GROUND + THICK, THICK, fill)
        for (lamp in 0 until BEATS) streetLamp(-reach + reach * (lamp + 1) / BEATS - if (lamp == BEATS - 1) 14 else 0, floor, beats[lamp], way * 2 * BEATS >= lamp + 1)
        val isWon = state == State.WON
        // Late, it has run into the end of the house
        val man = { carpetMan(end, floor, 1 - min(way, 1f), way * 110, if (state == State.SEEN && way > 1.1f) 1f else 0f, if (isWon) min(1f, seen * 5) else 0f) }
        man()
        facade(reach + 14, floor, clear, open, if (isWon) seen - 0.18f else 0f, if (way > 0.5f && state == State.RUNNING) 1.3f else 0f, BEATS, reach / BEATS, reach / BEATS)
        // In the doorway, and then in the middle of nothing
        if (isWon) man()
    }

    private companion object {
        const val FILLING_SECONDS = 4f
        const val BEATS = 4
        const val STRICT = 0.08f
        const val LENIENT = 0.12f

        /** In the hard version, before or after: as fair at any pace. */
        const val WINDOW_SECONDS = 0.25f
        const val TOO_LATE = 0.25f
        const val SEEN_SECONDS = 1.5f
        const val FALL_SECONDS = 0.75f
        const val THICK = 8f

        /** How low the bar is, and the button under it. */
        const val GROUND = 112f
        const val KEY_UNDER = 78f
    }
}
