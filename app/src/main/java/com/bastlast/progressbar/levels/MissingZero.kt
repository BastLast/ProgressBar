package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * A sign at night, whose tube is the bar: it shines as much as it says, 10 %. Its last tube is missing, and nothing lies
 * on the pavement; but there is a full moon, as round as a zero, which can be taken down.
 *
 * HARDCORE: the sign goes to and fro on its tube. The moon let go beside the socket is a fall.
 */
class MissingZero : Level() {
    private val street: Scene by lazy { Scene(this, R.string.scene85, behind = true, step = ::step, draw = { paint() }) }

    /** The moon goes over the number and the bar. */
    private val sky: Scene by lazy { Scene(this, R.string.scene85, draw = { paintMoon() }, touch = ::touch).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO } }
    private val crayon by lazy { Crayon(street) }
    private val over by lazy { Crayon(sky) }
    private val moon = PointF(Float.NaN, 0f)

    /** The middle of the board, and since when the moon is in it. */
    private var middle = 0f
    private var all = 0f
    private val moth = PointF(-60f, 50f)

    /** What is left of the wobble of the moon, of a spark and of the trouble a finger makes; when the next spark comes, and where. */
    private var wobble = 0f
    private var spark = 0f
    private var trouble = 0f
    private var nextSpark = 1.2f
    private var isSparkLow = true
    override val fuse = 30

    /** Where the finger holds the moon. */
    private var grip: PointF? = null

    /** Between the way back and the number. */
    private val homeX get() = -street.reach * 0.52f

    internal val moonAt get() = moon.x to moon.y

    /** Where the missing tube goes. */
    internal val socketAt get() = middle + GAP to ROW

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        street
        sky
        filled = 10
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (all == 0f) {
                if (abs(finger.x - moon.x) < 46 && abs(finger.y - moon.y) < 46) {
                    grip = PointF(finger.x - moon.x, finger.y - moon.y)
                    wobble = 1f
                } else if (abs(finger.x - middle) < BOARD / 2 && abs(finger.y - ROW) < 50) {
                    // The sign does not like to be touched
                    trouble = 1f
                    crackle()
                }
            }
            MotionEvent.ACTION_MOVE -> grip?.let { moon.set(finger.x - it.x, finger.y - it.y) }
            MotionEvent.ACTION_UP -> if (grip != null) {
                grip = null
                drop()
            }
            MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun drop() {
        val (x, y) = socketAt
        val near = if (isHard) 38 else 50
        if (abs(moon.x - x) < near && abs(moon.y - y) < near) {
            all = 0.01f
            wobble = 0f
            sky.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            play(Sound.CLICK)
        } else if (moon.y > 0) {
            // Only the sky holds it
            if (isHard) fall()
        }
    }

    private fun crackle() {
        spark = 1f
        isSparkLow = !isSparkLow
        play(Sound.SPARK)
    }

    private fun step(seconds: Float) {
        // It starts on the right, and takes its time
        middle = if (isHard) 170 * cos(street.time * 2 * PI.toFloat() / 7.5f) else 0f
        wobble = max(0f, wobble - seconds * 1.3f)
        spark = max(0f, spark - seconds * 2.4f)
        trouble = max(0f, trouble - seconds * 1.8f)
        if (moon.x.isNaN()) moon.set(homeX, HOME_Y)
        if (all > 0) {
            all += seconds
            moon.set(moon.x.towards(middle + GAP, 20f, seconds), moon.y.towards(ROW, 20f, seconds))
            // All of it lights up first, when it is a hundred
            if (all > LIGHTING_SECONDS && filled < FULL) filled = FULL
        } else {
            if (grip == null) moon.set(moon.x.towards(homeX, 3f, seconds), moon.y.towards(HOME_Y, 3f, seconds))
            if (street.time >= nextSpark) {
                nextSpark = street.time + 3.2f
                crackle()
            }
        }
        // From one light to the other
        val light = middle + if (all > 0) GAP else ZERO
        moth.x = moth.x.towards(light + 54 * sin(street.time * 1.9f) + 9 * sin(street.time * 7), 3f, seconds)
        moth.y = moth.y.towards(ROW - 62 + 16 * sin(street.time * 3.8f), 3f, seconds)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val lit = flickering(1 - 0.5f * trouble)
        val whole = flickering(min(1f, all * 3))
        nightStreet(street.edges.right + 4, street.reach, street.edges.bottom)
        signBoard(street.reach, middle, BOARD, max(0.1f, whole), isHard)
        neon("1", middle + ONE, ROW, lit, ink)
        neon("0", middle + ZERO, ROW, lit, ink)
        neon("%", middle + PERCENT, ROW, max(0.55f * lit, whole), ink)
        emptySocket(middle + GAP, ROW)
        if (spark > 0) spark(middle + GAP, ROW + if (isSparkLow) 27 else -27, spark)
        moth(moth.x, moth.y, 24 * sin(street.time * 1.9f + 1.2f))
    }

    private fun Canvas.paintMoon() = over.run {
        canvas = this@paintMoon
        if (!moon.x.isNaN()) at(moon.x, moon.y) { moon(14 * wobble * sin(wobble * 16), min(1f, all * 4)) }
    }

    private companion object {
        /** Where the 1, the 0, what is missing and the % are, from the middle of the board. */
        const val ONE = -95f
        const val ZERO = -37f
        const val GAP = 21f
        const val PERCENT = 92f
        const val BOARD = 296f
        const val ROW = 90f
        const val HOME_Y = -96f
        const val LIGHTING_SECONDS = 0.45f
    }
}
