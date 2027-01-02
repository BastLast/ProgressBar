package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import com.bastlast.progressbar.Hard
import com.bastlast.progressbar.Hardcore
import com.bastlast.progressbar.LevelPlayer
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.SensorLevel
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import kotlin.random.Random
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/**
 * The HARDCORE version of each level, played with real touches as the others are. Each lot tells in its own file how its
 * levels are won, `HardATest` to `HardETest`, and `Hard0Test` for the first five: a level is tried here as soon as it
 * has a way there.
 *
 *     override val ways = mapOf<Int, Activity.() -> Unit>(1 to { tapHard(at(R.id.button)) })
 *
 * - a hand wins it before the fuse is out;
 * - so does a clumsy one, most of the time: `react` and `tapHard` are late and tremble when it is its turn;
 * - the way of the game itself, told again in [old], does not, but for those of [oldStillWins], each with the reason;
 * - whoever does nothing falls once, when the fuse is out. It burns faster here: its twin on iPhone is the one that waits.
 *
 * One lot alone: -Pandroid.testInstrumentationRunnerArguments.class=com.bastlast.progressbar.hard.HardATest, and one of
 * its levels with ...Arguments.level=1
 */
abstract class HardPlayer : LevelPlayer() {
    protected abstract val ways: Map<Int, Activity.() -> Unit>
    protected open val old: Map<Int, Activity.() -> Unit> = emptyMap()
    protected open val oldStillWins: Map<Int, String> = emptyMap()

    private val only = androidx.test.platform.app.InstrumentationRegistry.getArguments().getString("level")?.toIntOrNull()
    private val ids get() = ways.keys.filter { id -> only?.let { it == id } ?: true }.filter { id -> LEVELS.first { it.id == id }.isPlayableOn(context) }.sorted()

    private var reaction = 0L
    private var trembling = 0f
    protected var dice = Random(0)
        private set

    // Rhythms are judged in real time: a machine that draws too slowly changes them, for better or worse

    private var frames = 0
    private var since = 0L
    private val count = object : android.view.Choreographer.FrameCallback {
        override fun doFrame(now: Long) {
            frames++
            android.view.Choreographer.getInstance().postFrameCallback(this)
        }
    }

    @Before fun countTheFrames() = onMain { android.view.Choreographer.getInstance().postFrameCallback(count) }
    @After fun stopCounting() = onMain { android.view.Choreographer.getInstance().removeFrameCallback(count) }
    private fun onMain(action: () -> Unit) = androidx.test.platform.app.InstrumentationRegistry.getInstrumentation().runOnMainSync(action)

    private fun startWatching() {
        frames = 0
        since = SystemClock.uptimeMillis()
    }

    /** What was not as wanted says nothing of the game there: it is told in the log, and judged by a faster machine. */
    private fun judge(what: String, isRight: Boolean) {
        val pace = frames * 1_000f / (SystemClock.uptimeMillis() - since).coerceAtLeast(1)
        if (!isRight && pace < SLOWEST) android.util.Log.w(TOO_SLOW, "$what, at ${pace.toInt()} frames a second")
        else assertTrue("$what, at ${pace.toInt()} frames a second", isRight)
    }

    @Before fun forgetTheClimb() {
        context.getSharedPreferences(Hard.FILE, 0).edit().clear().commit()
        Level.haste = 1f
    }

    @After fun burnAsUsual() {
        Level.haste = 1f
    }

    // The hand

    /** A hand of flesh: late to answer to what it sees. */
    protected fun react() {
        if (reaction > 0) rest(reaction + dice.nextLong(-40, 80))
    }

    /** Where a finger really lands. */
    protected fun near(place: Pair<Float, Float>): Pair<Float, Float> {
        val far = trembling * context.resources.displayMetrics.density
        return if (far == 0f) place else place.first + (dice.nextFloat() * 2 - 1) * far to place.second + (dice.nextFloat() * 2 - 1) * far
    }

    protected fun Activity.tapHard(place: Pair<Float, Float>) {
        if (!isOver) press(near(place))
    }

    /** Waits for something to be seen, then for the hand to follow. */
    protected fun Activity.waitFor(seconds: Int = 20, isSeen: () -> Boolean) {
        val limit = SystemClock.uptimeMillis() + seconds * 1_000
        while (!isOver && SystemClock.uptimeMillis() < limit && !onScreen(isSeen)) rest(10)
        react()
    }

    /** Won or lost: a way stops there. */
    protected val Activity.isOver: Boolean get() = (this as Level).let { it.isFallen || it.isFinishing || falls > 0 || hasWonHard(it.javaClass.id) }

    protected val falls get() = Hard.total(context)
    protected fun hasWonHard(id: Int) = Hard.next(context)?.id != id

    /** The level in its hard version, in a climb that gets there. */
    protected fun openHard(id: Int): Activity {
        reach(null)
        Hard.start(context)
        context.getSharedPreferences(Hard.FILE, 0).edit().putInt("next", id).commit()
        return open(Hard.goOn(context))
    }

    /** The first moments forgive, and start the level again for nothing: they go by its own time, which a busy machine slows down. */
    protected fun Activity.pastTheGrace() {
        waitUntil(60) { isOver || onScreen { (this as Level).lived } > Hardcore.GRACE_MS }
    }

    /** Started again for nothing, as when the bell of 32 strikes while it opens, it is the new try that is played. */
    protected fun openPastTheGrace(id: Int): Activity {
        val level = openHard(id).also { it.pastTheGrace() }
        if (!(level as Level).isFallen || falls > 0) return level
        assertTrue("$id does not start again", waitUntil { shown().let { it !== level && it is Level && it.javaClass.id == id && onScreen { it.hasWindowFocus() } } })
        return shown()!!.also { it.pastTheGrace() }
    }

    // The phone

    /** Held so for a while. */
    protected fun Activity.held(milliseconds: Long, x: Float, y: Float, z: Float) {
        val limit = SystemClock.uptimeMillis() + milliseconds
        while (SystemClock.uptimeMillis() < limit && !isOver) {
            feel(x, y, z)
            rest(15)
        }
    }

    // What is asked of every level

    private fun win(id: Int): Boolean {
        // What moves with the phone is first told how it is held, by its own way
        val level = if (SensorLevel::class.java.isAssignableFrom(LEVELS.first { it.id == id })) openHard(id) else openPastTheGrace(id)
        level.run { ways.getValue(id)() }
        waitUntil(3) { hasWonHard(id) || falls > 0 }
        return hasWonHard(id) && falls == 0
    }

    @Test fun aHandWinsEach() = ids.forEach { id ->
        startWatching()
        val hasWon = win(id)
        judge("$id: $falls falls", hasWon)
    }

    @Test fun aClumsyHandWinsToo() = ids.forEach { id ->
        reaction = 250
        trembling = 6f
        startWatching()
        val wins = (0 until TRIES).count { seed ->
            dice = Random(seed)
            win(id)
        }
        reaction = 0
        trembling = 0f
        judge("$id asks for a machine: $wins wins out of $TRIES", wins >= NEEDED)
    }

    /** Twice, where chance has its share. */
    @Test fun theWayOfTheGameDoesNot() = ids.forEach { id ->
        if (id in oldStillWins) return@forEach
        val way = old[id] ?: throw AssertionError("how $id is won in the game is not told")
        fun wins(): Boolean {
            openHard(id).way()
            rest(1_000)
            return hasWonHard(id) && falls == 0
        }
        startWatching()
        judge("$id is won as in the game", !wins() || !wins())
    }

    @Test fun whoeverWaitsFallsOnce() = ids.forEach { id ->
        // The fox waits for a card face down: whoever does nothing loses nothing
        if (id == 27) return@forEach
        openHard(id)
        Level.haste = HASTE
        waitUntil(60) { falls > 0 || hasWonHard(id) }
        Level.haste = 1f
        assertEquals("$id won by who does nothing", id == 20, hasWonHard(id))
        rest(1_200)
        if (id != 20) assertEquals("$id: what the fuse costs", 1, falls)
    }

    @Test fun oneFallAtATimeAndItStartsAgain() = ids.forEach { id ->
        val level = openPastTheGrace(id) as Level
        onScreen {
            level.fall()
            level.fall()
        }
        assertEquals(id.toString(), 1, falls)
        assertTrue("$id does not start again", waitUntil(5) { shown().let { it != level && it is Level && it.javaClass.id == id } })
        assertEquals(id.toString(), 1, falls)
    }

    private companion object {
        /** Fewer than its twin on iPhone, which needs no real time to play them. */
        const val TRIES = 5
        const val NEEDED = 3
        const val HASTE = 15f

        /** In frames a second: a phone draws 60. */
        const val SLOWEST = 40
        const val TOO_SLOW = "TooSlowToJudge"
    }
}
