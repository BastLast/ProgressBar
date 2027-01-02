package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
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
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * The fire roars as long as a finger is down, and only then: the knob turns by itself now and then, and the fire with it,
 * for who would believe that there is nothing to do. Every grain in the pan can be counted, and so can those left to pop.
 * Let go once the last one has popped: neither before, nor long after, when all goes brown, smokes, and burns.
 *
 * HARDCORE: the fire is too strong for the pan. A dial tells how hot it is: under its mark nothing pops, over it all goes
 * brown at once, popped or not. The fire has to be fed by small touches, until the last grain. See PopcornHard.
 */
class Popcorn : Level() {
    /** A grain at the bottom of the pan, then a white one on the heap. */
    private class Grain(val x: Float, val y: Float, val lean: Float) {
        /** Seconds since it popped, less than 0 until it does. */
        var age = -1f
        val place = PointF(x, y)
        var rest = place
        val turn = Random.nextInt(360).toFloat()
        var speedX = 0f
        var speedY = 0f
        val isPopped get() = age >= 0
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene56, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var grains = pour()
    private var heap = pileUp()
    private var next = grains.random()
    private val popped get() = grains.count { it.isPopped }
    private var holding = false

    @VisibleForTesting
    internal var heat = 0f
        private set
    private val tooHot get() = hard(NEVER_TOO_HOT, TOO_HOT)
    private val margin get() = hard(MARGIN_SECONDS, 1.1f)
    override val fuse = 30
    private var nextPop = 0f

    /** How high the fire is, which answers the finger at once, and how far the knob is turned. */
    private var fire = PILOT
    private var knob = 0f

    /** How high the lid is over its place, and how fast it goes. */
    private var lid = 0f
    private var lidSpeed = 0f

    /** Seconds too long on the fire, then since it was served, and when it burnt. */
    private var scorched = 0f
    private var served = 0f
    private var burntAt = NEVER
    private var poured = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onPause() {
        super.onPause()
        holding = false
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> holding = burntAt == NEVER && served == 0f
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> holding = false
        }
    }

    private fun step(seconds: Float) {
        // It cools down fast: letting go too soon has to be seen
        heat = (heat + if (holding) seconds * 0.5f else -seconds * 1.4f).coerceIn(0f, HOTTEST)
        burn(seconds)
        poured += seconds
        grains.forEach { if (it.isPopped) fly(it, seconds) }
        moveLid(seconds)
        if (burntAt == NEVER && served == 0f) {
            val isBurning = holding && popped == GRAINS || heat > tooHot
            scorched = if (isBurning) scorched + seconds else max(0f, scorched - seconds / 2)
        }
        when {
            burntAt != NEVER -> if (scene.time - burntAt > BURNT_SECONDS) startAgain()
            served > 0 -> {
                served += seconds
                if (served > SERVED_SECONDS) filled = FULL
            }
            scorched > margin -> blacken()
            popped < GRAINS -> if (heat > POPPING) {
                nextPop -= seconds
                if (nextPop <= 0) pop()
            }
            !holding -> serve()
        }
    }

    /** The knob and the fire follow the finger; left alone, they give a start now and then, to be noticed. */
    private fun burn(seconds: Float) {
        val since = scene.time % CALL_SECONDS
        val call = if (since < CALL_LASTS && poured > 1 && burntAt == NEVER && served == 0f) sin(since / CALL_LASTS * PI.toFloat()) else 0f
        fire = fire.towards(if (holding) 1f else PILOT + call * 0.35f, 13f, seconds)
        risen += seconds * (0.55f + (scorched / margin).coerceIn(0f, 1f) * 0.3f)
        knob = knob.towards(if (holding) 1f else call * 0.3f, 16f, seconds)
    }

    private fun pop() {
        val done = popped.toFloat() / GRAINS
        // One, then all of them, then one
        nextPop = 0.42f - 0.36f * sin(PI.toFloat() * (done * 1.05f).coerceAtMost(1f))
        next.rest = heap[popped]
        next.age = 0f
        lidSpeed = -70f
        play(Sound.CLICK, 1.1f + 0.1f * (popped % 4), 0.5f)
        scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        filled = popped * (FULL - 1) / GRAINS
        grains.filter { !it.isPopped }.randomOrNull()?.let { next = it }
    }

    /** It leaps to its place on the heap; served, it leaps out of the pan. */
    private fun fly(grain: Grain, seconds: Float) = grain.run {
        age += seconds
        if (served > 0) {
            speedY += 900 * seconds
            place.offset(speedX * seconds, speedY * seconds)
            return
        }
        val way = min(1f, age / LEAP_SECONDS)
        place.set(x + (rest.x - x) * way, y + (rest.y - y) * way - 4 * 26 * way * (1 - way))
    }

    private fun moveLid(seconds: Float) {
        if (served > 0) return
        // The heap lifts it when it is high enough
        val rest = -LIFT * ((popped - 17) / 9f).coerceIn(0f, 1f)
        lidSpeed += 520 * seconds
        // Never as far as the bar
        lid = max(lid + lidSpeed * seconds, rest - 9)
        if (lid > rest && lidSpeed > 0) {
            lid = max(rest, lid - 90 * seconds)
            lidSpeed = 0f
        }
    }

    private fun serve() {
        served = 0.001f
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        for (grain in grains) {
            grain.speedX = grain.rest.x * 1.6f + Random.nextInt(-90, 90)
            grain.speedY = Random.nextInt(-560, -330).toFloat()
        }
    }

    private fun blacken() {
        burntAt = scene.time
        holding = false
        lidSpeed = -160f
        fail()
    }

    private fun startAgain() {
        grains = pour()
        heap = pileUp()
        next = grains.random()
        heat = 0f
        nextPop = 0f
        scorched = 0f
        burntAt = NEVER
        poured = 0f
    }

    /** Two rows of hard grains. */
    private fun pour() = List(GRAINS) {
        val row = if (it < BELOW) 0 else 1
        val place = if (row == 0) it - (BELOW - 1) / 2f else it - BELOW - (GRAINS - BELOW - 1) / 2f
        Grain(place * 19, FLOOR - 11 - row * 15, it * 47f % 50 - 25)
    }

    /** The places of the white ones, from the bottom. */
    private fun pileUp() = ROWS.flatMapIndexed { row, count ->
        List(count) { PointF((it - (count - 1) / 2f) * 37 + row % 2 * 8 - 4, FLOOR - 19 - row * 25 + Random.nextInt(-3, 4)) }.shuffled()
    }

    private fun Canvas.paint() {
        kitchen.draw(this, knob)
        if (isHard) dial(scene, heat / HOTTEST, POPPING / HOTTEST, TOO_HOT / HOTTEST)
        flames()
        pan()
        steam()
        if (burntAt != NEVER) cloud(scene.time - burntAt)
    }

    private fun Canvas.pan() {
        inside.lay(this)
        grains.forEach { if (it.isPopped && served == 0f) popped(it) }
        grains.forEachIndexed { index, grain -> if (!grain.isPopped) seed(index, grain) }
        wall.lay(this)
        lid()
        grains.forEach { if (it.isPopped && served > 0) popped(it) }
    }

    /** It trembles as it gets hot, the next one to pop more than the others. */
    private fun Canvas.seed(index: Int, grain: Grain) {
        val falling = (poured * 2.6f - index % BELOW * 0.07f - index / BELOW * 0.25f).coerceIn(0f, 1f)
        val isNext = grain === next && heat > POPPING
        val shiver = if (heat > 0.12f) sin(scene.time * 60 + index * 2) * min(1f, heat) * (if (isNext) 2.6f else 1.3f) else 0f
        withTranslation(grain.x + shiver, grain.y - if (burntAt == NEVER && scene.time > poured + 0.1f) (1 - falling * falling) * 70 else 0f) {
            val size = if (isNext) 1.22f else 1f
            withScale(size, size) {
                withRotation(grain.lean) { seed.lay(this) }
            }
        }
    }

    /** White lobes around the skin of the grain. Too long on the fire, they go brown from below, those of the bottom first. */
    private fun Canvas.popped(one: Grain) = withTranslation(one.place.x, one.place.y) {
        val isBurnt = burntAt != NEVER
        val size = (one.age * 7 + 0.35f).coerceAtMost(1f) * if (isBurnt) 0.84f else 1f
        val deep = ((one.rest.y - FLOOR + 110) / 90).coerceIn(0f, 1f)
        val brown = if (served > 0) 0f else (scorched / margin * 1.5f - 0.5f * (1 - deep)).coerceIn(0f, 1f)
        withScale(size, size) {
            // Said once for all its layers, hard-check: 420, 420, 420
            val turn = one.turn + if (one.age < LEAP_SECONDS || served > 0) one.age * 420 else LEAP_SECONDS * 420
            withRotation(turn) { (if (isBurnt) burnt else if (brown > 0) toasted else white).lay(this) }
            if (!isBurnt && brown > 0 && brown < 1) withTranslation(0f, -7 * brown) {
                withScale(1 - 0.35f * brown, 1 - 0.35f * brown) {
                    withRotation(turn) { white.lay(this) }
                }
            }
        }
    }

    private val kitchen by lazy { Kitchen(scene) }
    private val inside by lazy {
        Stamp(scene, { RectF(-154f, RIM - 20, 280f, FLOOR + 2) }) {
            drawPath(HANDLE, scene.line(scene.ground, 20f))
            drawPath(HANDLE, scene.line(scene.shade(0.5f), 12f))
            drawPath(PAN, scene.solid(scene.ground))
            drawPath(PAN, scene.solid(scene.shade(0.12f)))
        }
    }
    private val wall by lazy { Stamp(scene, { RectF(-155f, RIM - 5, 155f, FLOOR + 5) }) { drawPath(PAN, scene.line(scene.shade(0.5f), 6f)) } }
    private val glass by lazy {
        Stamp(scene, { RectF(-154f, RIM - LID_HIGH - 20, 154f, RIM) }) {
            drawPath(LID, scene.solid(scene.ink.faded(0.1f)))
            drawPath(LID, scene.line(scene.shade(0.62f), 5f))
            drawPath(SHINE, scene.line(scene.ink.faded(0.55f), 4f))
            drawLine(0f, RIM - LID_HIGH - 4, 0f, RIM - LID_HIGH - 7, scene.line(scene.shade(0.62f), 5f))
            drawLine(-9f, RIM - LID_HIGH - 11, 9f, RIM - LID_HIGH - 11, scene.line(scene.shade(0.62f), 9f))
        }
    }

    /** As large as the pan is high: each flame is one of these, pulled up and aside. */
    private val tongue by lazy {
        Stamp(scene, { RectF(-22f, -61f, 22f, 1f) }) {
            for ((size, colour) in listOf(1f to scene.fill, 0.45f to scene.ground.faded(0.55f))) {
                drawPath(from(0f, 0f) {
                    cubicTo(-18.2f * size, 0f, -14f * size, -30f * size, 0f, -60f * size)
                    cubicTo(14f * size, -30f * size, 18.2f * size, 0f, 0f, 0f)
                }, scene.solid(colour))
            }
        }
    }
    private val seed by lazy {
        Stamp(scene, 14f) {
            drawPath(SEED, scene.line(scene.ground, 4f))
            drawPath(SEED, scene.solid(scene.corn))
            drawPath(SEED_TIP, scene.solid(scene.ink))
        }
    }
    private val white by lazy { puff(scene.ink, scene.corn) }
    private val toasted by lazy { puff(scene.shade(0.45f), scene.corn) }
    private val burnt by lazy { puff(scene.shade(0.3f), scene.ground) }

    private fun puff(colour: Int, skin: Int) = Stamp(scene, 26f) {
        drawPath(PUFF, scene.line(scene.ground, 5f))
        drawPath(PUFF, scene.solid(colour))
        drawPath(FOLDS, scene.line(scene.ground.faded(0.75f), 2f))
        drawPath(SKIN, scene.line(skin, 3f))
    }

    /** Of glass, it is lifted by the heap, and rings at every pop. */
    private fun Canvas.lid() {
        val away = served * served * 900 + served * 420
        withTranslation(served * 420, lid - away) {
            withRotation(served * 330 + lid * sin(scene.time * 9) * 0.12f, 0f, RIM - 20) {
                glass.lay(this)
            }
        }
    }

    private fun Canvas.flames() {
        val high = fire.coerceIn(0f, 1.1f)
        for (index in 0 until FLAMES) {
            val place = index - (FLAMES - 1) / 2f
            val outer = abs(place) / ((FLAMES - 1) / 2f)
            val dance = sin(scene.time * 13 + index * 1.7f) * 0.13f + sin(scene.time * 21 + index * 2.9f) * 0.08f
            // Those of the sides go round the pan when it roars
            val tall = (9 + 30 * high + 26 * outer * outer * high * high) * (1 + dance)
            withTranslation(place * 27, FIRE) {
                skew(-place * outer * 7 * high / tall, 0f)
                scale((6 + 8 * high) / 14, tall / 60)
                tongue.lay(this)
            }
        }
    }

    /** How far the steam has risen: it goes faster as it thickens, and never jumps. */
    private var risen = 0f

    /** White steam while it pops; then smoke, darker and thicker, well before it burns. */
    private fun Canvas.steam() {
        val smoke = (scorched / margin).coerceIn(0f, 1f)
        val steam = ((heat - 0.45f) * 3).coerceIn(0f, 1f) * (1 - smoke)
        if (burntAt != NEVER || served > 0 || max(steam, smoke) < 0.02f) return
        for (puff in 0 until 8) {
            val way = (risen + puff * 0.381f) % 1
            val side = if (puff % 2 == 0) -1 else 1
            val x = side * (138 + way * 16 + sin(way * 7 + puff) * 7)
            val seen = min(1f, way * 5) * (1 - way)
            val y = RIM - 6 - way * 74
            if (smoke > 0) drawCircle(x, y, (7 + way * 15) * (0.5f + smoke * 0.7f), scene.solid(scene.shade(0.48f).faded(seen * min(1f, smoke * 6))))
            if (steam > 0) drawCircle(x, y, 4 + way * 8, scene.solid(scene.ink.faded(seen * steam * 0.3f)))
        }
    }

    /** All that is left of it: a black cloud, and a grain that is sorry. */
    private fun Canvas.cloud(age: Float) {
        val grown = min(1f, age * 5)
        val seen = ((BURNT_SECONDS - age) * 4).coerceIn(0f, 1f)
        for ((index, blob) in CLOUD.withIndex()) {
            val (x, y, size) = blob
            drawCircle(x * (0.5f + grown * 0.5f), y - age * 16 + sin(age * 5 + index) * 3, size * grown, scene.solid(scene.shade(0.24f).faded(seen)))
        }
        withTranslation(0f, RIM - 34 - age * 16 - 20 * sin(grown * PI.toFloat())) {
            withScale(grown * 1.5f, grown * 1.5f) {
                drawPath(PUFF, scene.line(scene.ground.faded(seen), 5f))
                drawPath(PUFF, scene.solid(scene.shade(0.6f).faded(seen)))
                val face = scene.line(scene.ground.faded(seen), 2.2f)
                for (side in -1..1 step 2) {
                    drawLine(side * 5f - 2, -5f, side * 5f + 2, -1f, face)
                    drawLine(side * 5f - 2, -1f, side * 5f + 2, -5f, face)
                }
                drawArc(-4f, 4f, 4f, 11f, 200f, 140f, false, face)
            }
        }
    }

    private companion object {
        const val GRAINS = 26

        /** Those of them that touch the bottom, and how many white ones in each row of the heap. */
        const val BELOW = 14
        val ROWS = listOf(7, 7, 7, 5)
        const val POPPING = 0.55f
        const val HOTTEST = 1.4f

        /** In the HARDCORE mode, how hot all starts to go brown. */
        const val TOO_HOT = 1f
        const val NEVER_TOO_HOT = 9f
        const val MARGIN_SECONDS = 1.7f
        const val BURNT_SECONDS = 1.2f
        const val SERVED_SECONDS = 0.5f
        const val LEAP_SECONDS = 0.34f
        const val NEVER = -1f

        /** The fire nobody asked for, and how often it gives a start, to be noticed. */
        const val PILOT = 0.05f
        const val CALL_SECONDS = 2.2f
        const val CALL_LASTS = 0.5f
        const val FLAMES = 9

        const val RIM = 92f
        const val FLOOR = 154f
        const val FIRE = 188f
        const val LID_HIGH = 44f
        const val LIFT = 14f

        val PAN = from(-150f, RIM) {
            lineTo(-141f, FLOOR - 16)
            quadTo(-138f, FLOOR, -122f, FLOOR)
            lineTo(122f, FLOOR)
            quadTo(138f, FLOOR, 141f, FLOOR - 16)
            lineTo(150f, RIM)
        }
        val HANDLE = from(154f, RIM + 12) { cubicTo(190f, RIM + 12, 210f, RIM - 2, 268f, RIM - 4) }
        val LID = from(-148f, RIM - 5) {
            cubicTo(-132f, RIM - LID_HIGH - 12, 132f, RIM - LID_HIGH - 12, 148f, RIM - 5)
            close()
        }
        val SHINE = from(-112f, RIM - 24) { quadTo(-92f, RIM - 35, -66f, RIM - 39) }
        val SEED = from(0f, -10f) {
            cubicTo(5f, -7f, 9f, 0f, 7f, 5f)
            quadTo(0f, 10f, -7f, 5f)
            cubicTo(-9f, 0f, -5f, -7f, 0f, -10f)
            close()
        }
        val SEED_TIP = from(0f, -10f) {
            quadTo(3f, -8f, 4.6f, -4.5f)
            quadTo(0f, -6.5f, -4.6f, -4.5f)
            quadTo(-3f, -8f, 0f, -10f)
            close()
        }
        val PUFF = Path().apply {
            for ((x, y, radius) in listOf(Triple(-7f, -5f, 11.5f), Triple(8f, -7f, 8.5f), Triple(9f, 5f, 10f), Triple(-3f, 9f, 8.5f), Triple(-13f, 5f, 6.5f))) {
                addCircle(x, y, radius, Path.Direction.CW)
            }
        }
        val FOLDS = Path().apply {
            addArc(-9f, -13f, 9f, 5f, 310f, 95f)
            addArc(-1f, 0f, 13f, 14f, 150f, 110f)
            addArc(-14f, -4f, -2f, 8f, 60f, 100f)
        }
        val SKIN = Path().apply { addArc(-5f, -3f, 5f, 7f, 30f, 90f) }
        val CLOUD = listOf(
            Triple(-96f, 62f, 32f), Triple(-52f, 44f, 42f), Triple(0f, 36f, 50f), Triple(54f, 46f, 42f), Triple(98f, 64f, 32f), Triple(-26f, 70f, 38f), Triple(30f, 72f, 38f)
        )
    }
}
