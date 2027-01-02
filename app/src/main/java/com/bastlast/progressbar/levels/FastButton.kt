package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.max

/**
 * Press fast: the bar leaks. It is a rubber tube with a hole, and the button is the handle of the pump that blows it up.
 *
 * HARDCORE: twice as fast, and a press is worth less.
 */
class FastButton : Level(R.layout.one_button) {
    private val scene: Scene by lazy { Scene(this, R.string.scene5, behind = true, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    private val handle: View by lazy { findViewById(R.id.button) }
    private val gain get() = hard(9, 7)
    private val leak get() = hard(80L, 40L)
    override val fuse = 20

    /** How far down the handle is, and where each stroke of air is in the pipe. */
    private var push = 0f
    private val strokes = FloatArray(6) { -1f }
    private var last = 0
    private var beat = 0f
    private var full = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        every(leak) { filled -= 1 }
    }

    override fun press(view: View) {
        filled += gain
        push = 1f
        last = (last + 1) % strokes.size
        strokes[last] = 0f
    }

    private fun step(seconds: Float) {
        push = push.towards(if (handle.isPressed) 0.8f else 0f, if (handle.isPressed) 30f else 11f, seconds)
        beat = max(0f, beat - seconds * 6)
        full = full.towards(filled / 100f, 12f, seconds)
        for (one in strokes.indices) if (strokes[one] >= 0) {
            strokes[one] += seconds * 3.2f
            if (strokes[one] >= 1) {
                strokes[one] = -1f
                beat = 1f
            }
        }
        scene.put(handle, 0f, HANDLE + push * STROKE)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        pump(scene.reach, BARREL, HANDLE + push * STROKE, strokes)
        gasp(BARREL - 10, push)
        rubber(scene.reach, full, beat, filled == FULL)
    }

    private companion object {
        /** Where the handle is when it is up, how far it goes down, and where the barrel starts. */
        const val HANDLE = 72f
        const val STROKE = 20f
        const val BARREL = 132f
    }
}
