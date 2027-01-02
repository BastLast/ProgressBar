package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.view.doOnLayout
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import java.util.Calendar
import java.util.Locale
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * The cuckoo clock of the game is wrong: turn its hands to the time it really is. Its cuckoo comes out now and then to
 * see, shakes its head at any other time, and sings at the right one.
 *
 * HARDCORE: the clock is seen in a mirror, its hands go the other way round, and no plate tells the time they show.
 */
class WrongClock : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene58, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }

    /** What the hands show, in minutes since noon or midnight: at first at least three hours away. */
    @VisibleForTesting
    internal var shown = (now() + Random.nextInt(185, 535)) % HALF_DAY
        private set

    /** Which way the hands go round for the finger. */
    @VisibleForTesting
    internal val way get() = hard(1, -1)
    override val fuse = 50

    /** How far round a turn of the hand held goes, in minutes; none is held at 0. */
    private var turning = 0
    private var lastAngle = 0f
    private var moved = false

    /** For how long it has been right, in seconds. */
    private var correctFor = 0f

    /** The cuckoo: how far out of its door, how much it still says no, and when it comes to see. */
    private var out = 0f
    private var no = 0f
    private var nextLook = 2.5f

    /** In the middle, or a little to the left on a small screen, where the clues would cover it. */
    @VisibleForTesting
    internal val middle get() = PointF(min(0f, scene.reach - CLUES - RADIUS), 8f)
    private val low get() = scene.edges.bottom - BAR_UP

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = UNSET
            verticalBias = 0.08f
        }
        number.textSize = 76f
        scene.keepScreenOn = true
        findViewById<View>(R.id.level).doOnLayout { bar.translationY = low * scene.unit }
    }

    private fun now(): Float {
        val now = Calendar.getInstance()
        return now[Calendar.HOUR] * 60 + now[Calendar.MINUTE] + now[Calendar.SECOND] / 60f
    }

    private fun away() = abs(shown - now()).let { min(it, HALF_DAY - it) }

    private fun touch(action: Int, finger: PointF) {
        val x = (finger.x - middle.x) * way
        val y = finger.y - middle.y
        val angle = Math.toDegrees(atan2(x, -y).toDouble()).toFloat()
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                turning = if (hypot(x, y) < RADIUS * 1.35f) handAt(angle, hypot(x, y)) else 0
                moved = false
                // Poked in its door, it comes to see who it is
                if (turning == 0 && abs(x) < 34 && y < -RADIUS) nextLook = 0f
            }
            MotionEvent.ACTION_MOVE -> if (turning > 0) {
                shown = (shown + between(lastAngle, angle) / 360 * turning + HALF_DAY) % HALF_DAY
                moved = true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (turning > 0 && moved && away() > CLOSE_ENOUGH) {
                    no = 1f
                    play(Sound.CLICK)
                }
                turning = 0
            }
        }
        lastAngle = angle
    }

    /** The closest hand, but the short one is out of reach near the edge. */
    private fun handAt(angle: Float, distance: Float): Int {
        val hours = abs(between(shown / 2, angle))
        val minutes = abs(between(shown * 6 % 360, angle))
        return if (distance < RADIUS * 0.65f && hours < minutes) HALF_DAY else HOUR
    }

    /** The shortest way from an angle to another. */
    private fun between(from: Float, to: Float) = ((to - from) % 360 + 540) % 360 - 180

    private fun step(seconds: Float) {
        if (away() <= CLOSE_ENOUGH && correctFor == 0f) play(Sound.CUCKOO)
        correctFor = if (away() <= CLOSE_ENOUGH) correctFor + seconds else 0f
        filled = (correctFor * FULL).toInt()
        no = max(0f, no - seconds / 1.1f)
        nextLook -= seconds
        if (nextLook < -LOOKING) nextLook = 3f + Random.nextFloat() * 3
        out = out.towards(if (correctFor > 0) 1f else if (no > 0.1f) 0.9f else if (nextLook < 0) 0.72f else 0f, if (correctFor > 0) 7f else 11f, seconds)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val (x, y) = middle.x to middle.y
        pendulum(x, y + RADIUS + 16, low - 42)
        chalet(x, y, RADIUS, !isHard)
        val song = if (correctFor > 0) min(1f, correctFor * 3) else 0f
        cuckoo(x, y - RADIUS - 8, out, if (song > 0) 0f else sin(time * 2.6f) * way, no, song)
        if (song > 0) cuckooSong(x, y - RADIUS - 30, song)
        cuckooDial(x, y, RADIUS, isHard)
        carvedHand(x, y, shown / 2 * way, RADIUS * 0.55f, 8f, ink)
        carvedHand(x, y, shown * 6 * way, RADIUS * 0.84f, 5f, fill)
        at(x, y, turn = Calendar.getInstance()[Calendar.SECOND] * 6f * way) { line(0f, 14f, 0f, -RADIUS + 8, shade(0.6f), 2f) }
        disc(x, y, 6f, ink)
        disc(x, y, 2.5f, ground)
        val minutes = shown.toInt()
        if (!isHard) write(String.format(Locale.getDefault(), "%d:%02d", (minutes / HOUR + 11) % 12 + 1, minutes % HOUR), x, y + RADIUS + 19, 18f, ink)
    }

    internal companion object {
        /** The width of the clues, from the end of the bar; how far that one is from the bottom of the screen. */
        const val CLUES = 262f
        const val BAR_UP = 24f
        const val RADIUS = 88f
        private const val LOOKING = 1.3f
        private const val HOUR = 60
        private const val HALF_DAY = 720
        private const val CLOSE_ENOUGH = 4f
    }
}
