package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.sqrt

/** Half of the bar is sand run down an hourglass: turn the phone upside down, and wait. */
class Hourglass : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val sketch by lazy { Sketch(this, R.string.scene50, ::step) { drawLevel(it) } }
    private var seconds = 0f

    /** What pulls the sand to the bottom of the screen, in m/s². */
    private var down = 0f

    /** Which end of the screen the sand lies towards: 0 for the bottom, 1 for the top. */
    private var side = 0f

    /** How much sand has gone from the bottom of the screen to its top, from 0 to 1. */
    private var gone = 0f

    /** The hourglass can be turned with a finger, but does not stay so. */
    private var turn = 0f
    private var lastTouch: Float? = null

    private val centreX get() = bar.left + bar.width / 2f
    private val centreY get() = (bar.bottom + sketch.height) / 2f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.progress = HALF
        filled = HALF
        sketch.keepScreenOn = true
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onSensorChanged(event: SensorEvent) {
        down = event.onScreen(this).second
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val angle = Math.toDegrees(atan2(event.y - centreY, event.x - centreX).toDouble()).toFloat()
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> lastTouch = angle.takeIf { hypot(event.x - centreX, event.y - centreY) < REACH_DP * sketch.dp }
            MotionEvent.ACTION_MOVE -> lastTouch?.let {
                turn += (angle - it + 540) % 360 - 180
                lastTouch = angle
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                turn = (turn + 540) % 360 - 180
                lastTouch = null
            }
        }
        return true
    }

    private fun step(elapsed: Float) {
        seconds += elapsed
        if (lastTouch == null) {
            turn -= turn * (elapsed * 7).coerceAtMost(1f)
        }
        if (down < -UPSIDE_DOWN) {
            side = (side + elapsed * 4).coerceAtMost(1f)
            gone += elapsed / FLOW_S
        } else if (down > UPSIDE_DOWN) {
            side = (side - elapsed * 4).coerceAtLeast(0f)
            gone -= elapsed / FLOW_S * 2
        }
        gone = gone.coerceIn(0f, 1f)
        filled = HALF + (gone * (FULL - HALF)).toInt()
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        val tall = ((height - bar.bottom) / 2f - 26 * dp).coerceAtMost(84 * dp)
        val wide = tall * 0.62f
        val neck = 4 * dp
        val x = centreX
        val y = centreY
        canvas.save()
        canvas.rotate(turn, x, y)

        val glass = Path().apply {
            for ((i, end) in listOf(-1f, 1f).withIndex()) {
                val a = -end * wide
                val b = end * wide
                if (i == 0) moveTo(x - wide, y - tall) else lineTo(x + wide, y + tall)
                if (i == 0) lineTo(x + wide, y - tall) else lineTo(x - wide, y + tall)
                val from = if (i == 0) b * -1 else a
                val away = end * tall
                cubicTo(x + from, y + away * 0.45f, x + if (i == 0) neck else -neck, y + away * 0.3f, x + if (i == 0) neck else -neck, y)
                cubicTo(x + if (i == 0) neck else -neck, y - away * 0.3f, x + from, y - away * 0.45f, x + from, y - away)
            }
            close()
        }
        canvas.drawPath(glass, solid(ground))
        canvas.save()
        canvas.clipPath(glass)
        drawSand(canvas, y, tall, 1, (1 - gone) * FULLEST, side)
        drawSand(canvas, y, tall, -1, gone * FULLEST, 1 - side)
        val running = (down < -UPSIDE_DOWN && gone < 1f) || (down > UPSIDE_DOWN && gone > 0f)
        if (running) {
            val way = if (down < 0) -1 else 1
            canvas.drawLine(x, y - way * 6 * dp, x, y + way * tall, stroke(fill, 3f))
        }
        canvas.restore()
        canvas.drawPath(glass, stroke(ink, 3f))
        for (end in listOf(-1, 1)) {
            canvas.drawLine(x - wide - 7 * dp, y + end * tall, x + wide + 7 * dp, y + end * tall, stroke(ink, 6f))
        }
        canvas.restore()
    }

    /** The sand of one bulb lies against its far end, or against the neck once upside down. */
    private fun Sketch.drawSand(canvas: Canvas, neck: Float, tall: Float, way: Int, amount: Float, onTheNeck: Float) {
        if (amount <= 0.005f) {
            return
        }
        val far = sqrt(1 - amount)
        val near = sqrt(amount)
        val from = far * (1 - onTheNeck)
        val to = 1 + (near - 1) * onTheNeck
        val a = neck + way * tall * from
        val b = neck + way * tall * to
        canvas.drawRect(0f, minOf(a, b), width.toFloat(), maxOf(a, b), solid(fill))
    }

    private companion object {
        const val HALF = 50
        const val UPSIDE_DOWN = 5f
        const val FLOW_S = 4f
        const val FULLEST = 0.8f
        const val REACH_DP = 100
    }
}
