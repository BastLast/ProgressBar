package com.bastlast.progressbar

import android.app.Activity
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.GreasyPattern
import com.bastlast.progressbar.levels.SliceBar
import com.bastlast.progressbar.levels.PiggyBank
import com.bastlast.progressbar.levels.ZeroBasket
import com.bastlast.progressbar.levels.id
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The levels won by a movement of the fingers on the bar or across the screen, and the likely mistakes. */
@RunWith(AndroidJUnit4::class)
class StrokeLevelsTest : LevelPlayer() {
    @Test fun rollingBall() = play(4) { repeat(8) { if (!hasWon(4)) { swipeAcross(true); rest(200) } } }

    @Test fun sliderStop() = play(8) {
        val area = onScreen { IntArray(2).also { findViewById<View>(R.id.slider).getLocationOnScreen(it) } }
        val bar = onScreen { findViewById<android.widget.SeekBar>(R.id.slider) }
        val start = area[0] + bar.paddingLeft
        val y = area[1] + bar.height / 2f
        val x = start + (bar.width - bar.paddingLeft - bar.paddingRight) * 0.62f
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, start + 1f to y)
        for (step in 1..10) {
            send(MotionEvent.ACTION_MOVE, down, start + (x - start) * step / 10 to y)
        }
        send(MotionEvent.ACTION_UP, down, x to y)
    }

    /** A swipe the phone did not take for one is made again, as anyone would; few are allowed. */
    @Test fun pingPong() = play(10) {
        var toTheRight = true
        var swipes = 0
        while (!hasWon(10) && swipes < 9) {
            val before = filled()
            swipeAcross(toTheRight)
            swipes++
            if (filled() > before) toTheRight = !toTheRight
        }
        android.util.Log.i("StrokeLevelsTest", "level 10 took $swipes swipes")
    }

    @Test fun stretchBar() = play(22) {
        val y = resources.displayMetrics.heightPixels * 0.75f
        val middle = resources.displayMetrics.widthPixels / 2f
        val second = MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT)
        fun fingers(gap: Float) = arrayOf(middle - gap to y, middle + gap to y)
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, middle - 150 to y)
        send(second, down, *fingers(150f))
        for (step in 1..30) {
            send(MotionEvent.ACTION_MOVE, down, *fingers(150f + step * 20))
            rest(10)
        }
        send(MotionEvent.ACTION_CANCEL, down, *fingers(750f))
    }

    @Test fun lyingBar() = play(34) {
        val (middle, y) = at(R.id.bar)
        val half = onScreen { findViewById<View>(R.id.bar).width } / 2f
        swipe(middle + half to y, middle to y)
        live(600)
        assertEquals("let go halfway, the bar fills again", 100, filled())
        swipe(middle + half to y, middle - half to y)
    }

    @Test fun sliceBar() = play(43) {
        val bar = box(R.id.bar)
        fun slice(place: Float) = (bar.left + bar.width * place).let { swipe(it to bar.top - 40 * dp, it to bar.bottom + 40 * dp) }
        slice(0.85f)
        assertNotWonYet(43)
        rest(1_200)
        assertTrue("shorter, so fuller", filled() in 69..75)
        slice(0.3f)
        assertNotWonYet(43)
        live(1_200)
        slice(onScreen { (this as SliceBar).content } + 0.02f)
        live(800)
    }

    @Test fun sliceBar_aTouchCutsToo() = play(43) {
        val bar = box(R.id.bar)
        tap(bar.left + bar.width * 0.62f to bar.middle)
        live(800)
    }

    /** Throws the ball towards the zero, that much beside it, and as fast as told, in units a second. */
    private fun Activity.throwBall(fast: Float, beside: Float = 0f) {
        val home = -(bar.rootView.width / unit) * 0.2f to bottom * 0.5f + 40
        val zero = 30f to -85f
        val across = zero.first - home.first
        val rise = home.second - zero.second
        val far = hypot(across, rise)
        val down = SystemClock.uptimeMillis()
        fun place(milliseconds: Long) = (fast * milliseconds / 1000 / far).let { on(home.first + (across * (1 + beside)) * it, home.second - rise * it) }
        send(MotionEvent.ACTION_DOWN, down, down, place(0))
        for (time in 10L..100L step 10) {
            rest((down + time - SystemClock.uptimeMillis()).coerceAtLeast(0))
            send(MotionEvent.ACTION_MOVE, down, down + time, place(time))
        }
        send(MotionEvent.ACTION_UP, down, down + 101, place(101))
        live(1_800)
        // On a busy machine it is still in the air
        waitUntil { onScreen { !(this as ZeroBasket).isFlying } }
        live(300)
    }

    /** Soft, hard, too flat or in a lob, as hands throw: towards the zero, it goes in. */
    @Test fun zeroBasket() = play(60) {
        for ((fast, beside) in listOf(500f to 0.5f, 1_800f to 0.08f, 900f to -0.55f)) throwBall(fast, beside)
    }

    @Test fun zeroBasket_missedThenHelped() = play(60) {
        // Away from it, then straight up: the first is never meant for it, the second is once a throw was missed
        repeat(2) { throwBall(900f, -2.5f) }
        assertEquals("thrown the other way, it does not go in", 0, filled())
        repeat(3) { throwBall(900f, -1f) }
    }

    /** Let go softly, it only comes back to its place. */
    @Test fun zeroBasket_droppingIt() = mistake(60) { repeat(3) { throwBall(120f) } }

    @Test fun zeroBasket_tappingTheZero() = mistake(60) { repeat(4) { press(at(R.id.number)); press(on(30f, -85f)) } }

    private fun Activity.breakThePig() {
        // A busy machine loses a blow now and then
        repeat(40) {
            if (onScreen { (this as PiggyBank).coinsOnTheFloor.isEmpty() }) {
                press(on(0f, 120f))
                rest(120)
            }
        }
        live(1_800)
    }

    /** Who would rather break it than turn it over may, but no finger takes the coins: they are still to be poured. */
    @Test fun piggyBank_broken() = mistake(86) {
        breakThePig()
        repeat(5) {
            val coin = onScreen { (this as PiggyBank).coinsOnTheFloor.first() }
            drag(coin, 0f to 5f)
            rest(200)
        }
    }

    @Test fun piggyBank_brokenThenLeft() = mistake(86) {
        breakThePig()
        repeat(4) { press(onScreen { (this as PiggyBank).coinsOnTheFloor.first() }.let { on(it.first, it.second) }) }
        live(1_500)
    }

    @Test fun piggyBank_crackedOnly() = mistake(86) {
        repeat(27) { press(on(0f, 120f)) }
        repeat(6) { press(on(-300f, 150f)) }
    }

    @Test fun pianoKeys() = play(45) { glide(-280f to 120f, 280f to 120f, during = 250) }

    @Test fun pianoKeys_tapping() = mistake(45, highest = 86) {
        repeat(3) { for (key in -3..3) { press(on(key * 84f, 120f)); rest(70) } }
        live(900)
        assertEquals(0, filled())
    }

    /** From one end of the bar to the other, at that height. */
    private fun Activity.scratch(vararg heights: Float) = heights.forEach { glide(10 - reach to it, reach - 10 to it, during = 500) }

    @Test fun scratchCoat() = play(48) { scratch(-135f, -108f, -81f, -54f, -30f) }

    @Test fun scratchCoat_onceAllTheRestIsScratched() = play(48) {
        scratch(0f, 30f, 60f, 90f, 120f, 150f, 180f)
        // What fell beside the bar is no loss for it
        scratch(-30f, -54f, -81f, -108f, -135f)
    }

    @Test fun scratchCoat_scratchingTheBarAndUnderIt() = mistake(48, highest = 3) {
        scratch(0f, 30f, 60f, 90f, 120f, 150f, 180f)
        live(1500)
    }

    @Test fun scratchCoat_aSingleStroke() = mistake(48, highest = 50) {
        scratch(-100f)
        waitUntil(5) { filled() > 20 }
        live(1500)
        val once = filled()
        assertTrue("filled $once", once > 20)
        // Nothing is left to fall from there
        scratch(-100f)
        live(1500)
        assertEquals(once.toFloat(), filled().toFloat(), 2f)
    }

    @Test fun drawBar() = play(51) {
        glide(12 - reach to 0f, 0f to 40f, reach - 12 to 5f, during = 400)
        live(300)
        assertFalse("never in one stroke", hasWon(51))
        assertEquals(59f, filled().toFloat(), 4f)
        glide(reach - 12 to 0f, 0f to 20f, during = 400)
    }

    @Test fun drawBar_fromTheOtherEnd() = play(51) {
        glide(reach - 12 to 0f, 12 - reach to 0f, during = 400)
        glide(12 - reach to 0f, 0f to 0f, during = 400)
    }

    @Test fun drawBar_alwaysFromTheSameEnd() = mistake(51, highest = 62) {
        press(on(12 - reach, 0f))
        press(on(reach - 12, 0f))
        repeat(3) { glide(12 - reach to 0f, reach - 12 to 0f, during = 400) }
        // From where it stopped, or from the middle, it is dry
        glide(reach * 0.15f to 0f, reach - 12 to 0f, during = 200)
        glide(0f to 0f, reach - 12 to 0f, during = 200)
    }

    @Test fun drawBar_aDoodleGoesNowhere() = mistake(51, highest = 75) {
        for (side in listOf(-1, 1)) glide(*Array(16) { side * (reach - 12 - it * 12) to if (it % 2 == 0) 0f else 60f }, during = 60)
    }

    @Test fun drawBar_theEraser() = mistake(51) {
        glide(12 - reach to 0f, 0f to 0f, during = 300)
        assertTrue("${filled()}", filled() > 30)
        press(on(236f, 180f))
        live(700)
    }

    /** Two fingers, this far from the middle at the start and at the end. */
    private fun Activity.pinch(from: Float, to: Float) {
        val down = SystemClock.uptimeMillis()
        val second = MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT)
        send(MotionEvent.ACTION_DOWN, down, on(-from, 20f))
        send(second, down, on(-from, 20f), on(from, 20f))
        for (step in 1..20) {
            val away = from + (to - from) * step / 20
            send(MotionEvent.ACTION_MOVE, down, on(-away, 20f), on(away, 20f))
            rest(10)
        }
        send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, on(-to, 20f), on(to, 20f))
        send(MotionEvent.ACTION_UP, down, on(-to, 20f))
        rest(100)
    }

    @Test fun stepBack() = play(55) {
        live(FALL_MS)
        repeat(5) { if (!hasWon(55)) pinch(240f, 70f) }
    }

    @Test fun stepBack_tappingTwice() = play(55) {
        live(FALL_MS)
        repeat(5) {
            if (!hasWon(55)) repeat(2) { press(on(0f, 60f)) }
            live(800)
        }
    }

    /** The first two are a double tap, which is one step; after them, without a rest, no other. */
    @Test fun stepBack_banging() = mistake(55, highest = 30) {
        live(FALL_MS)
        repeat(12) { press(on(0f, 60f)) }
        live(1_000)
    }

    @Test fun stepBack_spreading() = mistake(55) {
        live(FALL_MS)
        repeat(3) { pinch(70f, 240f) }
        press(on(0f, 60f))
        live(1_500)
    }

    /** On a slow emulator the snail stays behind the finger: it is taken again where it is, as a player does. */
    @Test fun slowSnail() = play(57) {
        val limit = SystemClock.uptimeMillis() + 60_000
        while (!hasWon(57) && SystemClock.uptimeMillis() < limit) {
            val way = filled() / 100f
            glide(62 - reach + way * (2 * reach - 124) to 60f, reach - 30 to 60f, during = (7_500 * (1 - way)).toLong() + 500)
        }
    }

    @Test fun slowSnail_pullingFast() = mistake(57, highest = 45) {
        repeat(4) { glide(62 - reach to 60f, reach - 30 to 60f, during = 600) }
        live(500)
    }

    @Test fun rubberBand() = play(79) { drag(40f to 0f, 60f to bottom * 0.75f) }

    @Test fun rubberBand_upwards() = play(79) { drag(-150f to 0f, -150f to -130f) }

    @Test fun rubberBand_notFarEnough() = mistake(79) {
        repeat(4) { drag(0f to 0f, 0f to 70f) }
        // It empties at once
        live(1_500)
        assertEquals(0, filled())
        drag(-300f to 0f, 300f to 0f)
    }

    /** Pulls the road towards oneself, beside the bar, until it is won. */
    private fun Activity.pullRoad(times: Int) {
        for (stroke in 1..times) if (!hasWon(82)) drag(150f to 20f, 150f to bottom - 15)
    }

    @Test fun farAwayBar() = play(82) { pullRoad(60) }

    @Test fun farAwayBar_upwards() = play(82) {
        pullRoad(2)
        live(800)
        val before = filled()
        // Not from the very edge, which belongs to Android
        drag(-200f to bottom - 60, -200f to 20f)
        assertTrue("it goes back", filled() < before)
        pullRoad(60)
    }

    @Test fun farAwayBar_draggingTheBar() = mistake(82) {
        repeat(5) { drag(0f to -16f, 0f to bottom - 15) }
        drag(0f to -16f, 300f to -16f)
        repeat(3) { press(on(0f, -16f)) }
    }

    @Test fun farAwayBar_leftAlone() = mistake(82, highest = 60) {
        pullRoad(2)
        live(500)
        val before = filled()
        assertTrue("filled $before", before > 10)
        live(9_000)
        assertTrue("it rolls back", filled() < before)
    }

    @Test fun overflowingBar() = play(87) { drag(100f to 0f, 100f to bottom * 0.78f) }

    @Test fun overflowingBar_upwards() = play(87) { drag(-200f to 0f, -200f to -122f) }

    @Test fun overflowingBar_pushingItBack() = mistake(87) {
        drag(reach - 5 to 0f, -reach to 0f)
        repeat(4) { press(on(0f, 0f)) }
        drag(0f to 0f, 0f to 80f)
        live(1_000)
    }

    /** To the cheese and back, twice: always away from the cat. */
    @Test fun aroundTheScreen() = winInItsTime(90) {
        for ((runs, side) in listOf(-1, 1, -1, 1).withIndex()) {
            drag(-side * 100f to -50f, side * 100f to -50f)
            live(1_800)
            if (runs < 3) assertEquals(25 * (runs + 1), filled())
        }
    }

    @Test fun aroundTheScreen_towardsTheCat() = mistakeInItsTime(90) {
        repeat(3) {
            drag(-100f to -50f, 100f to -50f)
            live(3_400)
        }
    }

    /** The cat, the cheese, the hole: something happens, and nothing more. */
    @Test fun aroundTheScreen_touching() = mistakeInItsTime(90) {
        for (x in listOf(0f, reach - 84, 50 - reach)) repeat(2) { press(on(x, 110f)) }
        live(1_000)
    }

    /** Beside the cheese, the cat is on the other side. */
    @Test fun aroundTheScreen_theSameWayAgain() = mistakeInItsTime(90, highest = 25) {
        repeat(2) {
            drag(100f to -50f, -100f to -50f)
            live(3_400)
        }
    }

    private fun GreasyPattern.follow(path: List<Int>) = drag(*path.map { GreasyPattern.dotX(it) to GreasyPattern.dotY(it) }.toTypedArray(), steps = 5)

    @Test fun greasyPattern() = winInItsTime(93) {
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

    @Test fun greasyPattern_tilting() = mistakeInItsTime(93) {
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

    @Test fun greasyPattern_atRandom() = mistakeInItsTime(93) {
        val level = this as GreasyPattern
        level.follow(level.path.dropLast(1))
        level.follow(listOf(0, 1, 2, 5, 8, 7))
        press(on(GreasyPattern.dotX(4), GreasyPattern.dotY(4)))
        val before = level.path
        onScreen { recreate() }
        rest(1_500)
        assertEquals("the same mark after the screen is made again", before, (shown() as GreasyPattern).path)
    }

    private companion object {
        /** Falling into the level of StepBack takes longer on a slow emulator. */
        const val FALL_MS = 3_000L
    }
}
