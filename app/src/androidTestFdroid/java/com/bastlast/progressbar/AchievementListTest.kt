package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.graphics.Rect
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.id
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** The achievements of the game of F-Droid, which stay on the phone: told once, kept for good, listed in the game. */
class AchievementListTest : Player() {
    @Before fun forgetEverything() {
        Look.choose(context, Look.COLOUR)
        listOf("done", "skipped", "save").forEach(context::deleteFile)
        listOf("achievements", "tokens", "patience", "run").forEach { context.getSharedPreferences(it, 0).edit().clear().commit() }
    }

    @After fun leaveTheLookAlone() = Look.choose(context, Look.entries.first())

    private fun win(count: Int) = LEVELS.take(count).forEach { Progress.win(context, it.id) }

    private fun tellAll() = Achievement.entries.filter { Trophies.isEarned(context, it) }.forEach { Trophies.tell(context, it) }

    private fun open(screen: Class<out Activity>) = open(Intent(context, screen))

    private fun Activity.banner(): String? = onScreen { findViewById<TextView>(R.id.banner_name)?.text?.toString() }

    /** What screen readers say of each. */
    private fun said(): List<String> = open(AchievementList::class.java).run {
        onScreen { findViewById<ViewGroup>(R.id.trophies).let { list -> List(list.childCount) { list.getChildAt(it).contentDescription.toString() } } }
    }

    private fun name(achievement: Achievement) = Trophies.name(context, achievement)

    /** What is said of one in the list, where those out of reach are not. */
    private fun List<String>.of(achievement: Achievement) = this[Achievements.all(context).indexOf(achievement)]

    /** Nobody can share a level from here yet: what rewards it is not told of. */
    @Test fun whatIsOutOfReachIsNotListed() {
        val ofCodes = listOf(Achievement.YOUR_TURN, Achievement.ONE_AFTER_ANOTHER, Achievement.MAIL, Achievement.PARCEL, Achievement.AUDIENCE)
        assertEquals(if (TheMail.isHere(context)) emptyList() else ofCodes, Achievement.entries - Achievements.all(context).toSet())
    }

    @Test fun oneEarnedIsToldOnceWithItsSound() {
        val heard = mutableListOf<Sound>()
        Sounds.listener = { sound, _ -> heard += sound }
        win(1)
        val menu = open(MainActivity::class.java)
        assertTrue(waitUntil(5) { menu.banner() == name(Achievement.FIRST_DROP) })
        assertTrue(waitUntil(10) { menu.banner() == null })
        rest(1_500)
        assertNull("told once", menu.banner())
        val again = open(MainActivity::class.java)
        rest(2_500)
        assertNull("nor on the next screen", again.banner())
        assertEquals(1, heard.count { it == Sound.ACHIEVEMENT })
        Sounds.listener = null
    }

    @Test fun severalAreToldOneAfterTheOther() {
        win(5)
        val menu = open(MainActivity::class.java)
        assertTrue(waitUntil(5) { menu.banner() == name(Achievement.FIRST_DROP) })
        assertTrue(waitUntil(10) { menu.banner() == name(Achievement.HANDFUL) })
    }

    @Test fun oneEarnedInTheMiddleOfALevelIsToldThereWithoutHidingTheBar() {
        open(2).run {
            tellAll()
            repeat(100) { Achievements.mistake(context) }
            onScreen { TheShop.count(this as Screen) }
            assertTrue(waitUntil(5) { banner() == name(Achievement.MISTAKES) })
            rest(500)
            onScreen {
                val area = Rect().also { findViewById<View>(R.id.banner).getGlobalVisibleRect(it) }
                for (id in listOf(R.id.bar, R.id.number, R.id.controls)) {
                    assertFalse(resources.getResourceEntryName(id), Rect.intersects(area, Rect().also { findViewById<View>(id).getGlobalVisibleRect(it) }))
                }
                assertFalse("touches go through", findViewById<View>(R.id.banner).isClickable)
            }
        }
    }

    /** Whatever the place of their bar. */
    @Test fun theBannerNeverHidesTheBarOfALevel() {
        val seen = mutableListOf<String>()
        for (level in LEVELS.filterIndexed { index, _ -> index % 4 == 0 }) {
            val screen = open(level.id)
            context.getSharedPreferences("achievements", 0).edit().clear().commit()
            Achievements.earn(context, Achievement.HIGH_WIRE)
            Achievement.entries.filter { it != Achievement.HIGH_WIRE }.forEach { Trophies.tell(context, it) }
            onScreen { TheShop.count(screen as Screen) }
            if (!waitUntil(3) { screen.banner() != null }) continue
            rest(100)
            onScreen {
                val area = Rect().also { screen.findViewById<View>(R.id.banner)?.getGlobalVisibleRect(it) }
                val bar = Rect().also { screen.findViewById<View>(R.id.bar).getGlobalVisibleRect(it) }
                if (Rect.intersects(area, bar)) seen += "${level.simpleName}: $area over $bar"
            }
        }
        assertEquals(emptyList<String>(), seen)
    }

    @Test fun whatWasEarnedStaysSoEvenWithoutItsLevels() {
        win(10)
        tellAll()
        context.deleteFile("done")
        assertEquals(3, Trophies.countEarned(context))
        assertTrue(said().of(Achievement.RISING).endsWith(context.getString(R.string.achievement_earned)))
    }

    @Test fun theListTellsHowFarEachIs() {
        win(7)
        tellAll()
        Achievements.mistake(context)
        val said = said()
        assertEquals(Achievements.all(context).size, said.size)
        val earned = context.getString(R.string.achievement_earned)
        assertEquals("${name(Achievement.HANDFUL)}\n${Trophies.text(context, Achievement.HANDFUL)}\n$earned", said.of(Achievement.HANDFUL))
        assertTrue(said.of(Achievement.RISING).endsWith("7/10"))
        assertTrue(said.of(Achievement.HALF).endsWith("7/50"))
        assertTrue(said.of(Achievement.MISTAKES).endsWith("1/100"))
        assertEquals("no progress for what is done at once", "${name(Achievement.NO_NET)}\n${Trophies.text(context, Achievement.NO_NET)}", said.of(Achievement.NO_NET))
        assertEquals(context.getString(R.string.achievements_title, 2, Achievements.all(context).size), shown()!!.let { list -> onScreen { list.findViewById<TextView>(R.id.achievements_title).text.toString() } })
    }

    @Test fun theSecretOnesShowOnlyOnceEarned() {
        val secrets = listOf(Achievement.OWN_TRAP, Achievement.CLOSE_CALL, Achievement.COOL_HEAD, Achievement.STEADY_HAND, Achievement.PURR, Achievement.GOOD_COMPANY)
        assertEquals(secrets, Achievement.entries.filter { Trophies.isSecret(context, it) })
        val secret = context.getString(R.string.achievement_secret)
        said().let { said -> secrets.forEach { assertEquals(secret, said.of(it)) } }
        Achievements.earn(context, Achievement.PURR)
        val said = said()
        assertTrue(name(Achievement.PURR) in said.of(Achievement.PURR))
        assertTrue(Trophies.text(context, Achievement.PURR) in said.of(Achievement.PURR))
        (secrets - Achievement.PURR).forEach { assertEquals(secret, said.of(it)) }
    }

    @Test fun theCardsLeadToTheListAndTheListBack() {
        for (screen in listOf(MainActivity::class.java, TheEnd::class.java)) {
            open(screen).run { onScreen { findViewById<View>(R.id.achievements_card).performClick() } }
            assertTrue(waitUntil(5) { shown() is AchievementList })
            rest(500)
            shown()!!.run { onScreen { (this as AchievementList).leave(View(this)) } }
            assertTrue(waitUntil(5) { shown()?.javaClass == screen })
        }
    }

    @Test fun theListScrollsFromAFingerOnARow() {
        for (look in Look.entries) {
            Look.choose(context, look)
            open(AchievementList::class.java).run {
                rest(500)
                val row = onScreen { Rect().also { findViewById<ViewGroup>(R.id.trophies).getChildAt(2).getGlobalVisibleRect(it) } }
                swipe(row.exactCenterX() to row.exactCenterY(), row.exactCenterX() to 5f)
                rest(800)
                assertTrue("$look", onScreen { findViewById<View>(R.id.achievement_list).scrollY } > 0)
                onScreen { findViewById<View>(R.id.achievement_list).scrollTo(0, 100_000) }
                rest(200)
                assertTrue("the last one can be seen", onScreen { findViewById<ViewGroup>(R.id.trophies).run { getChildAt(childCount - 1) }.getGlobalVisibleRect(Rect()) })
            }
        }
    }

    @Test fun nothingAsksToConnect() {
        open(2)
        context.getSharedPreferences("achievements", 0).edit().clear().commit()
        assertFalse(TheShop.hasAnOffer(context))
        val level = open(Intent(context, LEVELS[2])) as Level
        rest(1_500)
        assertFalse(onScreen { level.findViewById<View>(R.id.question).isShown })
    }
}
