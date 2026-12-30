package com.bastlast.progressbar

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import androidx.core.content.edit
import androidx.core.view.children
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.BehindTheWall
import com.bastlast.progressbar.levels.GlowInTheDark
import com.bastlast.progressbar.levels.GrandFinale
import com.bastlast.progressbar.levels.GrandFinale.Move
import com.bastlast.progressbar.levels.GreasyPattern
import com.bastlast.progressbar.levels.NinetyNine
import com.bastlast.progressbar.levels.SafeCracking
import com.bastlast.progressbar.levels.SafeLock
import com.bastlast.progressbar.levels.Scene
import kotlin.math.PI
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Plays the levels born from 89 to 100 with real touches, and checks that the likely mistake does not win. Places
 * are given from the middle of the bar, in the units of the drawings. scripts/play-sensors-f.sh plays 89 with the sensors.
 */
@RunWith(AndroidJUnit4::class)
class LevelsFTest : Player() {
    @Before fun forgetNinetyNine() = context.getSharedPreferences("level99", Context.MODE_PRIVATE).edit(commit = true) { clear() }

    /** The bar moves in some levels: its first place is that of the layout. */
    private fun Activity.on(x: Float, y: Float): Pair<Float, Float> {
        val bar = findViewById<View>(R.id.bar)
        val (middleX, middleY) = at(R.id.bar)
        return middleX - onScreen { bar.translationX } + x * unit to middleY - onScreen { bar.translationY } + y * unit
    }

    private val Activity.unit get() = findViewById<View>(R.id.level).let { min(it.width / 840f, it.height / 400f) }

    /** Waits for the drawing to have lived so long: on a busy machine it lives more slowly than the clock. */
    private fun Activity.live(milliseconds: Long) {
        val screen = findViewById<ViewGroup>(R.id.level)
        val scene = onScreen { screen.children.filterIsInstance<Scene>().first() }
        val end = onScreen { scene.time } + milliseconds / 1_000f
        val limit = SystemClock.uptimeMillis() + 30_000
        while (onScreen { scene.time } < end && !isDestroyed && SystemClock.uptimeMillis() < limit) rest(10)
    }

    private fun start(birth: Int) = open(birth).also { it.live(300) }

    /** Won in the time of the drawing, however slow. */
    private fun win(birth: Int, moves: Activity.() -> Unit) {
        start(birth).run {
            moves()
            if (!hasWon(birth)) live(1_500)
        }
        assertWon(birth)
    }

    /** Without waiting for the screen to be still, as [tap] does: these levels never are. */
    private fun press(place: Pair<Float, Float>, heldFor: Long = 0) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        rest(heldFor)
        send(MotionEvent.ACTION_UP, down, place)
        rest(80)
    }

    private fun Activity.drag(vararg places: Pair<Float, Float>, steps: Int = 12) {
        val points = places.map { on(it.first, it.second) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, points.first())
        points.zipWithNext { from, to ->
            for (step in 1..steps) {
                send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / steps to from.second + (to.second - from.second) * step / steps)
                rest(10)
            }
        }
        rest(80)
        send(MotionEvent.ACTION_UP, down, points.last())
        rest(80)
    }

    private fun mistake(birth: Int, highest: Int = 0, moves: Activity.() -> Unit) = start(birth).run {
        moves()
        live(300)
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(birth))
        assertFalse(isFinishing)
    }

    /**
     * A hand that knows nothing: it turns from side to side, trembling, stops where it feels the notch, and comes back
     * more slowly when it went past it. [turn] turns the phone, and tells how many bolts are drawn and whether it is on
     * a notch.
     */
    private fun crack(speed: Float, trembling: Float, start: Float, seconds: Int, random: Random, turn: (angle: Float) -> Pair<Int, Boolean>): Boolean {
        var x = start
        var way = 1
        var pace = speed
        var bolts = 0
        var stopped = 0f
        repeat(seconds * 60) { frame ->
            val time = frame / 60f
            val (drawn, isOn) = turn(x + (sin(time * 38) * 0.4f + sin(time * 4) * 0.6f) * trembling + random.nextFloat() * 0.6f - 0.3f)
            if (drawn == 3) return true
            if (drawn > bolts) {
                bolts = drawn
                pace = speed
                way = -way
            }
            if (isOn) {
                stopped = 0.35f
            } else if (stopped > 0) {
                stopped -= 1 / 60f
                if (stopped <= 0) {
                    way = -way
                    pace = maxOf(4f, pace * 0.6f)
                }
            } else {
                x += way * pace / 60
                if ((x - start) * way > 24) way = -way
            }
        }
        return false
    }

    /** By the clock of the lock alone: many hands in an instant. */
    @Test fun safeCracking_anyHand() {
        for ((speed, trembling, start) in listOf(Triple(8f, 0f, 0f), Triple(20f, 1f, 0f), Triple(60f, 1f, 0f), Triple(20f, 2.5f, 0f), Triple(20f, 1f, 90f), Triple(20f, 1f, -180f))) {
            for (seed in 1..40) {
                val lock = SafeLock(Random(seed))
                val isOpen = crack(speed, trembling, start, 90, Random(seed)) {
                    lock.turn(it, 1 / 60f)
                    lock.drawn to lock.isOn
                }
                assertTrue("$speed degrees a second, trembling $trembling, from $start, seed $seed", isOpen)
            }
        }
    }

    @Test fun safeCracking_neverStopping() {
        val hands = mapOf<String, (Float) -> Float>(
            "held still" to { sin(it * 30) * 0.6f + sin(it * 2) * 0.6f },
            "from side to side" to { asin(sin(it)) * 2 / PI.toFloat() * 25 },
            "from side to side, fast" to { sin(it * 6) * 25 },
            "round and round" to { it * 40 }
        )
        for ((name, hand) in hands) {
            for (seed in 1..40) {
                val lock = SafeLock(Random(seed))
                repeat(30 * 60) { lock.turn(hand(it / 60f), 1 / 60f) }
                assertFalse("$name, seed $seed", lock.isOpen)
            }
        }
    }

    @Test fun safeCracking_pastTheNotch() {
        val lock = SafeLock(Random(1))
        fun hold(angle: Float, frames: Int) = repeat(frames) { lock.turn(angle, 1 / 60f) }
        val notch = lock.notches[0]
        hold(0f, 60)
        hold(notch * 2.2f, 90)
        assertEquals(0, lock.drawn)
        hold(notch, 72)
        assertEquals(1, lock.drawn)
        assertTrue("on the other side", lock.notches[0] * lock.notches[1] < 0 && lock.notches[1] * lock.notches[2] < 0)
        // Settled elsewhere, the rest is at hand there
        hold(100f, 240)
        assertEquals(100f, lock.middle, 1f)
        hold(100 + lock.notches[1], 72)
        assertEquals(2, lock.drawn)
    }

    /** Without the real sensors, which would say otherwise. */
    private fun SafeCracking.letGo() = onScreen { getSystemService(SensorManager::class.java).unregisterListener(this) }

    @Test fun safeCracking() = win(89) {
        this as SafeCracking
        letGo()
        val opened = crack(20f, 1f, 0f, 60, Random(1)) {
            rest(12)
            onScreen {
                angle = it
                lock.drawn to lock.isOn
            }
        }
        assertTrue(opened)
    }

    @Test fun safeCracking_withAFinger() = mistake(89) {
        (this as SafeCracking).letGo()
        repeat(3) { drag(0f to 70f, 52f to 122f, 0f to 174f, -52f to 122f) }
        live(2_000)
    }

    @Test fun aroundTheScreen() = win(90) { drag(100f to 30f, -100f to 30f) }

    @Test fun aroundTheScreen_intoTheWall() = mistake(90) {
        repeat(3) {
            drag(-100f to 30f, 100f to 30f)
            live(1_500)
        }
    }

    private fun BehindTheWall.pressAt(way: Float) {
        while (onScreen { this.way } < way) rest(5)
        press(at(R.id.button))
    }

    @Test fun behindTheWall() = win(92) { (this as BehindTheWall).pressAt(0.96f) }

    @Test fun behindTheWall_tooSoonThenRight() = win(92) {
        (this as BehindTheWall).pressAt(0.7f)
        live(800)
        assertFalse(hasWon(92))
        while (onScreen { way } > 0.5f) rest(20)
        pressAt(0.9f)
    }

    @Test fun behindTheWall_neverInTime() = mistake(92) {
        (this as BehindTheWall).pressAt(0.5f)
        live(1_700)
        pressAt(1.16f)
        repeat(4) { press(at(R.id.button)) }
    }

    private fun GreasyPattern.follow(path: List<Int>) = drag(*path.map { GreasyPattern.dotX(it) to GreasyPattern.dotY(it) }.toTypedArray(), steps = 5)

    @Test fun greasyPattern() = win(93) {
        live(600)
        assertEquals("nothing is seen without tilting", 0f, onScreen { (this as GreasyPattern).gleam })
        (this as GreasyPattern).follow(path)
    }

    /** What the accelerometer would say, held that far from flat; the real one would say otherwise. */
    private fun GreasyPattern.hold(degrees: Double, milliseconds: Long) {
        val angle = Math.toRadians(degrees)
        val end = SystemClock.uptimeMillis() + milliseconds
        while (SystemClock.uptimeMillis() < end) {
            onScreen { feel(floatArrayOf(0f, (9.81 * sin(angle)).toFloat(), (9.81 * cos(angle)).toFloat())) }
            rest(10)
        }
    }

    @Test fun greasyPattern_tilting() = mistake(93) {
        val level = this as GreasyPattern
        onScreen { getSystemService(SensorManager::class.java).unregisterListener(level) }
        onScreen { level.forget() }
        fun gleamAt(degrees: Double) = level.run { hold(degrees, 1_500); onScreen { gleam } }
        assertEquals(0f, gleamAt(30.0))
        assertEquals("a hand that trembles", 0f, gleamAt(33.0))
        val little = gleamAt(43.0)
        assertTrue("little by little: $little", little in 0.05f..0.7f)
        assertEquals(1f, gleamAt(55.0))
        assertEquals("the other way", 1f, gleamAt(5.0))
        assertEquals("too far", 0f, gleamAt(85.0))
        // No sensor any more: the light passes by itself
        onScreen { level.forget() }
        val limit = SystemClock.uptimeMillis() + 15_000
        while (onScreen { level.gleam } < 0.9f && SystemClock.uptimeMillis() < limit) rest(20)
        assertTrue(onScreen { level.gleam } >= 0.9f)
    }

    @Test fun greasyPattern_backwards() {
        // The mark is not always the same: a few of them
        repeat(4) {
            val level = start(93) as GreasyPattern
            val path = level.path
            level.follow(path.reversed())
            assertWon(93)
        }
    }

    @Test fun greasyPattern_atRandom() = mistake(93) {
        val level = this as GreasyPattern
        level.follow(level.path.dropLast(1))
        level.follow(listOf(0, 1, 2, 5, 8, 7))
        press(on(GreasyPattern.dotX(4), GreasyPattern.dotY(4)))
        val before = level.path
        onScreen { recreate() }
        rest(1_500)
        assertEquals("the same mark after the screen is made again", before, (shown() as GreasyPattern).path)
    }

    /** On the lamp, wherever it is by now. */
    private fun Activity.lamp() = on(onScreen { (this as GlowInTheDark).lamp }, LAMP_Y)

    private fun Activity.switch() {
        press(lamp())
        live(700)
    }

    /** Takes the lamp from an end of the bar to the other, without hurry. */
    private fun Activity.sweep() {
        for (end in listOf(-420f, 420f)) {
            drag(onScreen { (this as GlowInTheDark).lamp } to LAMP_Y, end to LAMP_Y, steps = 60)
            live(400)
        }
    }

    @Test fun glowInTheDark() = win(94) {
        sweep()
        assertEquals("the light shows nothing", 0, filled())
        switch()
        live(1_000)
    }

    @Test fun glowInTheDark_tooLate() = win(94) {
        sweep()
        // Left in the light, all fades but what the lamp still lights
        live(14_000)
        switch()
        assertTrue("only where the lamp is", filled() in 10..30)
        switch()
        sweep()
        val (x, y) = onScreen { (this as GlowInTheDark).lamp } to LAMP_Y
        drag(x to y, x to y + 60)
        live(1_700)
    }

    @Test fun glowInTheDark_offAtOnce() = mistake(94, highest = 25) {
        switch()
        live(1_500)
        assertTrue("a bit of the bar glows", filled() in 15..25)
    }

    @Test fun glowInTheDark_inTheLight() = mistake(94) {
        sweep()
        live(3_000)
    }

    /** Two taps on the cap of the tube. */
    private fun Activity.unscrew() = repeat(2) {
        press(on(170f, 118f))
        live(400)
    }

    @Test fun toothpaste() = win(95) {
        drag(170f to 118f, 260f to 60f)
        live(1_000)
        drag(-285f to 118f, 145f to 118f, steps = 30)
    }

    @Test fun toothpaste_unscrewed() = win(95) {
        unscrew()
        drag(-285f to 118f, 145f to 118f, steps = 30)
    }

    @Test fun toothpaste_withItsCap() = mistake(95) {
        repeat(2) {
            drag(-285f to 118f, 130f to 118f, steps = 30)
            assertEquals("nothing comes out", 0, filled())
            live(600)
            // Loose is not off
            if (it == 0) press(on(170f, 118f))
        }
    }

    @Test fun toothpaste_fromTheMiddle() = mistake(95, highest = 99) {
        unscrew()
        repeat(2) {
            drag(-60f to 118f, 125f to 118f)
            live(900)
        }
        drag(-285f to 118f, 60f to 118f)
        live(900)
        assertEquals("all goes back in", 0, filled())
    }

    /** The bar, the big glass and the small one, where a finger takes them. */
    private val tube = 0f to 0f
    private val big = -262f to 120f
    private val small = 262f to 150f

    @Test fun pouringGlasses() = win(96) {
        drag(tube, big)
        live(1_500)
        assertEquals("the bar is empty", 0, filled())
        drag(small, big)
        live(1_500)
        drag(big, tube)
        live(1_700)
    }

    @Test fun pouringGlasses_touchingEach() = win(96) {
        listOf(tube to big, small to big, big to tube).forEach { (from, to) ->
            press(on(from.first, from.second))
            press(on(to.first, to.second))
            live(1_700)
        }
    }

    @Test fun pouringGlasses_oneTooMany() {
        mistake(96, highest = 60) {
            drag(small, tube)
            live(3_000)
            assertEquals("as it was", 60, filled())
        }
        // Then won from there
        shown()!!.run {
            drag(tube, big)
            live(1_500)
            assertEquals(0, filled())
            drag(small, big)
            live(1_500)
            drag(big, tube)
            live(1_700)
        }
        assertWon(96)
    }

    @Test fun pouringGlasses_whatDoesNotFitStays() = mistake(96, highest = 60) {
        drag(tube, big)
        live(1_500)
        drag(small, big)
        live(1_500)
        // Back from the big glass, now full, to the small one, which still holds one: two of them fit
        drag(big, small)
        live(1_500)
        drag(small, tube)
        live(1_500)
        assertEquals(60, filled())
    }

    @Test fun stuckButton() = win(98) {
        drag(0f to 128f, 0f to 50f)
        press(on(0f, 120f))
        assertEquals(50, filled())
        press(on(0f, 128f))
        assertEquals("stuck again", 50, filled())
        drag(0f to 128f, 0f to 50f)
        press(on(0f, 120f))
    }

    @Test fun stuckButton_pressing() = mistake(98) {
        repeat(6) { press(on(0f, 128f)) }
        drag(0f to 128f, 0f to 112f)
    }

    private fun stuck(): Activity = start(99).also { it.live(2_500) }

    @Test fun ninetyNine_backThenAgain() {
        stuck().run { onScreen { finish() } }
        rest(1_000)
        open(Intent(context, NinetyNine::class.java)).live(1_200)
        assertWon(99)
    }

    /** As when a call comes: another screen covers the game, which then comes back as it was. */
    @Test fun ninetyNine_throughAnotherScreen() {
        stuck()
        shell("am start -a android.settings.SETTINGS")
        rest(2_500)
        assertFalse(hasWon(99))
        shell("input keyevent KEYCODE_BACK")
        rest(2_000)
        assertWon(99)
    }

    @Test fun ninetyNine_staying() {
        val level = stuck()
        repeat(5) { press(level.on(0f, 120f)) }
        level.live(700)
        assertEquals(99, level.filled())
        // Neither a screen made again nor another look is a way out
        onScreen { level.recreate() }
        rest(2_000)
        Look.choose(context, Look.FULL)
        shown()!!.let { again -> onScreen { again.recreate() } }
        rest(2_500)
        Look.choose(context, Look.COLOUR)
        assertEquals(99, shown()!!.filled())
        assertFalse(hasWon(99))
    }

    private fun GrandFinale.waitFor(move: Move) {
        val limit = SystemClock.uptimeMillis() + 20_000
        while (onScreen { this.move } != move && SystemClock.uptimeMillis() < limit) rest(20)
        assertEquals(move, onScreen { this.move })
        live(200)
    }

    private fun Activity.hold(place: Pair<Float, Float>, milliseconds: Long) {
        val down = SystemClock.uptimeMillis()
        val finger = on(place.first, place.second)
        send(MotionEvent.ACTION_DOWN, down, finger)
        live(milliseconds)
        send(MotionEvent.ACTION_UP, down, finger)
        rest(80)
    }

    /** Every move but the last. */
    private fun GrandFinale.replay() {
        waitFor(Move.PRESS)
        repeat(3) { press(on(0f, 118f)) }
        waitFor(Move.SWIPE)
        drag(-100f to 118f, 60f to 118f)
        waitFor(Move.HOLD)
        hold(0f to 118f, 400)
        assertEquals("let go too soon", Move.HOLD, onScreen { move })
        hold(0f to 118f, 1_400)
        waitFor(Move.NUMBER)
        repeat(3) { press(at(R.id.number)) }
        waitFor(Move.STRETCH)
        val down = SystemClock.uptimeMillis()
        fun hands(apart: Float) = arrayOf(on(-apart, 118f), on(apart, 118f))
        send(MotionEvent.ACTION_DOWN, down, hands(40f)[0])
        send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *hands(40f))
        for (step in 1..10) {
            send(MotionEvent.ACTION_MOVE, down, *hands(40f + step * 8))
            rest(15)
        }
        send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *hands(120f))
        send(MotionEvent.ACTION_UP, down, hands(120f)[0])
        waitFor(Move.VOLUME)
        repeat(3) { instrumentation.sendKeyDownUpSync(KeyEvent.KEYCODE_VOLUME_UP) }
        waitFor(Move.TILT)
        drag(0f to 118f, 90f to 60f)
        waitFor(Move.NOTHING)
        live(900)
        press(on(0f, 118f))
        live(1_500)
        assertEquals("touched, it begins again", Move.NOTHING, onScreen { move })
        waitFor(Move.LEAK)
        hold(-108f to 0f, 1_200)
        waitFor(Move.PULL)
        assertEquals(90, filled())
    }

    @Test fun grandFinale_thenTheEnd() {
        (start(100) as GrandFinale).run {
            replay()
            drag(0f to 0f, 0f to 60f)
            live(500)
            assertEquals("not far enough", 90, filled())
            drag(0f to 0f, 0f to 150f)
            // The colours of the hundred levels take their time
            live(2_700)
        }
        assertWon(100)
        val limit = SystemClock.uptimeMillis() + 10_000
        while (shown() !is TheEnd && SystemClock.uptimeMillis() < limit) rest(100)
        assertEquals(TheEnd::class.java, shown()?.javaClass)
    }

    @Test fun grandFinale_madeAgain() {
        (start(100) as GrandFinale).run {
            repeat(3) { press(on(0f, 118f)) }
            waitFor(Move.SWIPE)
            onScreen { recreate() }
        }
        rest(1_200)
        assertEquals(Move.SWIPE, (shown() as GrandFinale).let { again -> onScreen { again.move } })
    }

    @Test fun grandFinale_onlyPressing() = mistake(100, highest = 10) { repeat(12) { press(on(0f, 118f)) } }

    private companion object {
        /** The shade of the lamp of level 94. */
        const val LAMP_Y = 20f
    }
}
