package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * The zero of the number is a basket: throw the ball into it, three times. The level is to think of it, not to aim: a
 * throw that goes roughly that way goes in, however a hand throws, straight at the hoop or over it. Each miss makes the
 * next throw easier. The crowd leans on the bar, follows the ball with its eyes, and has feelings. As on iPhone.
 *
 * HARDCORE: the basket goes from side to side. A throw meant for where it is, or for where it will be, goes in; another one
 * is a fall.
 */
class ZeroBasket : Level() {
    private enum class Ball { WAITING, HELD, FLYING, IN_THE_NET, LOOSE }

    private class Sample(val at: Long, val x: Float, val y: Float)

    private class Fan(val x: Float, val up: Float, val size: Float, val seed: Float, val shade: Float, val isPainted: Boolean, var duck: Float = 0f)

    private class Confetti(var x: Float, var y: Float, var speedX: Float, var speedY: Float, val isPainted: Boolean)

    private val scene: Scene by lazy { Scene(this, R.string.scene60, step = ::step, draw = { paint() }, touch = ::touch) }
    private val stillZero by lazy { scene.digit(number.text.lastIndexOf('0').coerceAtLeast(0)) }
    private val stillEight by lazy { scene.digit(0) }

    /** They go from side to side in the hard version. */
    private val zero get() = RectF(stillZero).apply { offset(drift, 0f) }
    private val eight get() = RectF(stillEight).apply { offset(drift, 0f) }
    private fun drift(time: Float) = if (isHard) sin(time * GOES_PACE) * GOES else 0f
    private val drift get() = drift(scene.time)

    /** Where the hoop is, and the ball, for a hand that cannot see. */
    @VisibleForTesting
    internal val hoop get() = zero.centerX() to zero.centerY()

    @VisibleForTesting
    internal val isWaiting get() = ball == Ball.WAITING

    @VisibleForTesting
    internal val rest get() = home.x to home.y
    override val fuse = 40

    /** Where the ball lies on the floor, far enough to the left for the throw to go up and along. */
    private val floor get() = scene.edges.bottom - 22
    private val home get() = PointF(-scene.edges.width() * 0.235f, floor - RADIUS)

    private var ball = Ball.WAITING

    @get:VisibleForTesting
    internal val isFlying get() = ball == Ball.FLYING
    private var x = Float.NaN
    private var y = 0f
    private var speedX = 0f
    private var speedY = 0f
    private var turned = 0f
    private var misses = 0
    private var squash = 0f
    private var idle = 0f
    private val trail = ArrayDeque<Sample>()

    /** How hard the net and the board swing, and how the crowd takes it, from 0 to 1. */
    private var sway = 0f
    private var joy = 0f
    private var gloom = 0f
    private val confetti = mutableListOf<Confetti>()
    private val path = Path()

    private val crowd by lazy {
        val dice = Random(8)
        val seats = ((scene.reach - 26 - CROWD_FROM) / SEAT).toInt()
        (1 downTo 0).flatMap { row ->
            (0..seats - row).flatMap { seat ->
                listOf(-1, 1).map { side ->
                    val x = side * (CROWD_FROM + (seat + row / 2f) * SEAT + dice.nextFloat() * 7)
                    val shade = if (row == 1) 0.2f + dice.nextFloat() * 0.1f else 0.45f + dice.nextFloat() * 0.35f
                    Fan(x, row * 21f, 9f + dice.nextFloat() * 2.5f, dice.nextFloat() * 6, shade, row == 0 && dice.nextInt(4) == 0)
                }
            }
        }
    }

    override val stepSound = Sound.NET

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> when {
                isInReach(finger) -> {
                    ball = Ball.HELD
                    trail.clear()
                    follow(finger)
                }
                zero.contains(finger.x, finger.y) -> sway = 1f
                finger.y in -70f..12f -> crowd.filter { it.up == 0f }.minBy { abs(it.x - finger.x) }.takeIf { abs(it.x - finger.x) < SEAT }?.duck = 1f
            }
            MotionEvent.ACTION_MOVE -> if (ball == Ball.HELD) follow(finger)
            MotionEvent.ACTION_UP -> if (ball == Ball.HELD) letGo(finger)
            MotionEvent.ACTION_CANCEL -> if (ball == Ball.HELD) drop()
        }
    }

    /** On its way back, it is also taken from where it is going. */
    private fun isInReach(finger: PointF) = when (ball) {
        Ball.WAITING -> hypot(finger.x - x, finger.y - y) < GRIP
        Ball.LOOSE, Ball.IN_THE_NET -> hypot(finger.x - x, finger.y - y) < GRIP || hypot(finger.x - home.x, finger.y - home.y) < GRIP
        else -> false
    }

    private fun follow(finger: PointF) {
        x = finger.x.coerceIn(home.x - LEASH, home.x + LEASH)
        y = finger.y.coerceIn(home.y - LEASH, scene.edges.bottom - RADIUS - 5)
        remember(finger)
    }

    private fun remember(finger: PointF) {
        val now = scene.touchedAt
        trail.addLast(Sample(now, finger.x, finger.y))
        while (now - trail.first().at > FLICK_MS) {
            trail.removeFirst()
        }
    }

    private fun letGo(finger: PointF) {
        remember(finger)
        val start = trail.first()
        val seconds = (trail.last().at - start.at).coerceAtLeast(12) / 1000f
        val upwards = (start.y - finger.y) / seconds
        if (upwards < A_THROW) drop() else fly((finger.x - start.x) / seconds, upwards)
    }

    /** Thrown towards the hoop, the ball goes through it, although it curves on its way; elsewhere, it goes as it is thrown. */
    private fun fly(sideways: Float, upwards: Float) {
        val rise = y - zero.centerY()
        val across = zero.centerX() - x
        val needed = sqrt(2 * GRAVITY * (rise + ABOVE))
        val up = (upwards * STRENGTH).coerceIn(needed, needed * 1.2f)
        val flight = (up + sqrt(up * up - 2 * GRAVITY * rise)) / GRAVITY
        // Where it will be by then
        val meets = across + drift(scene.time + flight) - drift
        val askew = min(abs(atan2(sideways, upwards) - atan2(across, rise)), abs(atan2(sideways, upwards) - atan2(meets, rise))) * DEGREES
        val aim = if (askew < FORGIVEN + misses * FORGIVEN_MORE) meets else sideways / upwards * rise
        speedX = aim.coerceIn(-3 * abs(across), 3 * abs(across)) / flight
        speedY = -up
        ball = Ball.FLYING
    }

    private fun drop() {
        ball = Ball.LOOSE
        speedX = 0f
        speedY = 0f
    }

    private fun step(seconds: Float) {
        if (x.isNaN()) {
            x = home.x
            y = home.y
        }
        val before = x
        when (ball) {
            Ball.HELD -> squash = squash.towards(0.06f, 12f, seconds)
            Ball.WAITING -> {
                // It would like to play
                idle += seconds
                if (idle > IDLE_SECONDS) {
                    idle = 0f
                    drop()
                    speedY = -170f
                }
            }
            Ball.FLYING -> repeat(SLICES) { if (ball == Ball.FLYING) fall(seconds / SLICES) }
            Ball.IN_THE_NET -> {
                speedY += GRAVITY * seconds
                y += speedY * seconds
                x = zero.centerX()
                if (y > zero.bottom + LONGEST_NET) ball = Ball.LOOSE
            }
            Ball.LOOSE -> roll(seconds)
        }
        turned += (x - before) / RADIUS * DEGREES
        if (ball != Ball.HELD) squash *= exp(-seconds * 11)
        sway *= exp(-seconds * 2.5f)
        joy = max(0f, joy - seconds / 1.3f)
        gloom = max(0f, gloom - seconds / 1.5f)
        crowd.forEach { it.duck = max(0f, it.duck - seconds * 1.6f) }
        confetti.forEach {
            it.speedY += 420 * seconds
            it.speedX *= exp(-seconds)
            it.x += it.speedX * seconds
            it.y += it.speedY * seconds
        }
        confetti.removeAll { it.y > floor }
    }

    private fun fall(seconds: Float) {
        speedY += GRAVITY * seconds
        x += speedX * seconds
        y += speedY * seconds
        if (hypot(x - zero.centerX(), y - zero.centerY()) < PULL) {
            score()
            return
        }
        val wall = scene.edges.right - RADIUS
        if (abs(x) > wall) {
            x = x.coerceIn(-wall, wall)
            speedX *= -BOUNCE
        }
        if (speedY > 0 && y > home.y) {
            misses++
            gloom = 1f
            ball = Ball.LOOSE
            fall()
        }
    }

    /** Bounces lower and lower, and rolls back to its place. */
    private fun roll(seconds: Float) {
        speedY += GRAVITY * 1.5f * seconds
        y += speedY * seconds
        if (y >= home.y && speedY > 0) {
            y = home.y
            squash = max(squash, min(0.34f, speedY / 1_700))
            speedY = if (speedY > 110) -speedY * 0.52f else 0f
        }
        speedX = speedX.towards((home.x - x) * 4.5f, 5f, seconds)
        x += speedX * seconds
        if (speedY == 0f && y == home.y && abs(home.x - x) < 0.5f) ball = Ball.WAITING
    }

    private fun score() {
        ball = Ball.IN_THE_NET
        x = zero.centerX()
        y = zero.centerY()
        speedX = 0f
        speedY = 130f
        sway = 1f
        joy = 1f
        gloom = 0f
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        repeat(26) {
            val side = if (it % 2 == 0) 1 else -1
            confetti += Confetti(side * (scene.reach * (0.45f + Random.nextFloat() * 0.5f)), -30f, -side * Random.nextFloat() * 130, -170 - Random.nextFloat() * 190, it % 3 != 0)
        }
        filled += 34
    }

    /** Thrown away from the player, it looks smaller and smaller, down to the hole of the zero; out of the net, it comes nearer again. */
    private fun far() = when (ball) {
        Ball.FLYING -> 1 - ((hypot(x - zero.centerX(), y - zero.centerY()) - 20) / 170).coerceIn(0f, 1f)
        Ball.IN_THE_NET -> 1f
        Ball.LOOSE -> 1 - ((y - zero.bottom) / (home.y - zero.bottom)).coerceIn(0f, 1f)
        else -> 0f
    }

    private fun Canvas.paint() {
        if (x.isNaN()) return
        val far = far()
        floor(far)
        // Where the board goes by, it hides them, and not the other way round
        if (isHard) crowd.forEach { fan(it) }
        withTranslation(sin(scene.time * 30) * sway * sway * 3) { board() }
        if (!isHard) crowd.forEach { fan(it) }
        confetti.forEach { drawRect(it.x - 3, it.y - 2, it.x + 3, it.y + 2 + sin(it.y / 9) * 2, scene.solid(if (it.isPainted) scene.fill else scene.ink)) }
        if (ball == Ball.IN_THE_NET) {
            ball(far)
            net()
        } else {
            net()
            ball(far)
        }
    }

    private fun Canvas.floor(far: Float) {
        val (bottom, edge) = scene.edges.bottom to scene.edges.right + 4
        // The boards, from the bar down
        drawRect(-scene.reach + 8, scene.dp(8), scene.reach - 8, floor - DEEP, scene.solid(scene.shade(0.065f)))
        for (post in -4..4) drawLine(post * (scene.reach - 12) / 4, scene.dp(8) + 2, post * (scene.reach - 12) / 4, floor - DEEP - 2, scene.line(scene.shade(0.15f), 4f))
        drawRect(-edge, floor - DEEP, edge, bottom + 2, scene.solid(scene.shade(0.13f)))
        for (plank in -9..9) drawLine(plank * 52f, floor - DEEP, plank * 76f, bottom + 2, scene.line(scene.ground.faded(0.55f), 2f))
        drawArc(-250f, floor - 2 * DEEP + 4, 250f, floor - 4, 0f, 180f, false, scene.line(scene.shade(0.34f), 3f))
        // Under the ball, smaller when it is high and farther when it is thrown
        val size = RADIUS * (1.05f - 0.6f * ((home.y - y) / 300).coerceIn(0f, 1f))
        val at = floor - far * DEEP * 0.7f
        drawOval(x - size, at - size * 0.22f, x + size, at + size * 0.22f, scene.solid(if (scene.isInkDark) scene.ink.faded(0.35f) else scene.ground.faded(0.8f)))
    }

    private fun Canvas.ball(far: Float) {
        val size = RADIUS - far * (RADIUS - zero.width() * 0.19f)
        withTranslation(x, y + size) {
            scale(1 + squash, 1 - squash)
            translate(0f, -size)
            drawCircle(0f, 0f, size + 3, scene.solid(scene.ground))
            drawCircle(0f, 0f, size, scene.solid(scene.fill))
            withRotation(turned) {
                val seam = scene.line(scene.onFill, size / 9)
                drawLine(-size, 0f, size, 0f, seam)
                drawLine(0f, -size, 0f, size, seam)
                drawArc(-size * 2.1f, -size, -size * 0.45f, size, -52f, 104f, false, seam)
                drawArc(size * 0.45f, -size, size * 2.1f, size, 128f, 104f, false, seam)
            }
        }
    }

    /** Hung from the ceiling, the number painted on it. */
    private fun Canvas.board() {
        val (left, right) = eight.left - 20 to zero.right + 20
        val (top, bottom) = zero.top - 15 to zero.bottom + 9
        for (side in listOf(left + 26, right - 26)) drawLine(side, top, side, scene.edges.top - 4, scene.line(scene.shade(0.3f), 6f))
        drawRoundRect(left, top, right, bottom, 9f, 9f, scene.solid(scene.shade(0.13f)))
        drawRoundRect(left, top, right, bottom, 9f, 9f, scene.line(scene.shade(0.5f), 3.5f))
        drawText(number.text.toString(), scene.numberX + drift, scene.baseline, writing)
    }

    private val writing: Paint by lazy { scene.lettering(scene.ink) }

    /** Three rows of stitches under the zero; they swing, and let the ball push them aside. */
    private fun Canvas.net() {
        val top = zero.bottom + 9
        val bottom = top + LONGEST_NET
        val middle = zero.centerX()
        val half = zero.width() * 0.42f
        val swing = sin(scene.time * 16) * sway * 9
        fun across(row: Int, knot: Float): Float {
            val low = row / 3f
            val push = if (ball == Ball.IN_THE_NET) max(0f, 1 - abs(y - (top + (bottom - top) * low)) / 22) * 6 else 0f
            return middle + knot / 2 * (half * (1 - 0.38f * low) + push) + swing * low * low
        }
        path.rewind()
        for (row in 0 until 3) {
            for (knot in -2..2) {
                for (lean in LEANS) {
                    val (from, to) = if (row % 2 == 0) knot.toFloat() to knot + lean else knot + lean to knot.toFloat()
                    if (abs(from) > 2 || abs(to) > 2) continue
                    path.moveTo(across(row, from), top + (bottom - top) * row / 3)
                    path.lineTo(across(row + 1, to), top + (bottom - top) * (row + 1) / 3)
                }
            }
        }
        drawPath(path, scene.line(scene.shade(0.8f), 2f))
        drawLine(middle - half - 3, top, middle + half + 3, top, scene.line(scene.fill, 6f))
    }

    /** Its elbows on the bar, its eyes on the ball; it jumps, or hides its disappointment behind. */
    private fun Canvas.fan(fan: Fan) {
        val edge = -scene.dp(8)
        val wave = abs(sin(scene.time * 9 + fan.seed))
        val down = max(gloom * 0.55f, sin(fan.duck * PI.toFloat() / 2)) * 26
        val colour = scene.shade(fan.shade)
        save()
        clipRect(fan.x - SEAT, scene.edges.top, fan.x + SEAT, edge)
        translate(fan.x, edge - 20 - fan.up + down - joy * wave * 20 - sin(scene.time * 2 + fan.seed) * 1.5f)
        if (joy > 0.05f) {
            val up = min(1f, joy * 3)
            for (side in SIDES) drawLine(side * fan.size, 12f, side * (fan.size + 5 + wave * 2), 12 - 32 * up, scene.line(colour, 5f))
        }
        drawRoundRect(-fan.size - 3, 9f, fan.size + 3, 70f, 9f, 9f, scene.solid(if (fan.isPainted) scene.fill else colour))
        drawCircle(0f, 0f, fan.size + 2.5f, scene.solid(scene.ground))
        drawCircle(0f, 0f, fan.size, scene.solid(colour))
        val far = hypot(x - fan.x, y + 28).coerceAtLeast(1f)
        val (eyeX, eyeY) = (x - fan.x) / far * 3.2f to (y + 28) / far * 3.2f
        for (side in SIDES) drawCircle(eyeX + side * 3.2f, eyeY - 1, 1.6f, scene.solid(scene.ground))
        if (joy > 0.3f) drawCircle(eyeX, eyeY + 4, 2.4f, scene.solid(scene.ground))
        restore()
    }

    private companion object {
        const val RADIUS = 24f

        /** How far the basket goes, and how fast, in the hard version. */
        const val GOES = 105f
        const val GOES_PACE = 0.55f
        const val LONGEST_NET = 48f
        const val GRIP = 56f
        const val LEASH = 80f
        const val FLICK_MS = 90
        const val STRENGTH = 0.8f
        const val A_THROW = 200f
        const val GRAVITY = 900f
        const val IDLE_SECONDS = 2.4f

        /** How high over the hoop the weakest throw still goes. */
        const val ABOVE = 46f
        const val BOUNCE = 0.7f
        const val SLICES = 4
        const val DEGREES = 57.3f

        /** How far the floor goes behind the ball. */
        const val DEEP = 34f

        /** From the middle of the bar to the first of the crowd, and from one to the next. */
        const val CROWD_FROM = 116f
        const val SEAT = 28f
        val SIDES = floatArrayOf(-1f, 1f)
        val LEANS = floatArrayOf(-0.5f, 0.5f)

        /** How near the middle of the zero the ball is caught. */
        const val PULL = 32f

        /** How many degrees beside the hoop a throw may go and still be meant for it, and what a miss adds to them. */
        const val FORGIVEN = 32f
        const val FORGIVEN_MORE = 14f
    }
}
