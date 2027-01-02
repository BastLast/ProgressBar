package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.sign
import kotlin.math.sin

/**
 * A safe to crack: the phone is turned like a steering wheel, and its dial goes the same way, only faster. Its three
 * notches are not shown but felt, as [SafeLock] tells, in the hand first, then by the pointer, the ring around the dial
 * and a faint noise. Staying on one draws its bolt and fills a third of the bar. Gravity tells how far the phone is
 * turned, or the gyroscope when it lies flat. A finger does not turn the dial: the safe leans, as the phone should.
 *
 * HARDCORE: a watchman goes by, now and then. His light is seen under the door first; as long as it is in the room, the
 * phone must be still. See SafeCrackingHard.
 */
class SafeCracking : SensorLevel(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_GYROSCOPE) {
    override val isStepFelt = false

    private val scene: Scene by lazy { Scene(this, R.string.scene89, step = ::step, draw = { paint() }, touch = ::touch) }
    private val vibrator by lazy { getSystemService<Vibrator>() }

    @VisibleForTesting
    internal val lock = SafeLock()

    /** How far the phone is turned, clockwise. */
    @VisibleForTesting
    internal var angle = 0f
    private val gravity = FloatArray(2)
    private var readings = 0
    private var upright: Float? = null
    private var rotation: Int? = null
    private var lastTurn = 0L

    private var shownAngle = 0f

    /** The last tooth felt, fading: it kicks the pointer to one side and lights the ring. */
    private var kick = 0f
    private var side = 1f
    private var ring = 0f
    private var clack = 0f
    private var opening = 0f
    private val raccoon by lazy { Raccoon(scene) }

    @VisibleForTesting
    internal val watchman by lazy { if (isHard) Watchman(scene) else null }
    override val fuse = 75
    private val bolts = FloatArray(lock.notches.size) { 1f }

    /** The dial gives way a little under the finger, never more, and the safe leans with it. */
    private var grip: Float? = null
    private var give = 0f

    /** The safe leans one way then the other, now and then, for who does not turn the phone: how far along that is, up to 1. */
    private var leaning = 1f
    private var leaningWay = 1f
    private var stillFor = LEAN_EVERY - 1.2f
    private var stillAt = 0f

    /** From 1 to 0 as soon as the phone turns: the safe then stands still, and only the dial moves. */
    private var calm = 1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onPause() {
        super.onPause()
        vibrator?.cancel()
        readings = 0
        upright = null
        lastTurn = 0
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) weigh(event) else spin(event)
    }

    private fun weigh(event: SensorEvent) {
        // Coming from another screen, the display may still be turning: the phone is not
        window.decorView.display?.rotation?.takeIf { it != rotation }?.let {
            rotation = it
            readings = 0
            upright = null
        }
        val (right, up) = event.onScreen(this)
        // A shaken phone weighs more or less than it should: that is no turning
        if (hypot(hypot(right, up), event.values[2]) !in LIGHTEST..HEAVIEST) {
            return
        }
        val kept = if (readings++ == 0) 0f else SMOOTHING
        gravity[0] = gravity[0] * kept + right * (1 - kept)
        gravity[1] = gravity[1] * kept + up * (1 - kept)
        if (hypot(gravity[0], gravity[1]) < STANDING) {
            upright = null
            return
        }
        val now = Math.toDegrees(atan2(-gravity[0], gravity[1]).toDouble()).toFloat()
        upright?.let { angle += (now - it + 540) % 360 - 180 }
        upright = now
    }

    private fun spin(event: SensorEvent) {
        if (upright == null && lastTurn != 0L) {
            // The gyroscope counts anticlockwise
            angle -= Math.toDegrees(event.values[2].toDouble()).toFloat() * (event.timestamp - lastTurn) / 1e9f
        }
        lastTurn = event.timestamp
    }

    private fun touch(action: Int, finger: PointF) {
        val at = Math.toDegrees(atan2(finger.y - DIAL_Y, finger.x).toDouble()).toFloat()
        when (action) {
            MotionEvent.ACTION_DOWN -> if (hypot(finger.x, finger.y - DIAL_Y) < DIAL + 24) grip = at
            MotionEvent.ACTION_MOVE -> grip?.let { give = ((at - it + 540) % 360 - 180).coerceIn(-GIVE, GIVE) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (grip != null) {
                    vibrate(0.3f)
                    lean(if (give < 0) -1f else 1f)
                }
                grip = null
            }
        }
    }

    private fun lean(way: Float) {
        leaning = 0f
        leaningWay = way
        stillAt = angle
        stillFor = 0f
    }

    private fun step(seconds: Float) {
        val before = lock.drawn
        val tooth = lock.turn(angle, seconds)
        if (tooth > 0) feel(tooth)
        if (lock.drawn > before) {
            clack = 1f
            vibrate(1f, CLACK_MS)
            play(Sound.CLICK)
        }
        // The last point is that of the door
        val share = ((lock.drawn + lock.held) * (FULL - 1) / bolts.size).toInt()
        if (share != filled) filled = share

        val turned = (angle - shownAngle) * (18 * seconds).coerceAtMost(1f)
        shownAngle += turned
        if (abs(turned) > 0.02f) side = -sign(turned)
        kick = (kick - seconds * 7).coerceAtLeast(0f)
        ring = (ring - seconds * 4).coerceAtLeast(0f)
        clack = (clack - seconds * 2.2f).coerceAtLeast(0f)
        if (grip == null) give = give.towards(0f, 14f, seconds)
        bolts.indices.forEach {
            val goal = if (it < lock.drawn) 0f else if (it == lock.drawn) 1 - lock.held * 0.7f else 1f
            bolts[it] = bolts[it].towards(goal, 18f, seconds)
        }
        leaning += seconds / LEANING_SECONDS
        invite(seconds)
        raccoon.live(seconds, angle, kick, isGlad = clack > 0.1f || lock.isOpen, isAfraid = watchman?.isNear == true)
        watchman?.let { if (!lock.isOpen && it.sees(angle, seconds)) fall() }
        if (lock.isOpen) {
            opening += seconds
            if (opening >= OPENING_SECONDS) filled = FULL
        }
    }

    private fun invite(seconds: Float) {
        stillFor += seconds
        calm = calm.towards(if (abs(angle - stillAt) < STARTED) 1f else 0f, 12f, seconds)
        if (abs(angle - stillAt) > TURNED || lock.isOn || lock.isOpen || grip != null) {
            stillAt = angle
            stillFor = 0f
        }
        if (stillFor > LEAN_EVERY) lean(-leaningWay)
    }

    private fun feel(tooth: Float) {
        kick = tooth
        ring = maxOf(ring, tooth)
        if (lock.isOn) side = -side
        vibrate(tooth)
        play(Sound.PRESS, 1 + 0.6f * lock.held, tooth * 0.8f)
    }

    /** As a game and not as a touch: phones often silence the vibrations of the touches. */
    private fun vibrate(strength: Float, milliseconds: Long = 0) {
        val vibrator = vibrator ?: return
        val isGraded = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator.hasAmplitudeControl()
        // What cannot be softer is shorter
        val long = if (milliseconds > 0) milliseconds else if (isGraded) 10 + (12 * strength).toLong() else 5 + (22 * strength).toLong()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = VibrationEffect.createOneShot(long, if (isGraded) (45 + 210 * strength).toInt().coerceAtMost(255) else VibrationEffect.DEFAULT_AMPLITUDE)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                vibrator.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(effect, GAME)
            }
            return
        }
        @Suppress("DEPRECATION")
        vibrator.vibrate(long, GAME)
    }

    private fun Canvas.paint() {
        val lean = if (leaning < 1) leaningWay * LEAN * sin(2 * PI.toFloat() * leaning) * (1 - leaning * 0.5f) * calm else 0f
        floor()
        watchman?.room(this)
        if (watchman == null) sack(scene, (opening - 0.5f).coerceIn(0f, 1f))
        withTranslation(0f, DIAL_Y) {
            withRotation(lean + give * 0.4f) { safe(lean) }
        }
        raccoon.draw(this, lock.near)
        watchman?.light(this)
    }

    private fun Canvas.floor() {
        drawRect(scene.edges.left, 216f, scene.edges.right, scene.edges.bottom, scene.solid(scene.shade(0.12f)))
        drawLine(scene.edges.left, 216f, scene.edges.right, 216f, scene.line(scene.shade(0.24f), 3f))
    }

    /** Around the middle of its dial. */
    private fun Canvas.safe(lean: Float) {
        val ajar = ((opening - 0.12f) / SWING_SECONDS).coerceIn(0f, 1f).let { it * it * (3 - 2 * it) }
        if (ajar > 0) treasure()
        // The wall the bolts go into
        for (row in bolts.indices) {
            val y = (row - 1) * 54f
            drawRoundRect(DOOR + 8, y - 17, DOOR + 40, y + 17, 6f, 6f, scene.solid(scene.shade(0.3f)))
            if (ajar == 0f) drawRoundRect(DOOR - 20, y - 10, DOOR + 30 * bolts[row], y + 10, 5f, 5f, scene.solid(scene.ink))
        }
        withScale(1 - ajar * 0.86f, 1f, -DOOR, 0f) {
            drawRoundRect(-DOOR, -DOOR_HALF, DOOR, DOOR_HALF, 18f, 18f, scene.solid(scene.shade(0.12f)))
            drawRoundRect(-DOOR, -DOOR_HALF, DOOR, DOOR_HALF, 18f, 18f, scene.line(scene.ink, 4f))
            for (y in listOf(-52f, 52f)) {
                drawLine(-DOOR - 8, y - 14, -DOOR - 8, y + 14, scene.line(scene.ink, 8f))
            }
            dial(lean)
        }
    }

    /** What was worth so many bolts: bars. */
    private fun Canvas.treasure() {
        drawRoundRect(-DOOR, -DOOR_HALF, DOOR, DOOR_HALF, 18f, 18f, scene.solid(scene.shade(0.05f)))
        drawRoundRect(-DOOR, -DOOR_HALF, DOOR, DOOR_HALF, 18f, 18f, scene.line(scene.shade(0.4f), 4f))
        for ((x, y) in BARS) {
            drawRoundRect(x - 48, y - 13, x + 48, y + 13, 8f, 8f, scene.solid(scene.fill))
        }
    }

    private fun Canvas.dial(lean: Float) {
        // What the hand feels, for who feels nothing
        if (ring > 0) drawCircle(0f, 0f, DIAL + 9, scene.line((if (lock.isOn) scene.fill else scene.ink).faded(ring * 0.8f), 3f + 3 * ring))
        drawCircle(0f, 0f, DIAL, scene.solid(scene.ground))
        drawCircle(0f, 0f, DIAL, scene.line(scene.ink, 4f))
        withRotation((shownAngle + lean) * GEAR + give) {
            for (tick in 1 until 36) {
                val isLong = tick % 3 == 0
                withRotation(tick * 10f) { drawLine(0f, -DIAL + 9, 0f, -DIAL + if (isLong) 20 else 15, scene.line(scene.shade(0.7f), if (isLong) 3.5f else 2.5f)) }
            }
            // The mark, thicker for an instant when a bolt is drawn
            drawLine(0f, -DIAL + 10, 0f, -DIAL + 24, scene.line(scene.fill, 9f + clack * 9))
            wheel()
        }
        withTranslation(0f, -DIAL - 20) {
            withRotation(side * kick * 20) {
                val size = 1 + lock.near * 0.2f + clack * 0.3f
                withScale(size, size) {
                    drawPath(POINTER, scene.line(scene.shade(0.12f), 5f))
                    drawPath(POINTER, scene.solid(scene.ink))
                }
            }
        }
    }

    /** The knob is a steering wheel. */
    private fun Canvas.wheel() {
        drawCircle(0f, 0f, WHEEL, scene.line(scene.ink, 7f))
        drawLine(-WHEEL, 0f, WHEEL, 0f, scene.line(scene.ink, 7f))
        drawLine(0f, 0f, 0f, WHEEL, scene.line(scene.ink, 7f))
        drawCircle(0f, 0f, 9f, scene.solid(scene.ink))
    }

    private companion object {
        const val LIGHTEST = 7.5f
        const val HEAVIEST = 12.5f
        const val SMOOTHING = 0.6f

        /** Under this weight along the screen, the phone lies too flat for gravity to tell how it turns. */
        const val STANDING = 3f

        /** How much faster than the phone the dial turns. */
        const val GEAR = 3f
        const val GIVE = 7f
        const val CLACK_MS = 45L

        /** How far the safe leans, how long, and how often while the phone is not turned this far. */
        const val LEAN = 4f
        const val LEANING_SECONDS = 1.5f
        const val LEAN_EVERY = 4.5f
        const val TURNED = 4f
        const val STARTED = 1.5f

        const val SWING_SECONDS = 0.6f
        const val OPENING_SECONDS = 1.1f
        const val DOOR = 180f
        const val DOOR_HALF = 93f
        const val DIAL_Y = 122f
        const val DIAL = 68f
        const val WHEEL = 32f
        val BARS = listOf(-20f to 74f, 88f to 74f, 34f to 42f)
        val POINTER = Path().apply {
            moveTo(-10f, 0f)
            lineTo(10f, 0f)
            lineTo(0f, 17f)
            close()
        }
        val GAME by lazy { AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build() }
    }
}
