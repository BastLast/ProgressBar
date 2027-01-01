package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * What fills the bar is in a piggy bank: turn the phone upside down, then tap or shake it, for the coins to fall out. Or
 * break it, as most would rather do: each blow of the finger cracks it a little more, until it bursts. But
 * then its coins lie on the floor: they are still to be poured, upside down, or carried up one by one.
 */
class PiggyBank : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    override val isStepFelt = false

    private val scene: Scene by lazy { Scene(this, R.string.scene86, step = ::step, draw = { paint() }, touch = ::touch) }

    private val gravity = FloatArray(3)
    private var readings = 0

    /** How long the phone has been upside down, and since when it no longer is: a tap blurs that for an instant. */
    private var upsideDown = 0f
    private var upright = 0f
    private var lastTap = 0L
    private var taps = 0

    /** What falls to the bar, each on its way from 0 to 1, and what has reached it. */
    private val coins = mutableListOf<Float>()

    /** A coin left on the floor by the broken pig. */
    private class Loose(var x: Float, var y: Float, var speedX: Float, var speedY: Float)

    private val loose = mutableListOf<Loose>()
    private var held: Loose? = null

    @get:VisibleForTesting
    internal val coinsOnTheFloor get() = loose.map { it.x to it.y }

    private val grip = PointF()
    /** Where it stood: any lower, a finger taking a coin would call the bars of the system. */
    private val floor = BASE - COIN
    private var landed = 0

    /** How far the next coin sticks out of the slot: further once the pig is upside down. */
    private var out = 0f

    /** A piece of the pig, thrown from its middle that fast, in units a second, and turning. */
    private class Shard(val speedX: Float, val speedY: Float, val spin: Float, val size: Float)

    private var blows = 0
    private var shards = emptyList<Shard>()

    /** Seconds since it burst, or less than 0 while it holds. */
    private var burst = -1f

    private var jolt = 0f
    private var nudge = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onSensorChanged(event: SensorEvent) {
        val kept = if (readings++ == 0) 0f else SMOOTHING
        val (x, y) = event.onScreen(this)
        val pull = floatArrayOf(x, y, event.values[2])
        val change = sqrt(pull.indices.fold(0f) { sum, i -> sum + (pull[i] - gravity[i]) * (pull[i] - gravity[i]) })
        gravity.indices.forEach { gravity[it] = gravity[it] * kept + pull[it] * (1 - kept) }
        val now = SystemClock.uptimeMillis()
        if (kept > 0 && change > TAP && now - lastTap > APART_MS) {
            lastTap = now
            tap()
        }
    }

    /** The right way up, the coins only jump and fall back. */
    private fun tap() {
        jolt = 1f
        if (upsideDown >= SETTLED_SECONDS && taps < TAPS) {
            taps++
            coins += 0f
            out = 0f
        }
        // Shaken, those on the floor jump, and fall back
        if (upsideDown == 0f) loose.filter { it.y > floor - 4 }.forEach { it.speedY = -140 - Random.nextFloat() * 90 }
    }

    private fun touch(action: Int, finger: PointF) {
        if (burst >= 0) {
            carry(action, finger)
            return
        }
        if (action == MotionEvent.ACTION_DOWN && hypot(finger.x, finger.y - MIDDLE) < 100) {
            nudge = 1f
            if (burst < 0 && upsideDown == 0f && taps == 0) hit()
        }
    }

    private fun carry(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                held = loose.minByOrNull { hypot(it.x - finger.x, it.y - finger.y) }?.takeIf { hypot(it.x - finger.x, it.y - finger.y) < GRASP }
                held?.let { grip.set(finger.x - it.x, finger.y - it.y) }
            }
            MotionEvent.ACTION_MOVE -> held?.let {
                it.x = finger.x - grip.x
                it.y = finger.y - grip.y
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                // Only touched, it jumps
                held?.run {
                    speedX = 0f
                    speedY = if (y > floor - 4) -190f else 0f
                }
                held = null
            }
        }
    }

    /** Down is where the ground is: on the floor, or on the bar once the phone is upside down. */
    private fun roll(seconds: Float) {
        val isPouring = upsideDown > SETTLED_SECONDS
        loose.filter { it !== held }.forEach {
            it.speedY += (if (isPouring) -WEIGHT else WEIGHT) * seconds
            it.x = (it.x + it.speedX * seconds).coerceIn(-scene.reach + 20, scene.reach - 20)
            it.y += it.speedY * seconds
            if (it.y > floor) {
                it.y = floor
                val isLoud = it.speedY > 120
                if (isLoud) play(Sound.KNOCK, 1.8f, 0.3f)
                it.speedX *= 0.6f
                it.speedY = if (isLoud) -it.speedY * 0.35f else 0f
            }
        }
        // Poured or carried, one that reaches the bar is in it
        val arrived = loose.filter { it.y < COIN + 8 && (it === held || isPouring) && abs(it.x) < scene.reach + 20 }
        if (arrived.isEmpty()) return
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        if (held in arrived) held = null
        loose -= arrived.toSet()
        landed += arrived.size
    }

    private fun hit() {
        blows++
        jolt = 1f
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        if (blows < BLOWS) return
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        burst = 0f
        taps = TAPS
        shards = List(SHARDS) {
            val angle = PI.toFloat() * (1.1f + 0.8f * it / (SHARDS - 1)) + (Random.nextFloat() - 0.5f) * 0.3f
            val speed = 170 + Random.nextFloat() * 190
            Shard(cos(angle) * speed * 1.5f, sin(angle) * speed, (Random.nextFloat() - 0.5f) * 900, 14 + Random.nextFloat() * 20)
        }
        repeat(TAPS) {
            val side = it - (TAPS - 1) / 2f
            loose += Loose(side * 22, BASE - 70, side * 105, -230 - Random.nextFloat() * 90)
        }
    }

    private fun step(seconds: Float) {
        if (gravity[1] < -UPSIDE_DOWN) {
            upsideDown += seconds
            upright = 0f
        } else {
            upright += seconds
            if (upright > FORGIVEN_SECONDS) upsideDown = 0f
        }
        jolt = (jolt - seconds * 2.5f).coerceAtLeast(0f)
        nudge = (nudge - seconds * 1.5f).coerceAtLeast(0f)
        out = out.towards(if (upsideDown > SETTLED_SECONDS) 1f else 0.35f, 5f, seconds)
        if (burst >= 0) burst += seconds
        roll(seconds)
        for (i in coins.indices) coins[i] += seconds / FALL_SECONDS
        landed += coins.count { it >= 1 }
        coins.removeAll { it >= 1 }
        filled = landed * FULL / TAPS
    }

    private fun Canvas.paint() {
        coins.forEach { way ->
            // From the slot to the bar, faster and faster, spinning
            withTranslation(0f, (BASE - SLOT - COIN) * (1 - way * way)) { coin(cos(way * 9)) }
        }
        if (burst >= 0) {
            pieces()
            loose.forEach { withTranslation(it.x, it.y) { withRotation(it.x * 3) { coin(1f) } } }
            return
        }
        withTranslation(0f, BASE - sin(jolt * PI.toFloat()) * if (upsideDown > 0) 0f else 10f) {
            withRotation(sin(nudge * 4 * PI.toFloat()) * nudge * 9 + sin(jolt * 6 * PI.toFloat()) * jolt * 5) { pig() }
        }
    }

    /** They fly, and fall out of the screen. */
    private fun Canvas.pieces() = shards.forEachIndexed { i, shard ->
        withTranslation(shard.speedX * burst, BASE - 78 + shard.speedY * burst + 500 * burst * burst) {
            withRotation(shard.spin * burst) {
                val piece = Path().apply {
                    moveTo(-shard.size, -shard.size * 0.4f)
                    lineTo(shard.size * 0.3f, -shard.size)
                    lineTo(shard.size, shard.size * if (i % 2 == 0) 0.2f else 0.7f)
                    lineTo(-shard.size * 0.3f, shard.size * 0.8f)
                    close()
                }
                drawPath(piece, scene.solid(scene.fill))
            }
        }
    }

    /** One more piece of the crack for each blow, from the slot down its side. */
    private fun Canvas.crack() {
        val path = Path()
        CRACKS.take(blows).forEach { (x1, y1, x2, y2) ->
            path.moveTo(x1, y1)
            path.lineTo(x2, y2)
        }
        drawPath(path, scene.line(scene.ground, 4f))
    }

    /** Seen more or less from the side. */
    private fun Canvas.coin(turn: Float) = withScale(abs(turn).coerceAtLeast(0.15f), 1f) {
        drawCircle(0f, 0f, COIN, scene.solid(scene.ground))
        drawCircle(0f, 0f, COIN - 3, scene.solid(scene.ink))
        drawCircle(0f, 0f, COIN - 7, scene.line(scene.ground, 2.5f))
    }

    /** Its origin is between its feet, its slot is towards the bar. */
    private fun Canvas.pig() {
        // The next coin, half out: it says where they come from
        if (taps < TAPS) withTranslation(0f, -SLOT + 6 - out * 15) { coin(1f) }
        for (x in listOf(-46f, 24f)) drawRoundRect(x, -40f, x + 24, 0f, 8f, 8f, scene.solid(scene.fill))
        val tail = Path().apply {
            moveTo(-74f, -84f)
            cubicTo(-92f, -84f, -98f, -104f, -86f, -106f)
            cubicTo(-76f, -107f, -78f, -92f, -98f, -92f)
        }
        drawPath(tail, scene.line(scene.fill, 6f))
        drawOval(-80f, -SLOT, 74f, -20f, scene.solid(scene.fill))
        val ear = Path().apply {
            moveTo(26f, -116f)
            quadTo(38f, -146f, 62f, -142f)
            quadTo(66f, -120f, 54f, -100f)
            close()
        }
        drawPath(ear, scene.line(scene.ground, 9f))
        drawPath(ear, scene.solid(scene.fill))
        drawPath(ear, scene.line(scene.fill, 3f))
        drawRoundRect(62f, -94f, 92f, -56f, 12f, 12f, scene.line(scene.ground, 7f))
        drawRoundRect(62f, -94f, 92f, -56f, 12f, 12f, scene.solid(scene.fill))
        for (y in listOf(-82f, -68f)) drawCircle(80f, y, 3.5f, scene.solid(scene.ground))
        // Its eye shuts when it is shaken
        if (jolt > 0.3f) drawLine(38f, -92f, 50f, -92f, scene.line(scene.ground, 4f)) else drawCircle(44f, -92f, 5.5f, scene.solid(scene.ground))
        crack()
        // The slot, on its back
        drawLine(-20f, -SLOT + 6, 20f, -SLOT + 6, scene.line(scene.ground, 6f))
    }

    private companion object {
        const val BASE = 196f
        const val SLOT = 134f
        const val COIN = 17f
        const val MIDDLE = 110f
        const val UPSIDE_DOWN = 4f
        const val SMOOTHING = 0.85f

        /** In m/s² away from what the phone felt just before: a finger tapping its back is enough. */
        const val TAP = 3f
        const val APART_MS = 180L
        const val TAPS = 5
        const val BLOWS = 8
        const val GRASP = 44f
        const val WEIGHT = 1_100f
        const val SHARDS = 13
        val CRACKS = listOf(
            floatArrayOf(-8f, -128f, -18f, -108f), floatArrayOf(-18f, -108f, -4f, -92f), floatArrayOf(-4f, -92f, -20f, -72f), floatArrayOf(-18f, -108f, -40f, -98f),
            floatArrayOf(-4f, -92f, 18f, -84f), floatArrayOf(-20f, -72f, -6f, -48f), floatArrayOf(-20f, -72f, -48f, -66f)
        )
        const val SETTLED_SECONDS = 0.5f
        const val FORGIVEN_SECONDS = 0.4f
        const val FALL_SECONDS = 0.45f
    }
}
