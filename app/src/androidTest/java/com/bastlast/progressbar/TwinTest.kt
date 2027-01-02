package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.graphics.drawable.LayerDrawable
import android.hardware.Sensor
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.view.children
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.AppShortcut
import com.bastlast.progressbar.levels.CeilingButton
import com.bastlast.progressbar.levels.HiddenBar
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.Scene
import com.bastlast.progressbar.levels.id
import java.util.concurrent.CopyOnWriteArrayList
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** What once went otherwise here than on the iPhone, and that no hand that only wins would notice. */
@RunWith(AndroidJUnit4::class)
class TwinTest : LevelPlayer() {
    private val heard = CopyOnWriteArrayList<Sound>()

    @Before fun listen() {
        context.getSharedPreferences(Hard.FILE, 0).edit().clear().commit()
        Sounds.listener = { sound, _ -> heard += sound }
    }

    @After fun paintAsUsual() {
        Sounds.listener = null
        Look.choose(context, Look.COLOUR)
        context.getSharedPreferences(Hard.FILE, 0).edit().clear().commit()
    }

    private fun practise(id: Int): Level {
        reach(null)
        return open(Mode.PRACTICE.open(context, LEVELS.first { it.id == id })) as Level
    }

    private val Level.scene get() = findViewById<android.view.ViewGroup>(R.id.level).children.filterIsInstance<Scene>().first()

    /** How full the bar is seen to be, which its number may not be. */
    private fun Activity.seen() = onScreen { (findViewById<ProgressBar>(R.id.bar).progressDrawable as LayerDrawable).findDrawableByLayerId(android.R.id.progress).level / 100 }

    @Test fun aBarThatFillsAtEachPictureIsSeenToMove() {
        context.getSharedPreferences("level99", 0).edit().clear().commit()
        open(99).run {
            waitUntil { filled() > 40 }
            val (told, seen) = onScreen { filledNow() } to seen()
            assertTrue("$told told, $seen seen", seen > told - 15)
        }
        context.getSharedPreferences("level99", 0).edit().clear().commit()
    }

    private fun Activity.filledNow() = findViewById<ProgressBar>(R.id.bar).progress

    /** As a finger from outside, which Android sees too: the touches of the other tests only go to the game. */
    private fun Activity.pullFromTheEdge() {
        val (width, dp) = resources.displayMetrics.run { widthPixels to density }
        told("input swipe ${width / 2} 1 ${width / 2} ${(240 * dp).toInt()} 250")
    }

    @Test fun theAwningHidesUntilItIsPulled() = open(42).run {
        live(300)
        assertTrue("not seen", onScreen { findViewById<View>(R.id.bar).run { y + height } } <= 0)
        assertEquals("but whole", 1f, onScreen { findViewById<View>(R.id.bar).scaleX })
        pullFromTheEdge()
        assertWon(42)
    }

    /** The bars that Android slides in at the first pull would open its notifications at the second. */
    @Test fun threePullsFromTheEdgeOpenNothingOfAndroid() {
        val level = practise(42) as HiddenBar
        level.run {
            live(1_000)
            for (pull in 1..3) {
                waitUntil { isFallen || onScreen { calmFor } > 1.6f }
                pullFromTheEdge()
                rest(500)
                assertFalse("the wind, at $pull", isFallen)
                assertTrue("the level is still in front, at $pull", pull == 3 || onScreen { hasWindowFocus() })
                live(900)
            }
            assertTrue("won", waitUntil(5) { isFinishing || isDestroyed })
        }
    }

    /** From the level before, whose screen has no bars either, and from the list. */
    @Test fun theHiddenBarWaitsForThePlayerWhereverTheyComeFrom() {
        for (from in listOf(LEVELS[29], LevelChoice::class.java, MainActivity::class.java)) for (mode in listOf(Mode.BASE, Mode.PRACTICE)) repeat(2) {
            reach(LEVELS.first { it.id == 42 })
            val before = open(Intent(context, from))
            onScreen {
                before.startActivity(mode.open(before, HiddenBar::class.java))
                before.finish()
            }
            assertTrue(waitUntil { shown() is HiddenBar })
            val level = shown()!!
            level.live(1_600)
            assertTrue("${from.simpleName} $mode", shown() === level && !level.isFinishing && !hasWon(42) && !(level as Level).isFallen)
        }
    }

    @Test fun aQuestionHoldsTheLevelsBreath() {
        val level = practise(15)
        level.live(1_500)
        onScreen { level.findViewById<View>(R.id.question).visibility = View.VISIBLE }
        val before = onScreen { level.scene.time }
        rest(500)
        onScreen { level.fall() }
        assertEquals("the drawing waits", before, onScreen { level.scene.time }, 0.06f)
        assertFalse("nothing is lost meanwhile", level.isFallen)
        onScreen { level.findViewById<View>(R.id.question).visibility = View.GONE }
        level.live(200)
        onScreen { level.fall() }
        assertTrue(level.isFallen)
    }

    /** Nobody touches it in those: it would go out in the middle, which is a fall in the HARDCORE mode. */
    @Test fun theScreenStaysOnWhereNobodyTouchesIt() = listOf(20, 11, 25, 28).forEach { id ->
        val level = open(id)
        assertNotEquals("$id", 0, onScreen { level.window.attributes.flags } and WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    @Test fun whatALevelOpensWithIsNotSung() = listOf(13, 50, 43, 85, 73).forEach { id ->
        heard.clear()
        open(id)
        assertFalse("$id sings", Sound.STEP in heard)
    }

    @Test fun theHardEndGivesNoClue() {
        val level = practise(75)
        level.run { rest(10_800) }
        assertFalse(onScreen { level.findViewById<View>(R.id.help).isShown })
    }

    @Test fun aSumLeftByAnotherClimbLeadsNowhere() {
        reach(null)
        Hard.start(context)
        val first = Hard.next(context)
        context.startActivity(Mode.CLIMB.open(context, AppShortcut::class.java).setAction("com.bastlast.progressbar.PRESSED").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
        rest(2_500)
        assertEquals(first, Hard.next(context))
        assertFalse(shown() is AppShortcut)
    }

    @Test fun thePhoneStandsOnEitherEnd() {
        open(11).run { repeat(12) { feel(-9.7f, 0.5f, 0.5f); rest(20) } }
        assertWon(11)
        open(11).run { repeat(12) { feel(9.7f, 0.5f, 0.5f); rest(20) } }
        assertWon(11)
    }

    /** Opened lying on a table, then held up in front of the eyes. */
    @Test fun theBalloonStaysInSight() {
        val level = open(74) as CeilingButton
        level.run { repeat(40) { feel(0f, 0f, 9.8f); rest(15) } }
        level.run { repeat(60) { feel(0f, 1f, -9.7f); rest(15) } }
        level.live(600)
        assertTrue("${level.buttonY}", onScreen { level.buttonY } in -90f..90f)
    }

    /** The piece touched, then the hole: in the hard version, that would be no matter of timing. */
    @Test fun thePieceOfTheHardBridgeIsToBeCarried() {
        practise(37).run {
            live(1_200)
            press(at(R.id.button))
            live(700)
            for (x in -150..150 step 50) press(on(x.toFloat(), 0f))
            live(1_500)
            assertEquals(0, filled())
        }
    }

    @Test fun aWrongCodeIsFeltAsOne() {
        open(52).run {
            press(at(R.id.digit1))
            waitUntil(5) { Sound.FAIL in heard }
        }
        assertTrue(Sound.FAIL in heard)
    }

    @Test fun theSandThatHasRunStaysThere() {
        open(50).run {
            val end = filled() + 20
            waitUntil(10) { feel(0f, -9.8f, 0f); filled() > end }
            val reached = filled()
            val limit = onScreen { (this as Level).scene.time } + 1.5f
            waitUntil(20) { feel(0f, 9.8f, 0f); onScreen { (this as Level).scene.time } > limit }
            assertTrue("${filled()} after $reached", filled() >= reached)
        }
    }

    /** In one colour, the room and its words are of the same one once the lamp is out. */
    @Test fun theCluesAreReadInTheDark() {
        Look.choose(context, Look.FULL)
        val level = open(94) as com.bastlast.progressbar.levels.GlowInTheDark
        level.run {
            waitUntil { onScreen { !lamp.isNaN() } }
            val (x, y) = onScreen { lamp } to -10f
            press(on(x, y))
            live(1_500)
            assertFalse("the lamp is out", isLit)
            val words = onScreen { findViewById<TextView>(R.id.hint).currentTextColor }
            assertNotEquals(onScreen { paint(R.attr.ink) }, words)
            val back = onScreen { findViewById<View>(R.id.hints).background }
            val drawn = onScreen {
                val picture = android.graphics.Bitmap.createBitmap(40, 40, android.graphics.Bitmap.Config.ARGB_8888)
                back.copyBounds().let { old -> back.setBounds(0, 0, 40, 40); back.draw(android.graphics.Canvas(picture)); back.bounds = old }
                picture.getPixel(20, 20) or 0xff000000.toInt()
            }
            assertTrue("read on what is behind", androidx.core.graphics.ColorUtils.calculateContrast(words, drawn) > 4)
        }
    }

    private fun told(command: String) = android.os.ParcelFileDescriptor.AutoCloseInputStream(instrumentation.uiAutomation.executeShellCommand(command)).bufferedReader().readText()

    /** On a phone of 640 x 360 dp, as many still are. */
    @Test fun nothingOverlapsOnASmallPhone() {
        val (size, density) = listOf("wm size", "wm density").map { Regex("Override [a-z]+: (.*)").find(told(it))?.groupValues?.get(1)?.trim() ?: "reset" }
        try {
            told("wm size 720x1280")
            told("wm density 320")
            rest(2_000)
            open(13).run {
                live(300)
                val dials = listOf(R.id.digit1, R.id.digit2, R.id.digit3).map { onScreen { findViewById<View>(it).run { x..x + width } } }
                dials.zipWithNext { one, next -> assertTrue("$one and $next", one.endInclusive <= next.start + 1) }
            }
            open(31).run { assertTrue("the whole machine is there", onScreen { IntArray(2).also(findViewById<View>(R.id.piece)::getLocationInWindow)[0] } > 30) }
        } finally {
            told("wm size $size")
            told("wm density $density")
            rest(1_500)
        }
    }
}
