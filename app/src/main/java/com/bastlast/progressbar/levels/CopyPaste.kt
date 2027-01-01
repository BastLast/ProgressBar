package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.Rect
import android.graphics.RectF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import androidx.annotation.IdRes
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.widget.doAfterTextChanged
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

/**
 * The piece of bar lies on the glass of a photocopier, and the frame is the sheet that comes out of it: copy the one
 * and paste it in the other, with the menu of the phone, until it is long enough. Each copy flies up to the bar.
 */
class CopyPaste : Level(R.layout.copy_paste) {
    override val whenLeft = WhenLeft.BURNS
    override val fuse = 75

    private val scene: Scene by lazy { Scene(this, R.string.scene31, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the piece and the frame are, in the drawing. */
    private val piece = RectF()
    private val sheet = RectF()

    /** Seconds since the last copy, where it goes on the bar, and since the machine was pressed for nothing. */
    private var copied = 9f
    private var before = 0
    private var pressed = 9f
    private val path = Path()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val piece = getString(R.string.piece)
        findViewById<EditText>(R.id.frame).apply {
            // The keyboard would cover the level, and has nothing to do here
            showSoftInputOnFocus = false
            doAfterTextChanged { text ->
                val from = filled
                filled = text.toString().count { it == piece[0] } * FULL / (PIECES * piece.length)
                if (filled > from) {
                    before = from
                    copied = 0f
                }
            }
        }
        scene.doOnLayout { find() }
    }

    private fun find() {
        val screen = findViewById<ViewGroup>(R.id.level)
        fun place(@IdRes id: Int, into: RectF) {
            val view = findViewById<View>(id)
            val box = Rect(0, 0, view.width, view.height)
            screen.offsetDescendantRectToMyCoords(view, box)
            into.set(scene.toX(box.left.toFloat()), scene.toY(box.top.toFloat()), scene.toX(box.right.toFloat()), scene.toY(box.bottom.toFloat()))
        }
        place(R.id.piece, piece)
        place(R.id.frame, sheet)
    }

    private fun touch(action: Int, @Suppress("UNUSED_PARAMETER") finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && pressed > COPY_SECONDS) pressed = 0f
    }

    private fun step(seconds: Float) {
        copied += seconds
        pressed += seconds
        if (piece.isEmpty) find()
    }

    private fun Canvas.paint() {
        if (piece.isEmpty) return
        tray()
        val busy = min(copied, pressed)
        // It works hard at it
        withTranslation(if (busy < COPY_SECONDS) sin(busy * 70) * 1.5f else 0f, 0f) { machine(busy) }
        if (copied < FLIGHT_SECONDS) flight(copied / FLIGHT_SECONDS)
    }

    /** What holds the sheet as it comes out. */
    private fun Canvas.tray() {
        val y = sheet.bottom + 11
        val metal = scene.shade(0.34f)
        for (x in listOf(sheet.left + 66, sheet.right - 52)) drawLine(x, y, x, y + 42, scene.line(scene.shade(0.22f), 9f))
        drawLine(sheet.left + 40, y + 42, sheet.right - 26, y + 42, scene.line(scene.shade(0.22f), 9f))
        path.rewind()
        path.moveTo(piece.right, y)
        path.lineTo(sheet.right + 4, y)
        path.quadTo(sheet.right + 19, y, sheet.right + 19, y - 17)
        drawPath(path, scene.line(metal, 9f))
        // The sheet goes on under the machine
        drawRoundRect(piece.right, sheet.top, sheet.right, sheet.bottom, 11f, 11f, scene.solid(scene.shade(0.1f)))
        drawRoundRect(piece.right, sheet.top, sheet.right, sheet.bottom, 11f, 11f, scene.line(scene.shade(0.34f), 2f))
    }

    private fun Canvas.machine(busy: Float) {
        val left = piece.left - 20
        val right = piece.right + 9
        val top = piece.top - 12
        val bottom = piece.bottom + 12
        // Its lid, which claps when it copies
        val clap = if (busy < COPY_SECONDS) sin(busy / COPY_SECONDS * PI.toFloat()) else 0f
        val high = min(top - LID, HIGHEST) * (1 - clap * 0.55f) + sin(scene.time * 1.6f) * 1.5f
        lid(left + 6, right - 6, 13f, top, high, scene.shade(0.3f))
        lid(left + 19, right - 19, 10f, top - 5, high - 12, scene.shade(0.62f))
        drawRoundRect(left - 2, top - 7, right + 2, bottom + 50, 15f, 15f, scene.solid(scene.ground))
        drawRoundRect(left, top - 5, right, bottom + 48, 13f, 13f, scene.solid(scene.shade(0.26f)))
        drawRoundRect(left, top - 5, right, bottom + 5, 13f, 13f, scene.solid(scene.shade(0.42f)))
        drawRoundRect(left + 9, top + 4, right - 9, bottom - 4, 7f, 7f, scene.solid(scene.ground))
        light(left + 14, right - 14, top + 9, bottom - 9, busy)
        keys(left, right, bottom + 27, busy)
    }

    private fun Canvas.lid(left: Float, right: Float, spread: Float, y: Float, high: Float, colour: Int) {
        path.rewind()
        path.moveTo(left, y)
        path.lineTo(left - spread, y - high)
        path.lineTo(right + spread, y - high)
        path.lineTo(right, y)
        path.close()
        drawPath(path, scene.solid(colour))
        drawPath(path, scene.line(colour, 6f))
    }

    /** It goes back and forth under the piece, and faster to copy it. */
    private fun Canvas.light(left: Float, right: Float, top: Float, bottom: Float, busy: Float) {
        val isBusy = busy < COPY_SECONDS
        val way = if (isBusy) busy / COPY_SECONDS else (1 - kotlin.math.cos(scene.time * 1.5f)) / 2
        val x = left + 5 + (right - left - 10) * way
        for (halo in 3 downTo 1) drawLine(x, top, x, bottom, scene.line(scene.ink.faded(if (isBusy) 0.3f else 0.16f), halo * 9f))
        drawLine(x, top, x, bottom, scene.line(scene.ink, 3.5f))
    }

    /** As many lamps as the machine has made copies, and the key that starts it. */
    private fun Canvas.keys(left: Float, right: Float, y: Float, busy: Float) {
        for (lamp in 0 until PIECES) {
            val isOn = filled >= (lamp + 1) * FULL / PIECES
            val x = left + 22 + lamp * 20
            drawRoundRect(x - 5.5f, y - 5.5f, x + 5.5f, y + 5.5f, 3f, 3f, scene.solid(if (isOn) scene.fill else scene.ground))
        }
        drawCircle(right - 26, y, if (busy < 0.15f) 10f else 12f, scene.solid(scene.fill))
    }

    private fun Canvas.flight(way: Float) {
        val half = scene.reach * 2 / PIECES
        val goal = -scene.reach + 2 * scene.reach * before / FULL + half / 2
        val eased = way * way * (3 - 2 * way)
        val x = sheet.left + 100 + (goal - sheet.left - 100) * eased
        val y = sheet.centerY() * (1 - eased)
        val wide = 90 + (half / 2 - 90) * eased
        val high = 14 - 6 * eased
        drawRoundRect(x - wide, y - high, x + wide, y + high, 8 * eased, 8 * eased, scene.solid(scene.fill))
    }

    private companion object {
        const val PIECES = 2
        const val COPY_SECONDS = 0.45f
        const val FLIGHT_SECONDS = 0.34f

        /** Where the top of the lid is, just under the bar. */
        const val LID = 26f
        const val HIGHEST = 70f
    }
}
