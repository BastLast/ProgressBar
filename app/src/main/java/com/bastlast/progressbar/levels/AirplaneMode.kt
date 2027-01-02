package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.provider.Settings
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * The bar is a runway, and the plane on it is held by the waves of the phone: pushed, it brakes and rolls back. In
 * airplane mode the waves stop, and it takes off. A phone that was in airplane mode already has its plane in the air,
 * going round with nobody to talk to: leaving the mode lets it land. Either way the bar fills along with it.
 *
 * What counts is that the mode changed since the level was first opened, even if it was changed back meanwhile. The
 * plane waits for the player to be back from the settings before it goes, so as to be seen.
 *
 * HARDCORE: it has to do both, take off and land, or the reverse, half of the bar each: the phone ends as it was.
 */
class AirplaneMode : Level() {
    override val whenLeft = WhenLeft.BURNS

    /** What the plane is doing: held on the ground then off, or going round, leaving to turn back, and landing. */
    private enum class Flight { HELD, TAKE_OFF, ROUND, AWAY, LANDING }

    private class Puff(val x: Float, val y: Float, val size: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, if (startedFlying) R.string.scene30_air else R.string.scene30, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Whether the phone was in airplane mode when the level was opened, and whether that has changed since. */
    private var startedFlying = false
    private var hasChanged = false
    private var flight = Flight.HELD

    /** Seconds since [flight] last changed. */
    private var age = 0f

    /** Where the middle of the plane is; and its attitude, in radians: 0 is level, flying to the right, seen from its side. */
    private val place = PointF()
    private var yaw = 0f
    private var pitch = 0f
    private var bank = 0f
    private var size = 1f

    /** From 0 to 1, how far its wheels are out. */
    private var gear = 1f

    /** How far it goes round, in radians: it starts from the left, and passes in front of the number first. */
    private var turn = 0.6f

    /** How far it was pushed along the runway, how fast it moves there, and where the finger took it. */
    private var pushed = 0f
    private var speed = 0f
    private var held: Float? = null
    private var hasBraked = false

    /** Seconds left to rock, once touched in the air. */
    private var rocking = 0f

    /** From 0 to 1, how strong the waves are; and how much stronger while they hold the plane back. */
    private var waves = 0f
    private var surge = 0f
    private var rings = 0f

    /** How hard the windsock is blown by the plane that passes. */
    private var gust = 0f
    private val puffs = mutableListOf<Puff>()
    private var nextPuff = 0f

    @VisibleForTesting
    internal val planeOnScreen get() = scene.toScreen(place.x, place.y)

    /** Whether the first half of the HARDCORE mode is done. */
    private var isBack = false
    override val fuse = 120

    private val start get() = -scene.reach + TAIL + 6
    private val stop get() = scene.reach - NOSE - 6
    private val touchdown get() = -scene.reach * 0.45f

    /** Where the line of the ground is for the middle of a plane that stands on it. */
    private val standing = -THICK / 2 - HIGH

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startedFlying = savedInstanceState?.getBoolean(STARTED_FLYING) ?: isFlying()
        hasChanged = savedInstanceState?.getBoolean(HAS_CHANGED) ?: false
        flight = if (startedFlying) Flight.ROUND else Flight.HELD
        waves = if (isFlying()) 0f else 1f
        bar.isInvisible = true
        scene.takeNumber()
        every(100) { hasChanged = hasChanged || isFlying() != startedFlying }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(STARTED_FLYING, startedFlying)
        outState.putBoolean(HAS_CHANGED, hasChanged)
    }

    private fun isFlying(): Boolean = Settings.Global.getInt(contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) != 0

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.x - place.x) < TAIL + 14 && abs(finger.y - place.y) < 48) {
                if (flight == Flight.HELD) held = finger.x - pushed else if (flight == Flight.ROUND) rocking = ROCKING_SECONDS
            }
            MotionEvent.ACTION_MOVE -> held?.let {
                // It follows the finger less and less
                val pull = finger.x - it
                pushed = if (pull > 0) FARTHEST * (1 - exp(-pull / FARTHEST)) else -8 * (1 - exp(pull / 30))
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> held = null
        }
    }

    private fun step(seconds: Float) {
        age += seconds
        val before = place.x
        val isCalled = (if (isBack) isFlying() == startedFlying else hasChanged) && hasWindowFocus()
        when (flight) {
            Flight.HELD -> if (isCalled && held == null) go(Flight.TAKE_OFF) else hold(seconds)
            Flight.TAKE_OFF -> takeOff()
            Flight.ROUND -> goRound(seconds, isCalled)
            Flight.AWAY -> goAway(seconds)
            Flight.LANDING -> land()
        }
        if (flight == Flight.HELD) place.set(start + pushed, standing)
        rocking = max(0f, rocking - seconds)
        fill()
        blow(seconds, if (seconds > 0) (place.x - before) / seconds else 0f)
        waves = waves.towards(if (isFlying()) 0f else 1f, 5f, seconds)
        rings += seconds * (0.42f + 0.5f * surge)
    }

    private fun go(next: Flight) {
        flight = next
        age = 0f
    }

    /** The waves pull it back, the more so as it was pushed far; its nose dips when it brakes. */
    private fun hold(seconds: Float) {
        val strain = (pushed / FARTHEST).coerceIn(0f, 1f)
        if (strain > 0.6f && !hasBraked) {
            hasBraked = true
            play(Sound.KNOCK, 1.6f, 0.4f)
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        } else if (strain < 0.2f) {
            hasBraked = false
        }
        surge = surge.towards(strain, 10f, seconds)
        if (held == null) {
            speed = speed.towards(-pushed * 2.6f, 5f, seconds)
            pushed += speed * seconds
        } else {
            speed = 0f
        }
        pitch = pitch.towards(-0.07f * strain, 9f, seconds)
    }

    private fun takeOff() {
        val from = start + pushed
        val x = from + PULL * age * age / 2
        // It lifts off half way, on a curve
        val flown = max(0f, x - LIFT_OFF * scene.reach)
        place.set(x, standing - CLIMB * flown * flown)
        pitch = min(flown / 110, 1f) * 0.12f + atan(2 * CLIMB * flown) * 0.75f
        gear = 1 - ((flown - 60) / 160).coerceIn(0f, 1f)
        surge = 0f
    }

    private fun goRound(seconds: Float, isCalled: Boolean) {
        turn += seconds * 2 * PI.toFloat() / ROUND_SECONDS * if (isCalled) 2.2f else 1f
        val near = sin(turn)
        val across = ACROSS * scene.reach
        place.set(-across * cos(turn), sky + near * DEEP + sin(scene.time * 1.7f) * 3)
        yaw = PI.toFloat() / 2 - turn
        bank = 0.3f + sin(rocking * 22) * 0.3f * rocking / ROCKING_SECONDS
        size = 0.86f + 0.16f * near
        gear = 0f
        pitch = 0f
        // Behind the number and on its way to the left, it is where it can go and turn back from
        val behind = (turn / PI.toFloat()) % 2
        if (isCalled && behind in 1.4f..1.75f) {
            speed = across * near * 2 * PI.toFloat() / ROUND_SECONDS * 2.2f
            go(Flight.AWAY)
        }
    }

    /** The middle of its rounds: that of the number. */
    private val sky get() = scene.digit(0).centerY()

    private fun goAway(seconds: Float) {
        speed = speed.towards(-620f, 4f, seconds)
        place.offset(speed * seconds, -14 * seconds)
        yaw = yaw.towards(-(turn / (2 * PI.toFloat())).toInt() * 2 * PI.toFloat() - PI.toFloat(), 5f, seconds)
        bank = bank.towards(0f, 5f, seconds)
        if (place.x < scene.edges.left - 60) go(Flight.LANDING)
    }

    private fun land() {
        val from = scene.edges.left - 80
        val air = (touchdown - from) / LANDING_SPEED
        yaw = 0f
        bank = 0f
        size = 1f
        gear = 1f
        if (age < air) {
            // It rounds out before it touches
            val left = 1 - age / air
            place.set(from + LANDING_SPEED * age, standing - APPROACH * left * left)
            pitch = 0.09f - 0.3f * left * left
        } else {
            val rolled = age - air
            val far = stop - touchdown
            val seconds = 2 * far / (LANDING_SPEED + LAST_SPEED)
            val slowing = (LANDING_SPEED - LAST_SPEED) / seconds
            val time = min(rolled, seconds)
            if (place.x < touchdown) {
                play(Sound.KNOCK, 1.3f, 0.35f)
                repeat(5) { puffs += Puff(touchdown - 6 - it * 7, -THICK / 2 - 3, 4f + it) }
            }
            place.set(touchdown + LANDING_SPEED * time - slowing * time * time / 2, standing)
            pitch = 0.09f * exp(-6 * rolled)
        }
    }

    /** Up to where the bar is full: along with the plane, and to its very end when the plane is at that of the runway. */
    private val edge: Float
        get() {
            val reach = scene.reach
            return when (flight) {
                Flight.TAKE_OFF -> -reach + (place.x - start - pushed) * 2 * reach / (reach - start - pushed)
                Flight.LANDING -> -reach + (place.x + reach) * 2 * reach / (stop + reach)
                else -> -reach
            }.coerceIn(-reach, reach)
        }

    /** Said again until it is heard: the bar holds its breath while the player is being asked something. */
    private fun fill() {
        val isOver = if (flight == Flight.LANDING) place.x >= stop - 1 else flight == Flight.TAKE_OFF && place.x > scene.edges.right + TAIL
        val full = ((edge / scene.reach + 1) * FULL / 2).toInt()
        if (isHard) {
            if (isOver && !isBack) turnBack() else if (full > 0) filled = (if (isBack) FULL / 2 else 0) + if (isOver) FULL / 2 else min(full, FULL - 1) / 2
            return
        }
        if (full > 0) filled = if (isOver) FULL else min(full, FULL - 1)
    }

    /** In the air, it goes round until it is called; on the ground, it rolls back to where it takes off. */
    private fun turnBack() {
        isBack = true
        filled = FULL / 2
        if (flight == Flight.TAKE_OFF) {
            turn = 0.6f
            go(Flight.ROUND)
        } else {
            pushed = place.x - start
            speed = 0f
            go(Flight.HELD)
        }
    }

    /** What the plane stirs as it rolls: the windsock, and some dust. */
    private fun blow(seconds: Float, pace: Float) {
        val passes = exp(-((place.x - scene.reach * SOCK) / 90).let { it * it }) * min(1f, abs(pace) / 400)
        gust = max(gust * exp(-1.5f * seconds), if (flight == Flight.TAKE_OFF || flight == Flight.LANDING) passes else 0f)
        nextPuff -= seconds
        if (flight == Flight.TAKE_OFF && place.y == standing && age > 0.15f && nextPuff <= 0) {
            nextPuff = 0.05f
            puffs += Puff(place.x - TAIL + 8, -THICK / 2 - 4 - Random.nextFloat() * 6, 3f + Random.nextFloat() * 3)
        }
        puffs.removeAll {
            it.age += seconds
            it.age > PUFF_SECONDS
        }
    }

    private fun Canvas.paint() {
        waves()
        val isBehind = (flight == Flight.ROUND && sin(turn) < 0) || flight == Flight.AWAY
        if (isBehind) plane()
        tower()
        sock()
        number()
        runway()
        puffs.forEach {
            val gone = it.age / PUFF_SECONDS
            drawCircle(it.x - gone * 14, it.y - gone * 8, it.size * (1 + gone), scene.solid(scene.ink.faded(0.3f * (1 - gone))))
        }
        if (!isBehind) plane()
    }

    /** Cut out from the plane when it passes behind. */
    private fun Canvas.number() {
        val writing = scene.lettering(scene.ink)
        val outline = scene.lettering(scene.ground).apply {
            style = Paint.Style.STROKE
            strokeWidth = 7f
            strokeJoin = Paint.Join.ROUND
        }
        listOf(outline, writing).forEach { drawText(number.text.toString(), scene.numberX, scene.baseline, it) }
    }

    /** They come from the phone in the hand, below the drawing, and are heard as far as the runway. */
    private fun Canvas.waves() {
        if (waves < 0.02f) return
        val source = scene.edges.bottom + 6
        val far = source - THICK / 2 - 10
        for (ring in 0 until RINGS) {
            val gone = (rings + ring / RINGS.toFloat()) % 1
            val radius = 12 + (far - 12) * gone
            val seen = min(1f, gone * 6) * sqrt(1 - gone) * waves * (0.36f + 0.45f * surge)
            drawCircle(0f, source, radius, scene.line(scene.ink.faded(seen), 4.5f))
        }
    }

    private fun Canvas.runway() {
        val reach = scene.reach
        val outline = Path().apply { addRoundRect(-reach, -THICK / 2, reach, THICK / 2, THICK / 2, THICK / 2, Path.Direction.CW) }
        drawPath(outline, scene.solid(scene.track))
        withClip(outline) {
            val edge = if (isHard) -reach + 2 * reach * filled / FULL else edge
            if (edge > -reach) drawRoundRect(-reach - THICK, -THICK / 2, edge, THICK / 2, THICK / 2, THICK / 2, scene.solid(scene.fill))
            // Its middle line
            val dashes = (2 * reach / 44).toInt()
            val gap = 2 * reach / dashes
            for (dash in 0 until dashes) {
                val x = -reach + (dash + 0.5f) * gap
                drawLine(x - gap / 4, 0f, x + gap / 4, 0f, scene.line(scene.ground.faded(0.75f), 2.6f))
            }
        }
    }

    /** Its lamp blinks as long as the plane is not cleared. */
    private fun Canvas.tower() = withTranslation(-scene.reach * TOWER, -THICK / 2) {
        val wall = scene.shade(0.3f)
        val shaft = Path().apply {
            moveTo(-9f, 0f)
            lineTo(-6f, -58f)
            lineTo(6f, -58f)
            lineTo(9f, 0f)
            close()
        }
        val cabin = Path().apply {
            moveTo(-11f, -56f)
            lineTo(-18f, -76f)
            lineTo(18f, -76f)
            lineTo(11f, -56f)
            close()
        }
        listOf(shaft, cabin).forEach { drawPath(it, scene.line(scene.ground, 8f)) }
        drawPath(shaft, scene.solid(wall))
        drawPath(cabin, scene.solid(wall))
        drawPath(cabin, scene.line(wall, 3f))
        val glass = Path().apply {
            moveTo(-11f, -62f)
            lineTo(-14f, -72f)
            lineTo(14f, -72f)
            lineTo(11f, -62f)
            close()
        }
        drawPath(glass, scene.solid(scene.shade(0.08f)))
        drawLine(-15f, -80f, 15f, -80f, scene.line(wall, 4f))
        drawLine(0f, -80f, 0f, -92f, scene.line(wall, 3f))
        val isLit = hasChanged || scene.time % 1.6f < 0.8f
        drawCircle(0f, -95f, 4f, scene.solid(if (isLit) scene.fill else wall))
    }

    /** It hangs in the wind, against which planes take off, until one passes. */
    private fun Canvas.sock() = withTranslation(scene.reach * SOCK, -THICK / 2) {
        drawLine(0f, -2f, 0f, -52f, scene.line(scene.shade(0.3f), 4f))
        val droop = 0.42f - 0.42f * gust
        var x = 0f
        var y = -48f
        for (part in 0 until 4) {
            val lean = droop * (0.6f + part * 0.35f) + sin(scene.time * (2.4f + 16 * gust) - part * 0.9f) * (0.09f + 0.16f * gust)
            val (nextX, nextY) = x - 11 * cos(lean) to y + 11 * sin(lean)
            val wide = 7.5f - part
            val strip = Path().apply {
                moveTo(x - sin(lean) * wide, y - cos(lean) * wide)
                lineTo(nextX - sin(lean) * (wide - 1), nextY - cos(lean) * (wide - 1))
                lineTo(nextX + sin(lean) * (wide - 1), nextY + cos(lean) * (wide - 1))
                lineTo(x + sin(lean) * wide, y + cos(lean) * wide)
                close()
            }
            drawPath(strip, scene.solid(if (part % 2 == 0) scene.fill else scene.shade(0.3f)))
            x = nextX
            y = nextY
        }
    }

    /**
     * A point of the plane as it is seen, from the side and a little above: [ahead] of its middle, on its right [side],
     * and [up]. Its depth is how near it is.
     */
    private fun seen(ahead: Float, side: Float, up: Float): Triple<Float, Float, Float> {
        val across = side * cos(bank) - up * sin(bank)
        val high = side * sin(bank) + up * cos(bank)
        val along = ahead * cos(pitch) - high * sin(pitch)
        val over = ahead * sin(pitch) + high * cos(pitch)
        val near = along * sin(yaw) + across * cos(yaw)
        return Triple(along * cos(yaw) - across * sin(yaw), near * ABOVE - over, near)
    }

    /** Drawn from its shape, so that it can turn: what is farther first, each part cut out from the one behind. */
    private fun Canvas.plane() = withTranslation(place.x, place.y) {
        scale(size, size)
        if (gear > 0) wheels()
        val (near, far) = if (cos(yaw) >= 0) 1 to -1 else -1 to 1
        // Coming or going, its tail is hidden or not by its body
        val isComing = sin(yaw) > 0
        if (isComing) tail(far)
        wing(far)
        if (isComing) {
            tail(near)
            fin()
        }
        body()
        if (!isComing) {
            fin()
            tail(near)
            tail(far)
        }
        wing(near)
    }

    private fun Canvas.wheels() {
        for ((ahead, side) in listOf(25f to 0f, -7f to -8f, -7f to 8f)) {
            val (x, _, _) = seen(ahead, side, 0f)
            val (_, y, _) = seen(ahead, 0f, 4 - HIGH + (1 - gear) * 14)
            drawLine(x, y - 8, x, y, scene.line(scene.shade(0.5f), 3f))
            drawCircle(x, y, 4f, scene.solid(scene.shade(0.7f)))
        }
    }

    private fun Canvas.part(colour: Int, vararg points: Triple<Float, Float, Float>) {
        val path = Path().apply {
            points.forEachIndexed { index, (x, y) -> if (index == 0) moveTo(x, y) else lineTo(x, y) }
            close()
        }
        drawPath(path, scene.line(scene.ground, 8f))
        drawPath(path, scene.line(colour, 3f))
        drawPath(path, scene.solid(colour))
    }

    private fun Canvas.wing(side: Int) {
        val colour = scene.shade(if (side * cos(yaw) >= 0) 0.72f else 0.45f)
        // The engine hangs in front
        val from = seen(3f, side * 21f, -7f)
        val to = seen(13f, side * 21f, -7f)
        drawLine(from.first, from.second, to.first, to.second, scene.line(scene.ground, 13f))
        drawLine(from.first, from.second, to.first, to.second, scene.line(scene.shade(0.45f), 8f))
        part(colour, seen(13f, side * 7f, -4f), seen(-15f, side * 46f, 3f), seen(-24f, side * 46f, 3f), seen(-11f, side * 7f, -4f))
    }

    private fun Canvas.tail(side: Int) =
        part(scene.shade(if (side * cos(yaw) >= 0) 0.72f else 0.45f), seen(-37f, side * 3f, 5f), seen(-47f, side * 19f, 7f), seen(-53f, side * 19f, 7f), seen(-49f, side * 3f, 5f))

    private fun Canvas.fin() = part(scene.fill, seen(-32f, 0f, 9f), seen(-46f, 0f, 31f), seen(-54f, 0f, 31f), seen(-50f, 0f, 7f))

    private fun Canvas.body() {
        val slices = (0..SLICES).map { slice ->
            val ahead = -52f + 84f * slice / SLICES
            // Its back is thinner, and goes up
            val back = ((-8 - ahead) / 44).coerceIn(0f, 1f)
            seen(ahead, 0f, 6.5f * back * back) to 11.5f - 7.5f * back * back
        }
        slices.forEach { (at, wide) -> drawCircle(at.first, at.second, wide + 2.6f, scene.solid(scene.ground)) }
        slices.forEach { (at, wide) -> drawCircle(at.first, at.second, wide, scene.solid(scene.ink)) }
        for (side in listOf(-1, 1)) {
            // How much of that side can be seen
            val shown = side * cos(yaw)
            if (shown > 0.15f) {
                for (window in 0 until 5) {
                    val (x, y) = seen(-19f + window * 8.5f, side * 11f, 4f)
                    drawOval(x - 2 * shown, y - 2 - 3, x + 2 * shown, y + 2 - 3, scene.solid(scene.ground))
                }
            }
            if (shown > -0.2f || sin(yaw) > 0.3f) pane(side)
        }
    }

    /** Half of the windscreen. */
    private fun Canvas.pane(side: Int) {
        if (sin(yaw) < -0.3f) return
        val path = Path().apply {
            listOf(seen(31f, side * 9f, 7.5f), seen(38f, side * 5f, 7.5f), seen(41f, side * 5f, 2.5f), seen(31f, side * 10f, 2.5f)).forEachIndexed { index, (x, y) ->
                if (index == 0) moveTo(x, y - 2) else lineTo(x, y - 2)
            }
            close()
        }
        drawPath(path, scene.solid(scene.ground))
    }

    private companion object {
        const val STARTED_FLYING = "startedFlying"
        const val HAS_CHANGED = "hasChanged"

        const val THICK = 16f

        /** From the middle of the plane to its ends, and to the ground. */
        const val TAIL = 56f
        const val NOSE = 45f
        const val HIGH = 20f

        /** How far above it is seen from. */
        const val ABOVE = 0.27f
        const val SLICES = 34

        const val FARTHEST = 74f
        const val PULL = 270f
        const val CLIMB = 0.00085f

        /** Of half of the runway: where it lifts off, how far it goes round, and where the tower and the windsock are. */
        const val LIFT_OFF = 0.12f
        const val ACROSS = 0.68f
        const val TOWER = 0.5f
        const val SOCK = 0.62f
        const val DEEP = 27f

        const val ROUND_SECONDS = 6f
        const val ROCKING_SECONDS = 0.7f
        const val APPROACH = 95f
        const val LANDING_SPEED = 470f
        const val LAST_SPEED = 90f

        const val RINGS = 4
        const val PUFF_SECONDS = 0.6f
    }
}
