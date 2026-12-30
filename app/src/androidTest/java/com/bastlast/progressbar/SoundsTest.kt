package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.SystemClock
import android.view.MotionEvent
import android.widget.CompoundButton
import androidx.core.content.edit
import androidx.core.content.getSystemService
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.util.concurrent.CopyOnWriteArrayList
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** The sounds are only known here to be asked for and taken by Android: nobody hears them. */
@RunWith(AndroidJUnit4::class)
class SoundsTest : Player() {
    private val audio = context.getSystemService<AudioManager>()!!
    private val heard = CopyOnWriteArrayList<Pair<Sound, Float>>()
    private val names get() = heard.map { it.first }

    @Before
    fun listen() {
        audio.ringerMode = AudioManager.RINGER_MODE_NORMAL
        context.getSharedPreferences("settings", Context.MODE_PRIVATE).edit(commit = true) { clear() }
        Sounds.listener = { sound, speed -> heard += sound to speed }
    }

    @After
    fun stopListening() {
        Sounds.listener = null
        audio.ringerMode = AudioManager.RINGER_MODE_NORMAL
        context.getSharedPreferences("settings", Context.MODE_PRIVATE).edit(commit = true) { clear() }
    }

    private fun waitFor(what: String, isTrue: () -> Boolean) {
        val limit = SystemClock.uptimeMillis() + 5_000
        while (!isTrue() && SystemClock.uptimeMillis() < limit) {
            rest(50)
        }
        assertTrue(what, isTrue())
    }

    private fun openQuietly(id: Int) = open(id).also { heard.clear() }

    @Test
    fun everyFileLoads() {
        open(1)
        waitFor("every sound is loaded") { onScreen { Sounds.ready.size } == Sound.entries.size }
    }

    @Test
    fun theBarClimbsToTheWin() {
        openQuietly(1).run { repeat(5) { tap(at(R.id.button)); rest(120) } }
        assertWon(1)
        waitFor("the win is heard") { Sound.WIN in names }
        val steps = heard.filter { it.first == Sound.STEP }.map { it.second }
        assertEquals("a note for each step but the last", 4, steps.size)
        assertEquals("higher and higher", steps.sorted().distinct(), steps)
        assertEquals("the finger is heard each time", 5, names.count { it == Sound.PRESS })
    }

    @Test
    fun theSwitchTurnsThemOffAndOn() {
        val settings = open(Intent(context, Settings::class.java))
        val switch = settings.findViewById<CompoundButton>(R.id.sound)
        assertTrue("on at first", onScreen { switch.isChecked } && Sounds.isOn(context))

        tap(settings.at(R.id.sound))
        waitFor("off") { !Sounds.isOn(context) }
        openQuietly(1).run { tap(at(R.id.button)) }
        rest(300)
        assertEquals("nothing once off", emptyList<Sound>(), names)

        val again = open(Intent(context, Settings::class.java))
        assertFalse("still off when it comes back", onScreen { again.findViewById<CompoundButton>(R.id.sound).isChecked })
        tap(again.at(R.id.sound))
        waitFor("on") { Sounds.isOn(context) }
        waitFor("it says so") { Sound.MENU in names }
    }

    @Test
    fun theGameIsHeardWhenThePhoneOnlyVibrates() {
        audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE
        waitFor("the phone vibrates only") { audio.ringerMode != AudioManager.RINGER_MODE_NORMAL }
        val level = openQuietly(1)
        level.tap()
        assertTrue("the silent mode is for calls", names.isNotEmpty())
        audio.ringerMode = AudioManager.RINGER_MODE_NORMAL
        waitFor("the phone rings again") { audio.ringerMode == AudioManager.RINGER_MODE_NORMAL }
        level.tap()
        assertTrue("heard again", Sound.STEP in names)
    }

    private fun android.app.Activity.tap() {
        tap(at(R.id.button))
        rest(300)
    }

    @Test
    fun nothingOnceTheGameIsLeft() {
        val level = openQuietly(1) as Screen
        shell("input keyevent KEYCODE_HOME")
        waitFor("the game is left") { shown() == null }
        rest(1_000)
        onScreen { level.play(Sound.WIN) }
        assertEquals("nothing from behind", emptyList<Sound>(), names)
    }

    @Test
    fun doingNothingIsSilent() {
        openQuietly(20)
        rest(4_000)
        assertEquals("no hint that it works", emptyList<Sound>(), names)
        assertWon(20)
    }

    @Test
    fun theCatPurrsWithoutStuttering() {
        val level = openQuietly(97) as com.bastlast.progressbar.levels.SleepingCat
        val cat = onScreen { level.scene.toScreen(level.x, level.y - 40) }
        repeat(2) { swipe(cat, cat.first + 20 to cat.second) }
        assertEquals("one purr, which goes on", listOf(Sound.PURR), names)
        rest(1_200)
        swipe(cat, cat.first + 20 to cat.second)
        assertEquals("another once it had fallen silent", listOf(Sound.PURR, Sound.PURR), names)
    }

    @Test
    fun theCatPurrsLouderBeforeItRollsOver() {
        val level = openQuietly(97) as com.bastlast.progressbar.levels.SleepingCat
        val cat = onScreen { level.scene.toScreen(level.x, level.y - 40) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, cat)
        waitFor("it rolls over") { rest(100); onScreen { level.rolled } != null }
        assertEquals("one purr gives way to the other", listOf(Sound.PURR, Sound.PURR_ACTIVE), names)
        send(MotionEvent.ACTION_UP, down, cat)
    }

    @Test
    fun aSlowFillingSingsEachNoteOnce() {
        val scale = Scale()
        assertEquals("one for each degree but the first", 6, (0 until 99).count { scale.climb(it, it + 1) != null })
        assertNull("no stutter around a degree", (98 downTo 86).firstNotNullOfOrNull { scale.climb(it, it - 1) })
        assertNull(scale.climb(85, 86))
        scale.climb(86, 0)
        assertNotNull("sung again once emptied", scale.climb(14, 15))
        assertEquals("a step always counts", 1f, scale.climb(15, 20))
        assertEquals("the top is just under the win", 11, (0..11).first { Scale.higher(it) >= Scale.speed(99) })
    }
}
