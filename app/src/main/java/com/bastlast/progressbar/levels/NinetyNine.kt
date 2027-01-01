package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.content.edit
import androidx.core.graphics.withRotation
import com.bastlast.progressbar.R
import java.text.NumberFormat

/**
 * The bar gets stuck at 99%, as they all do: leave, then come back. Any way out counts, even that of a phone
 * which closes the game, so all is written at once. A screen merely made again has not been left.
 *
 * HARDCORE: it gets stuck twice. Back once, it starts again and jams once more.
 */
class NinetyNine : Level() {
    override val whenLeft = WhenLeft.BURNS

    private val scene: Scene by lazy { Scene(this, R.string.scene99, step = ::step, draw = { paint() }, touch = ::touch) }
    private val kept by lazy { keptIn("level99") }
    private val percent = NumberFormat.getPercentInstance()

    /** Whether the player saw it stuck, then came back. */
    private var isBack = false
    private var amount = 0f
    private var stuck = false
    private var hiccup = 0f
    private var turned = 0f

    override val fuse = 60

    /** From the return to the end of the bar. */
    private var ending = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        // After a fall, all is forgotten
        if (isHard && startsOver) kept.edit(commit = true) { clear() }
        // Opened anew, when the game was killed before it could tell that it was left
        isBack = savedInstanceState == null && kept.getBoolean(STUCK, false)
        stuck = kept.getBoolean(STUCK, false)
        if (stuck) amount = FULL - 1f
    }

    override fun onStart() {
        super.onStart()
        isBack = isBack || kept.getBoolean(LEFT, false)
    }

    override fun onStop() {
        super.onStop()
        if (stuck && filled < FULL && !isChangingConfigurations) {
            write(LEFT)
        }
    }

    private fun write(key: String) = kept.edit(commit = true) { putBoolean(key, true) }

    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && stuck && !isBack && hiccup <= 0) {
            hiccup = HICCUP_SECONDS
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        }
    }

    private fun step(seconds: Float) {
        hiccup -= seconds
        when {
            // Won, it has nothing left to remember: what is written now would be found the next time
            filled == FULL -> turned += seconds * 700
            isBack && isHard && !kept.getBoolean(AGAIN, false) -> jamAgain()
            isBack -> {
                ending += seconds / ENDING_SECONDS
                turned += seconds * 700
                if (ending >= 1) {
                    // Won: next time, it gets stuck again
                    kept.edit(commit = true) { clear() }
                    filled = FULL
                } else {
                    filled = FULL - 1
                }
            }
            !stuck -> {
                amount = (amount + seconds * SPEED).coerceAtMost(FULL - 1f)
                filled = amount.toInt()
                turned += seconds * 400
                if (amount == FULL - 1f) {
                    stuck = true
                    write(STUCK)
                }
            }
            else -> {
                filled = if (hiccup > 0) FULL - 2 else FULL - 1
                // It turns, stops when it is hit, and turns again
                if (hiccup <= 0) turned += seconds * 400
            }
        }
    }

    /** Back for the first time: not yet. It falls down, and climbs again. */
    private fun jamAgain() {
        kept.edit(commit = true) { clear().putBoolean(AGAIN, true) }
        isBack = false
        stuck = false
        amount = HALF
    }

    private fun Canvas.paint() {
        drawText(percent.format(filled / 100.0), 0f, 66f, scene.lettering(scene.ink, 32f))
        val shaken = if (hiccup > 0) (if ((hiccup * 30).toInt() % 2 == 0) 4f else -4f) else 0f
        drawCircle(shaken, WHEEL_Y, WHEEL, scene.line(scene.track, 9f))
        val long = 90 + 270 * ending.coerceAtMost(1f)
        withRotation(turned, shaken, WHEEL_Y) {
            drawArc(shaken - WHEEL, WHEEL_Y - WHEEL, shaken + WHEEL, WHEEL_Y + WHEEL, 0f, long, false, scene.line(scene.fill, 9f))
        }
    }

    private companion object {
        const val STUCK = "stuck"
        const val LEFT = "left"
        const val AGAIN = "again"
        const val HALF = 50f
        const val SPEED = 60
        const val HICCUP_SECONDS = 0.5f
        const val ENDING_SECONDS = 0.9f
        const val WHEEL_Y = 130f
        const val WHEEL = 30f
    }
}
