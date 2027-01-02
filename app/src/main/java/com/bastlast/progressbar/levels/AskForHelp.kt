package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.provider.Settings
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * A castaway too proud to ask for help: the "?" of the game, there from the start, does it for them. Each of its five
 * presses fires a flare, which bursts into a "?", and brings a ship closer: the bar is the horizon it comes along, and
 * its way is the bar. Everything else can be touched for a joke, and for nothing.
 */
class AskForHelp : Level() {
    private class Flare(val x: Float, val y: Float, var age: Float = 0f)
    private class Puff(val x: Float, val y: Float, val size: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene84, step = ::step, draw = { paint() }, touch = ::touch) }
    private val help: View by lazy { findViewById(R.id.help) }

    /** How many times help was asked for, and how many of its flares have burst. */
    private var presses = 0
    private var seen = 0
    private var quiet = 0f

    /** From 0, far away, to 1, along the island; the side its bow looks at; how far it has gone once the level is won. */
    @VisibleForTesting
    internal var near = 0f
        private set
    private var bow = -1f
    private var gone = 0f

    /** From 0 to 1, the leap aboard. */
    private var leap = 0f

    /** Seconds since each thing happened, a long time ago at first. */
    private var fired = LONG_AGO
    private var refused = LONG_AGO
    private var fallen = LONG_AGO
    private var swum = LONG_AGO
    private var shrugged = LONG_AGO
    private val fin = PointF()
    private val flares = mutableListOf<Flare>()
    private val puffs = mutableListOf<Puff>()
    private var nextPuff = 0f
    private val path = Path()

    /** Who asked the phone for fewer animations has still water, and flares that burst at once. */
    private val isCalm by lazy { Settings.Global.getFloat(contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f }

    private val island get() = scene.reach - 84
    private val dock get() = island - 148

    /** In the HARDCORE mode, whether the ship looks this way, its lamp lit: a flare that it cannot see is a fall. */
    @VisibleForTesting
    internal val isLooking get() = !isHard || scene.time % ROUND_SECONDS > ROUND_SECONDS - LOOKING_SECONDS

    /** It still sees, for an instant, what was fired as its lamp went out. */
    private val canSee get() = isLooking || scene.time % ROUND_SECONDS < FORGIVEN_SECONDS
    override val fuse = 30
    private val size get() = 0.4f + 0.6f * near
    private val shipX get() = -scene.reach + 44 + near * (dock + scene.reach - 44) - gone
    private val shipY get() = -7 + near * 62 + if (isCalm) 0f else sin(scene.time * 1.9f) * 2 * size

    /** Asking is the way of this level: the clue that comes with it is not one more. */
    override val freeClues = 1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        help.isVisible = true
        scene.isVisible = true
        // The clues come beside the "?", which stays in its corner to be pressed again
        findViewById<View>(R.id.hints).updateLayoutParams<ViewGroup.MarginLayoutParams> { marginEnd = (74 * resources.displayMetrics.density).toInt() }
    }

    /** Pressing the "?" is the gesture of the level; the link to the plainer clue asks for help as anywhere else. */
    override fun help(view: View) {
        if (view !== help) {
            super.help(view)
            return
        }
        if (presses == PRESSES) return
        if (!canSee) {
            fall()
            return
        }
        if (presses == 0 && !isHard) showHint()
        presses++
        quiet = 0f
        fired = 0f
        flares += Flare(BURSTS[presses - 1].first * scene.reach, BURSTS[presses - 1].second, if (isCalm) FLIGHT_SECONDS - 0.01f else 0f)
        // The last fifth comes with the ship
        filled = min(presses * FULL / PRESSES, FULL - 1)
    }

    /** The "?" stays, whatever is read. */
    override fun showHint() {
        super.showHint()
        help.isVisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN || leap > 0) return
        val (x, y) = finger.x to finger.y
        when {
            abs(x - island) < 32 && y in -40f..52f -> refused = 0f
            x > island + 20 && y in -100f..52f -> if (fallen > COCONUT_SECONDS) fallen = 0f
            // Too far to see anything
            abs(x - shipX) < 50 + 40 * size && abs(y - shipY + 24 * size) < 40 + 24 * size -> puff(big = true)
            // It was the button of another level: not this time
            abs(x - scene.numberX) < 80 && y < -24 -> shrugged = 0f
            y > 8 && swum > FIN_SECONDS -> {
                swum = 0f
                fin.set(x.coerceIn(-scene.reach + 120, scene.reach - 120), y.coerceIn(76f, scene.edges.bottom - 12))
            }
        }
    }

    private fun puff(big: Boolean) {
        for (ring in 0 until if (big) 3 else 1) puffs += Puff(shipX - bow * 8 * size - ring * 7 * size, shipY - 66 * size - ring * 6 * size, (if (big) 9 else 4) * size)
    }

    /** The last phrase the castaway whistled. */
    private var phrase = 0

    private fun step(seconds: Float) {
        quiet += seconds
        fired += seconds
        refused += seconds
        fallen += seconds
        swum += seconds
        shrugged += seconds
        flares.forEach {
            val before = it.age
            it.age += seconds
            if (before < FLIGHT_SECONDS && it.age >= FLIGHT_SECONDS) seen++
        }
        flares.removeAll { it.age > FLIGHT_SECONDS + BURST_SECONDS }
        near = near.towards(seen.toFloat() / PRESSES, 4.5f, seconds)
        bow = bow.towards(if (if (isHard) isLooking || filled == FULL else seen > 0 && filled < FULL) 1f else -1f, 9f, seconds)
        if (seen == PRESSES && near > 0.985f) {
            leap = min(1f, leap + seconds / LEAP_SECONDS)
            // Said again until it is heard: the bar holds its breath while the player is being asked something
            if (leap == 1f && filled < FULL) filled = FULL
        }
        if (filled == FULL) gone += seconds * 260
        nextPuff -= seconds
        if (nextPuff < 0) {
            nextPuff = 0.7f
            puff(big = false)
        }
        puffs.forEach { it.age += seconds }
        puffs.removeAll { it.age > PUFF_SECONDS }
        number.translationX = if (shrugged < SHRUG_SECONDS) sin(shrugged * 30) * 9 * scene.unit * (1 - shrugged / SHRUG_SECONDS) else 0f
        insist()
    }

    /** Nobody wants to touch it: it only insists after a while, sooner once it was pressed. */
    private fun insist() {
        val since = quiet - if (presses == 0) QUIET_SECONDS else QUIET_SECONDS / 3
        help.alpha = if (since > 0 && presses < PRESSES) 0.72f + 0.28f * cos(since * 4) else 1f
        val jump = if (fired < 0.3f) sin(fired / 0.3f * PI.toFloat()) * 0.25f else 0f
        help.scaleX = 1 + jump
        help.scaleY = 1 + jump
    }

    private fun Canvas.paint() {
        sea()
        // Behind the island as long as it is far
        puffs.forEach {
            val old = it.age / PUFF_SECONDS
            drawCircle(it.x - bow * old * 16, it.y - old * 16, it.size * (1 + old), scene.solid(scene.ink.faded(0.45f * (1 - old))))
        }
        withTranslation(shipX, shipY) {
            scale(size * bow.let { if (abs(it) < 0.12f) 0.12f else it }, size)
            ship()
        }
        fin()
        palm()
        coconut()
        val deckX = shipX - 12 * bow
        val deckY = shipY - 25
        withTranslation(island + (deckX - island) * leap, ISLAND_Y + (deckY - ISLAND_Y) * leap - sin(leap * PI.toFloat()) * 44) { castaway() }
        flares.forEach { flare(it) }
    }

    private fun Canvas.sea() {
        val edges = scene.edges
        drawRect(edges.left, 8f, edges.right, edges.bottom, scene.solid(scene.shade(0.1f)))
        val time = if (isCalm) 0f else scene.time
        var row = 0
        while (34f + row * 36 < edges.bottom + 10) {
            val y = 34f + row * 36
            val shift = sin(time * 0.8f + row * 1.7f) * 14 + row % 2 * 70
            var x = edges.left - 60 + shift
            while (x < edges.right) {
                drawArc(x, y - 7, x + 26, y + 5, 20f, 140f, false, scene.line(scene.shade(0.24f), 3f))
                x += 140
            }
            row++
        }
    }

    /** It looks to the right, and its keel is at 0. */
    private fun Canvas.ship() {
        // Cut out from the bar, which has the same colours
        drawRoundRect(-17f, -67f, 5f, -40f, 6f, 6f, scene.solid(scene.ground))
        drawRoundRect(-41f, -45f, 29f, -20f, 8f, 8f, scene.solid(scene.ground))
        drawRoundRect(-14f, -64f, 2f, -40f, 3f, 3f, scene.solid(scene.fill))
        drawRect(-14f, -58f, 2f, -52f, scene.solid(scene.ground))
        drawRoundRect(-38f, -42f, 26f, -20f, 5f, 5f, scene.solid(scene.shade(0.7f)))
        for (window in 0 until 4) drawCircle(-28f + window * 15, -31f, 4f, scene.solid(scene.ground))
        path.rewind()
        path.moveTo(-60f, -25f)
        path.lineTo(70f, -25f)
        path.quadTo(62f, -6f, 48f, 4f)
        path.lineTo(-50f, 4f)
        path.close()
        drawPath(path, scene.line(scene.ground, 6f))
        drawPath(path, scene.solid(scene.ink))
        drawLine(-55f, -13f, 58f, -13f, scene.line(scene.fill, 5f))
        if (isHard) {
            // What it looks with
            drawLine(40f, -25f, 40f, -50f, scene.line(scene.shade(0.7f), 5f))
            if (isLooking) drawPath(through(44f, -56f, 190f, -96f, 190f, -8f), scene.solid(scene.fill.faded(0.35f)))
            drawCircle(42f, -56f, if (isLooking) 11f else 8f, scene.solid(scene.ground))
            drawCircle(42f, -56f, if (isLooking) 9f else 6f, scene.solid(if (isLooking) scene.fill else scene.shade(0.7f)))
        }
        for (wave in -1..1) drawArc(wave * 40f - 16, -4f, wave * 40f + 16, 12f, 200f, 140f, false, scene.line(scene.shade(0.3f), 4f))
    }

    private fun Canvas.fin() {
        if (swum > FIN_SECONDS) return
        val way = swum / FIN_SECONDS
        val high = 34 * sin(way * PI.toFloat())
        withTranslation(fin.x - 110 + 220 * way, fin.y) {
            path.rewind()
            path.moveTo(-20f, 0f)
            path.quadTo(-4f, -high * 0.5f, 12f, -high)
            path.quadTo(8f, -high * 0.3f, 18f, 0f)
            path.close()
            drawPath(path, scene.solid(scene.shade(0.62f)))
            for (side in listOf(-34f, 28f)) drawLine(side - 8, 2f, side + 8, 2f, scene.line(scene.shade(0.4f), 3f))
        }
    }

    /** With its island under it. */
    private fun Canvas.palm() = withTranslation(island, ISLAND_Y) {
        for ((wide, colour) in listOf(8f to 0.24f, 0f to 0.66f)) {
            path.rewind()
            path.moveTo(-92f - wide, 22 + wide * 0.6f)
            path.cubicTo(-50f, -8f - wide, -10f, -6f - wide, 30f, -6f - wide)
            path.cubicTo(70f, -6f - wide, 96f, 4f, 128f + wide, 22 + wide * 0.6f)
            path.close()
            drawPath(path, scene.solid(scene.shade(colour)))
        }
        path.rewind()
        path.moveTo(64f, 2f)
        path.quadTo(54f, -50f, TOP_X, TOP_Y)
        drawPath(path, scene.line(scene.shade(0.42f), 12f))
        for (ring in 1..4) drawLine(56f, -ring * 17f, 65f, -ring * 17f - 2, scene.line(scene.ground.faded(0.5f), 2f))
        val rustle = if (fallen < 0.4f) sin(fallen * 40) * 5 else 0f
        val wind = if (isCalm) 0f else sin(scene.time * 1.4f) * 2
        for ((index, turn) in LEAVES.withIndex()) withTranslation(TOP_X, TOP_Y) {
            withRotation(turn + wind + rustle) {
                path.rewind()
                path.moveTo(0f, 0f)
                path.quadTo(26f, -17f, 50f, 9f)
                path.quadTo(24f, -2f, 0f, 0f)
                path.close()
                drawPath(path, scene.solid(scene.shade(if (index % 2 == 0) 0.5f else 0.36f)))
                drawPath(path, scene.line(scene.shade(if (index % 2 == 0) 0.5f else 0.36f), 4f))
            }
        }
        drawCircle(TOP_X + 9, TOP_Y + 8, 7f, scene.solid(scene.shade(0.75f)))
        if (fallen > COCONUT_SECONDS) drawCircle(TOP_X - 7, TOP_Y + 8, 7f, scene.solid(scene.shade(0.75f)))
    }

    /** On the head of who is under it, then into the water. */
    private fun Canvas.coconut() {
        if (fallen >= COCONUT_SECONDS) return
        val down = fallen / BONK_SECONDS
        val (x, y) = if (down < 1) {
            TOP_X - 7 + (4 - TOP_X + 7) * down to TOP_Y + 8 + (HEAD - 20 - TOP_Y - 8) * down * down - sin(down * PI.toFloat()) * 12
        } else {
            val off = (fallen - BONK_SECONDS) / (COCONUT_SECONDS - BONK_SECONDS)
            4 - off * 112 to HEAD - 20 + off * off * 104 - sin(off * PI.toFloat()) * 22
        }
        val sunk = ((fallen - COCONUT_SECONDS + 0.12f) / 0.12f).coerceIn(0f, 1f)
        drawCircle(island + x, ISLAND_Y + y, 7f * (1 - sunk), scene.solid(scene.shade(0.75f)))
    }

    /** From their feet: what they do with their arms tells how proud they are. */
    private fun Canvas.castaway() {
        val skin = scene.ink
        val hair = scene.shade(0.45f)
        val isBonked = fallen in BONK_SECONDS..BONK_SECONDS + 1.1f
        val isRefusing = refused < REFUSAL_SECONDS
        val isFiring = fired < 0.45f
        val act = (scene.time - 0.6f) % ACTS_SECONDS
        val isFishing = !isBonked && !isRefusing && !isFiring && presses == 0 && act > ACTS_SECONDS / 2
        val squash = if (isBonked) 5 * (1 - (fallen - BONK_SECONDS) / 1.1f) else 0f
        for (side in listOf(-6f, 6f)) {
            drawLine(side, -22f, side, -8f, scene.line(scene.shade(0.55f), 10f))
            drawLine(side, -8f, side - 3, 0f, scene.line(skin, 5f))
        }
        fun arm(x: Float, elbowX: Float, elbowY: Float, handX: Float, handY: Float) {
            path.rewind()
            path.moveTo(x, -40 + squash)
            path.lineTo(elbowX, elbowY)
            path.lineTo(handX, handY)
            drawPath(path, scene.line(scene.ground, 9f))
            drawPath(path, scene.line(skin, 5.5f))
        }
        // Behind their back, as if nothing had happened
        val isIdle = !isBonked && !isRefusing && !isFiring && !isFishing && leap == 0f
        if (isIdle) for (side in listOf(-1, 1)) arm(side * 11f, side * 19f, -31f, side * 8f, -24f)
        drawRoundRect(-16f, -51 + squash, 16f, -16f, 10f, 10f, scene.solid(scene.ground))
        drawRoundRect(-13f, -48 + squash, 13f, -19f, 7f, 7f, scene.solid(scene.fill))
        val turned = if (isRefusing) sin(refused * 17) * 5 else 0f
        withTranslation(turned * 0.5f, HEAD + squash) { head(turned, isRefusing, isBonked, hair) }
        when {
            leap > 0 -> for (side in listOf(-1, 1)) arm(side * 11f, side * 18f, -52f, side * (16f + sin(scene.time * 20) * 4), -70f)
            isBonked -> for (side in listOf(-1, 1)) arm(side * 11f, side * 21f, -50f, side * 11f, HEAD - 12)
            isRefusing -> for (side in listOf(-1, 1)) arm(side * 11f, side * 15f, -28f, -side * 9f, -33f)
            isFiring -> {
                arm(-11f, -18f, -31f, -12f, -24f)
                arm(11f, 18f, -50f, 20f, -66f)
                drawLine(20f, -66f, 17f, -76f, scene.line(scene.fill, 6f))
            }
            isFishing -> fishing(act - ACTS_SECONDS / 2, ::arm)
            else -> whistle()
        }
        if (isBonked) for (star in 0..2) {
            val turn = scene.time * 6 + star * 2.1f
            drawCircle(cos(turn) * 19, HEAD - 17 + sin(turn) * 4, 2.6f, scene.solid(scene.fill))
        }
    }

    private fun Canvas.head(turned: Float, isRefusing: Boolean, isBonked: Boolean, hair: Int) {
        drawCircle(0f, 0f, 16f, scene.solid(scene.ground))
        drawCircle(0f, 0f, 14f, scene.solid(scene.ink))
        drawArc(-14f, -14f, 14f, 14f, 24f, 132f, false, scene.solid(hair))
        for (lock in -2..2) drawLine(lock * 4.6f, -13f + abs(lock) * 2, lock * 6.4f, -18f + abs(lock) * 3, scene.line(hair, 4.6f))
        val look = if (presses > 0 && !isRefusing) 2.5f else -2f
        for (side in listOf(-5f, 5f)) {
            val x = side + turned + look
            if (isRefusing || isBonked) drawLine(x - 2.5f, -2f, x + 2.5f, -2f, scene.line(scene.ground, 2.4f)) else drawCircle(x, -2f, 2.1f, scene.solid(scene.ground))
        }
        drawCircle(turned + look, 7.5f, if (isRefusing) 1.6f else 2.8f, scene.solid(scene.ground))
    }

    private fun Canvas.whistle() {
        val whistled = (scene.time / 1.6f).toInt()
        if (whistled != phrase) play(Sound.TUNE, Scale.higher(listOf(0, 4, 2, 0)[whistled % 4]))
        phrase = whistled
        for (note in 0..1) {
            val way = (scene.time / 1.6f + note * 0.5f) % 1
            val colour = scene.fill.faded(1.5f * (1 - way))
            withTranslation(-22 - way * 26, HEAD + 6 - way * 8 + sin(way * 9) * 3) {
                drawOval(-4f, -3f, 4f, 3f, scene.solid(colour))
                drawLine(3f, -1f, 3f, -13f, scene.line(colour, 2f))
                drawLine(3f, -13f, 8f, -9f, scene.line(colour, 2.5f))
            }
        }
    }

    /** A bite, at last: a boot. */
    private fun Canvas.fishing(since: Float, arm: (Float, Float, Float, Float, Float) -> Unit) {
        val pulled = ((since - ACTS_SECONDS / 2 + 1.8f) / 0.5f).coerceIn(0f, 1f)
        val tipX = -98f
        val tipY = -52 - pulled * 8
        drawLine(-20f, -28f, tipX, tipY, scene.line(scene.shade(0.55f), 3f))
        val bob = if (isCalm) 0f else sin(scene.time * 3) * 2
        val low = 30 + bob - pulled * 46
        drawLine(tipX, tipY, tipX, low, scene.line(scene.shade(0.55f), 1.6f))
        if (pulled > 0) {
            path.rewind()
            path.moveTo(tipX - 3, low)
            path.lineTo(tipX - 3, low + 14)
            path.lineTo(tipX - 13, low + 16)
            drawPath(path, scene.line(scene.shade(0.8f), 9f))
        } else {
            drawCircle(tipX, low, 4.5f, scene.solid(scene.fill))
        }
        arm(-11f, -16f, -29f, -28f, -30f)
        arm(11f, 2f, -27f, -19f, -28f)
    }

    /** It goes up to where the ship can see it, then bursts into the sign that was pressed. */
    private fun Canvas.flare(flare: Flare) {
        val fromX = island + 17
        val fromY = ISLAND_Y - 78
        if (flare.age < FLIGHT_SECONDS) {
            for (tail in 5 downTo 0) {
                val way = (flare.age / FLIGHT_SECONDS - tail * 0.035f).coerceAtLeast(0f)
                val (x, y) = fromX + (flare.x - fromX) * way to fromY + (flare.y - fromY) * way - sin(way * PI.toFloat()) * 26
                drawCircle(x, y, 5.5f - tail * 0.7f, scene.solid(scene.fill.faded(1 - tail * 0.16f)))
            }
            return
        }
        val since = (flare.age - FLIGHT_SECONDS) / BURST_SECONDS
        val open = 1 - (1 - min(1f, since * 5)).let { it * it * it }
        val seenStill = ((1 - since) * 2.2f).coerceIn(0f, 1f)
        for ((index, spark) in SPARKS.withIndex()) {
            val twinkle = 0.8f + 0.2f * sin(scene.time * 16 + index * 2)
            drawCircle(flare.x + spark.first * open * 1.5f, flare.y + spark.second * open * 1.5f + since * since * 14, 3.9f * twinkle, scene.solid(scene.fill.faded(seenStill)))
        }
    }

    private companion object {
        const val PRESSES = 5
        const val LONG_AGO = 99f
        const val QUIET_SECONDS = 12f

        /** Where their feet are, the top of the palm tree and their head, from there. */
        const val ISLAND_Y = 46f
        const val TOP_X = 66f
        const val TOP_Y = -102f
        const val HEAD = -61f
        val LEAVES = listOf(-158f, -196f, -120f, 16f, -24f, -62f)

        const val FLIGHT_SECONDS = 0.5f

        /** In the HARDCORE mode: how long the ship takes to look around, and for how long it looks this way. */
        const val ROUND_SECONDS = 3.2f
        const val LOOKING_SECONDS = 1.6f
        const val FORGIVEN_SECONDS = 0.25f
        const val BURST_SECONDS = 1.9f
        const val LEAP_SECONDS = 0.4f
        const val REFUSAL_SECONDS = 1.3f
        const val BONK_SECONDS = 0.4f
        const val COCONUT_SECONDS = 1f
        const val FIN_SECONDS = 2.4f
        const val SHRUG_SECONDS = 0.45f
        const val PUFF_SECONDS = 1.1f

        /** Whistling, then fishing. */
        const val ACTS_SECONDS = 12f

        /** Where each flare bursts, left of the number: across in half bars, then up. */
        val BURSTS = listOf(-0.62f to -96f, -0.4f to -112f, -0.78f to -104f, -0.3f to -90f, -0.58f to -116f)

        /** A "?", in sparks. */
        val SPARKS = (0..8).map { spark -> (190 + spark * 30) * PI.toFloat() / 180 }.map { cos(it) * 11 to -9 + sin(it) * 11 } + listOf(0f to 5f, 0f to 11f, 0f to 21f)
    }
}
