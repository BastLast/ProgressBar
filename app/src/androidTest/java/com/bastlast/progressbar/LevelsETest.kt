package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.TextView
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.view.isVisible
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.AskForHelp
import com.bastlast.progressbar.levels.BlindSearch
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.ZipFastener
import com.bastlast.progressbar.levels.hints
import kotlin.math.min
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Plays levels born from 77 to 88 with real touches, and checks that the likely mistake does not win. Places are given
 * from the middle of the bar, in the units of the drawings. 80, 83 and 86 are played by scripts/play-sensors-e.sh.
 */
@RunWith(AndroidJUnit4::class)
class LevelsETest : Player() {
    private val Activity.bar get() = findViewById<View>(R.id.bar)
    private val Activity.unit get() = bar.rootView.let { min(it.width / 840f, it.height / 400f) }
    private val Activity.reach get() = bar.width / 2f / unit
    private val Activity.bottom get() = (bar.rootView.height - at(R.id.bar).second) / unit

    private fun Activity.on(x: Float, y: Float) = at(R.id.bar).let { (middleX, middleY) -> middleX + x * unit to middleY + y * unit }

    /** Without waiting for the screen to be still, as [tap] does: these levels never are. */
    private fun press(place: Pair<Float, Float>, heldFor: Long = 0) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        rest(heldFor)
        send(MotionEvent.ACTION_UP, down, place)
        rest(50)
    }

    private fun Activity.drag(from: Pair<Float, Float>, to: Pair<Float, Float>) {
        val start = on(from.first, from.second)
        val end = on(to.first, to.second)
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, start)
        for (step in 1..STEPS) {
            send(MotionEvent.ACTION_MOVE, down, start.first + (end.first - start.first) * step / STEPS to start.second + (end.second - start.second) * step / STEPS)
            rest(10)
        }
        send(MotionEvent.ACTION_UP, down, end)
        rest(50)
    }

    /** However slow the phone is. */
    private fun await(isDone: () -> Boolean) {
        val limit = SystemClock.uptimeMillis() + 8_000
        while (!isDone() && SystemClock.uptimeMillis() < limit) rest(50)
        assertTrue(isDone())
    }

    private fun mistake(birth: Int, highest: Int = 0, moves: Activity.() -> Unit) = open(birth).run {
        moves()
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(birth))
    }

    private fun Activity.spot() = onScreen { (this as BlindSearch).spot.let { it.x to it.y } }

    @Test fun blindSearch() = play(77) {
        repeat(2) {
            val (x, y) = spot()
            press(on(x + 10, y), heldFor = 1_500)
        }
    }

    @Test fun blindSearch_tappingAtRandom() = mistake(77) {
        for (x in -300..300 step 100) press(on(x.toFloat(), 105f))
        // Right on it, but not for long enough
        val (x, y) = spot()
        repeat(3) { press(on(x, y), heldFor = 300) }
        // Long enough, but elsewhere
        press(on(if (x > 0) -250f else 250f, 105f), heldFor = 1_500)
    }

    /** Takes the slider of the zip to these places, from 0 to 1, without letting it go. */
    private fun Activity.zip(vararg places: Float) {
        val level = this as ZipFastener
        val reach = onScreen { level.scene.reach }
        val start = onScreen { level.sliderX }
        val path = (listOf(start) + places.map { (it * 2 - 1) * reach }).map { on(it, 20f) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, path[0])
        for ((from, to) in path.zipWithNext()) for (step in 1..STEPS) {
            send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / STEPS to from.second)
            rest(16)
        }
        send(MotionEvent.ACTION_UP, down, path.last())
        rest(50)
    }

    @Test fun zipFastener() = play(78) {
        val back = ZipFastener.BACK + 0.04f
        zip(0.6f, ZipFastener.THREADS[0] - back, 0.9f, ZipFastener.THREADS[1] - back, 1.05f)
    }

    @Test fun zipFastener_pulledHarder() = mistake(78, highest = 47) { repeat(4) { zip(1.1f) } }

    @Test fun rubberBand() = play(79) { drag(40f to 0f, 60f to bottom * 0.75f) }

    @Test fun rubberBand_upwards() = play(79) { drag(-150f to 0f, -150f to -130f) }

    @Test fun rubberBand_notFarEnough() = mistake(79) {
        repeat(4) { drag(0f to 0f, 0f to 70f) }
        // It empties at once
        rest(1_500)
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
        rest(800)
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
        rest(500)
        val before = filled()
        assertTrue("filled $before", before > 10)
        rest(9_000)
        assertTrue("it rolls back", filled() < before)
    }

    private fun shortcuts() = ShortcutManagerCompat.getDynamicShortcuts(context)

    /** As the home screen does with what the level gave it. */
    @Test fun appShortcut() {
        open(83)
        context.startActivities(shortcuts().single().intents.onEach { it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
        assertWon(83)
        // Nothing is left on the icon
        await { shortcuts().isEmpty() }
    }

    /** Up to 2.4.0 the class had another name, which the shortcuts already on a phone still ask for. */
    @Test fun appShortcut_fromAnOldShortcut() {
        open(83)
        context.startActivity(Intent("com.bastlast.progressbar.PRESSED").setClassName(context, "com.bastlast.progressbar.levels.Level83").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        assertWon(83)
    }

    @Test fun appShortcut_pressingTheDrawing() = mistake(83) {
        press(on(0f, 96f), heldFor = 800)
        rest(1_300)
        press(on(0f, 96f))
        instrumentation.runOnMainSync { recreate() }
        rest(1_000)
        assertEquals(1, shortcuts().size)
    }

    @Test fun appShortcut_passedOver() {
        context.getSharedPreferences("tokens", 0).edit().clear().commit()
        open(83).run {
            onScreen { (this as Level).skip(findViewById(R.id.skip)) }
            await { onScreen { findViewById<View>(R.id.question).isVisible } }
            rest(1_000)
            press(at(R.id.yes))
        }
        await { 83 in Progress.skipped(context) }
        await { shortcuts().isEmpty() }
    }

    @Test fun askForHelp() = play(84) {
        repeat(5) {
            press(at(R.id.help))
            rest(500)
        }
    }

    @Test fun askForHelp_pressingElsewhere() = mistake(84) { repeat(6) { press(on(-200f + it * 80, 100f)) } }

    @Test fun askForHelp_theCluesAndTheWayOutStay() = mistake(84, highest = 20) {
        val hint = findViewById<TextView>(R.id.hint)
        val hints = AskForHelp::class.java.hints(this)
        press(at(R.id.help))
        rest(500)
        assertEquals(hints[0], hint.text)
        press(at(R.id.more))
        rest(500)
        // A real clue: the game may ask whether it is really wanted
        if (onScreen { findViewById<View>(R.id.question).isVisible }) press(at(R.id.yes))
        rest(500)
        assertEquals(hints[1], hint.text)
        assertTrue(onScreen { findViewById<View>(R.id.help).isVisible })
        press(at(R.id.skip))
        rest(300)
        assertTrue(onScreen { findViewById<View>(R.id.question).isVisible })
        press(at(R.id.no))
    }

    @Test fun overflowingBar() = play(87) { drag(100f to 0f, 100f to bottom * 0.78f) }

    @Test fun overflowingBar_upwards() = play(87) { drag(-200f to 0f, -200f to -122f) }

    @Test fun overflowingBar_pushingItBack() = mistake(87) {
        drag(reach - 5 to 0f, -reach to 0f)
        repeat(4) { press(on(0f, 0f)) }
        drag(0f to 0f, 0f to 80f)
        rest(1_000)
    }

    @Test fun infinityEight() = play(88) {
        press(on(-60f, 118f))
        drag(44f to 88f, 74f to 118f)
        rest(400)
        press(on(-60f, 118f))
    }

    @Test fun infinityEight_takenByItsMiddle() = play(88) {
        drag(44f to 118f, 130f to 118f)
        rest(400)
        press(on(44f, 118f))
    }

    @Test fun infinityEight_eightByEight() = mistake(88) {
        repeat(20) { press(on(if (it % 2 == 0) -60f else 44f, 118f)) }
        // Hardly turned, it stands up again
        drag(44f to 88f, 60f to 90f)
        rest(400)
        press(on(44f, 118f))
    }

    @Test fun eachCanBeMadeAgain() {
        for (birth in listOf(77, 78, 79, 80, 82, 83, 84, 86, 87, 88)) {
            val level = open(birth)
            instrumentation.runOnMainSync(level::recreate)
            rest(700)
            assertEquals(level.javaClass, shown()?.javaClass)
        }
    }

    private companion object {
        const val STEPS = 8
    }
}
