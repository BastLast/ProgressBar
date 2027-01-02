package com.bastlast.progressbar.workshop

import android.app.Activity
import android.content.Intent
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.HorizontalScrollView
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.descendants
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.MainActivity
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Run
import com.bastlast.progressbar.paint
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test

/** The screens of the workshop, as a player goes through them. */
class WorkshopTest : WorkshopPlayer() {
    private fun hasEarned(achievement: Achievement) = Achievements.steps(context, achievement) == achievement.steps

    /** Every name the format knows is told in the language of the player, and every sign is drawn. */
    @Test fun everyNameHasItsText() {
        val keys = Words.GROUPS.dropLast(1).flatMap { it.second }.map { "word_$it" } + Words.GROUPS.map { "w_words_${it.first}" } +
            (When.Kind.entries - When.Kind.MOOD).map { "w_when_${it.key}" } + (Step.Kind.entries - Step.Kind.MOOD).map { "w_do_${it.key}" } +
            Thing.Mood.entries.flatMap { listOf("w_mood_${it.key}", "w_when_mood_${it.key}", "w_do_mood_${it.key}") } + Thing.ACTORS.map { "w_actor_$it" } + (Recipe.DECORS + "none").map { "w_decor_$it" } + Thing.Kind.entries.map { "w_${it.key}" } +
            Thing.Tint.entries.map { "w_tint_${it.key}" } + Thing.Loose.entries.map { "w_loose_${it.key}" } + Thing.Roam.entries.map { "w_roam_${it.key}" } +
            Thing.SIGNS.map { "w_sign_$it" } + When.GROUPS.map { "w_group_${it.first}" } + Step.Tune.entries.map { "w_tune_${it.key}" } + Step.GROUPS.map { "w_steps_${it.first}" } +
            When.RARE.map { "w_rare_${it.key}" } + Templates.ALL.map { "w_from_${it.first}" } + Post.Trouble.Kind.entries.map { "w_trouble_${it.key}" } + (1..7).map { "w_colour_$it" }
        assertEquals(emptyList<String>(), keys.filter { Texts.find(context, it) == null })
        for (sign in Thing.SIGNS + Thing.Kind.entries.map { it.key }) assertTrue(sign, Signs.has(sign))
        // Each of them can be chosen
        assertEquals(When.Kind.entries.toSet(), When.GROUPS.flatMap { it.second }.toSet())
        assertEquals(Step.Kind.entries.toSet() - setOf(Step.Kind.WIN, Step.Kind.RESET, Step.Kind.NOTHING), Step.GROUPS.flatMap { it.second }.toSet())
    }

    @Test fun makingIsForWhoHasFinishedARunAndPlayingForEveryone() {
        Workshop.isTried = false
        open(MainActivity::class.java).run { onScreen { findViewById<View>(R.id.workshop_card).performClick() } }
        waitFor(Workshop::class.java).run {
            assertNull(find("new_level"))
            press("example2")
        }
        waitFor(MadeLevel::class.java)
        context.getSharedPreferences("run", 0).edit().putLong("record", 5_000).commit()
        assertTrue(Run.wasFinished(context))
        assertNotNull(open(Workshop::class.java).key("new_level"))
    }

    /** From nothing to a level that is won, without ever touching anything but the screen. */
    @Test fun aLevelIsMadeTriedAndWon() {
        val won = Progress.won(context)
        open(Workshop::class.java).press("new_level")
        waitFor(TemplatesPage::class.java).press("from_empty")
        val editor = waitFor(Editor::class.java)
        editor.choose("add", words("w_bar"))
        editor.choose("add", words("w_button"))
        editor.choose("thing_rule", "${words("w_when_press")} ${words("w_button")} ${context.words("w_quote", "OK")}")
        waitFor(RulesPage::class.java).run {
            assertEquals(words("w_do_nothing"), reads("step"))
            press("try")
            asks(words("w_unfinished"))
            press("see_rules")
            choose("step", words("w_steps_count"), words("w_pick_do_add"))
            // It knows that a bar is meant
            assertEquals(words("w_bar"), reads("thing", 1))
            choose("amount", "50")
            press("try")
            asks(words("w_no_win_bar"))
            press("add_win")
        }
        waitFor(MadeLevel::class.java).run {
            repeat(2) { tap(stage.middle(2)) }
        }
        waitFor(RulesPage::class.java).run {
            asks(words("w_won"))
            press("ok")
        }
        assertTrue(kept().mine.single().isWon)
        assertTrue(hasEarned(Achievement.HOME_MADE))
        assertEquals("none of the hundred", won, Progress.won(context))
        // The way back: the level, then the workshop, where it has its tick
        shell("input keyevent BACK")
        waitFor(Editor::class.java).press("back")
        assertNotNull(waitFor(Workshop::class.java).key("mine1"))
    }

    /** Chosen by its picture, then asked to be happy; the backdrop too. */
    @Test fun aCharacterIsAddedAndFeels() {
        val (editor, draft) = edit(Recipe())
        editor.choose("add", words("w_actor") + "…")
        editor.press("pick_fox")
        assertEquals(listOf("fox"), draft.recipe.things.map { it.words })
        editor.choose("mood", words("w_mood_asleep"))
        assertEquals(Thing.Mood.ASLEEP, draft.recipe.things[0].mood)
        editor.press("actor")
        editor.press("pick_bear")
        assertEquals("bear" to Thing.Mood.ASLEEP, draft.recipe.things[0].run { words to mood })
        editor.choose("level", words("w_decor") + "…")
        editor.press("close_gallery")
        assertEquals("", draft.recipe.decor)
        editor.choose("level", words("w_decor") + "…")
        editor.press("pick_sea")
        assertEquals("sea", draft.recipe.decor)
        editor.choose("thing_rule", "${words("w_when_press")} ${words("w_actor_bear")}")
        waitFor(RulesPage::class.java).run {
            choose("step", words("w_steps_actor"), words("w_do_mood_happy"))
            assertEquals(words("w_do_mood_happy"), reads("step"))
        }
        assertEquals(Step(Step.Kind.MOOD, 1, mood = Thing.Mood.HAPPY), draft.recipe.rules.single().then.single())
    }

    /** In any look: the levels shown there have the colours of theirs, and the page has its own. */
    @Test fun theNamesOfTheTemplatesCanBeRead() {
        for (look in com.bastlast.progressbar.Look.entries) {
            com.bastlast.progressbar.Look.choose(context, look)
            val name = words("w_from_${Templates.ALL.first().first}")
            open(TemplatesPage::class.java).run {
                val (written, page) = onScreen { (window.decorView as ViewGroup).descendants.filterIsInstance<TextView>().first { it.text.toString() == name }.currentTextColor to paint(R.attr.ground) }
                assertTrue("$look", androidx.core.graphics.ColorUtils.calculateContrast(written, page) > 4)
            }
        }
        com.bastlast.progressbar.Look.choose(context, com.bastlast.progressbar.Look.COLOUR)
    }

    @Test fun leavingOnesOwnLevelGoesBackToIt() {
        val (editor, _) = edit(Recipe.first())
        editor.press("try")
        waitFor(MadeLevel::class.java).press("back")
        waitFor(Editor::class.java)
    }

    @Test fun theEditorMovesResizesAndGoesBack() {
        val (editor, draft) = edit(Recipe.first())
        editor as Editor
        val stage = editor.stage
        drag(stage.middle(2), stage.at(stage.board.width * 0.25, stage.board.height / 2))
        assertEquals(2, draft.selected)
        draft.recipe.thing(2)!!.run {
            assertEquals(250.0, x.toDouble(), 4.0)
            assertEquals(500.0, y.toDouble(), 6.0)
        }
        val before = draft.recipe.thing(2)!!
        val x = before.x / 1000.0 * stage.board.width + before.w / 2 + 6
        val y = before.y / 1000.0 * stage.board.height + before.h / 2 + 6
        drag(stage.at(x, y), stage.at(x + 25, y + 18))
        draft.recipe.thing(2)!!.run {
            assertEquals(before.x to before.y, this.x to this.y)
            assertEquals(before.w + 50.0, w.toDouble(), 4.0)
            assertEquals(before.h + 36.0, h.toDouble(), 4.0)
        }
        // Beside everything, nothing is selected
        tap(stage.at(stage.board.width * 0.9, stage.board.height * 0.9))
        assertNull(draft.selected)
        editor.press("undo")
        editor.press("undo")
        assertEquals(Recipe.first(), draft.recipe)
        assertFalse(editor.find("undo")!!.isEnabled)
    }

    /** What is dragged near the middle falls into it. */
    @Test fun theMiddleHoldsAThing() {
        val (editor, draft) = edit(Recipe.first())
        val stage = (editor as Editor).stage
        drag(stage.middle(2), stage.at(stage.board.width * 0.506, stage.board.height * 0.3))
        assertEquals(500, draft.recipe.thing(2)!!.x)
    }

    @Test fun whatIsSelectedIsChangedFromItsStrip() {
        val (editor, draft) = edit(Recipe.first())
        tap((editor as Editor).stage.middle(2))
        editor.press("words")
        editor.press("words_erase")
        editor.press("word_banana")
        editor.press("word_!")
        assertEquals("Banana!", editor.reads("words_line"))
        // The way back of Android is as good as OK
        shell("input keyevent BACK")
        assertTrue(waitUntil(5) { draft.recipe.thing(2)!!.words == "banana !" })
        editor.press("hidden")
        editor.choose("roam", words("w_roam_round"))
        editor.choose("roam", words("w_pace_large"))
        editor.choose("tint", words("w_tint_ink"))
        editor.choose("turn", "45°")
        editor.choose("loose", words("w_loose_across"))
        editor.press("mirrored")
        draft.recipe.thing(2)!!.run {
            assertTrue(isHidden && isMirrored)
            assertEquals(listOf(Thing.Roam.ROUND, 500, Thing.Tint.INK, 45, Thing.Loose.ACROSS), listOf(roam, pace, tint, turn, loose))
        }
        editor.press("twin")
        assertEquals(draft.recipe.thing(2)!!.copy(id = 3, x = 530, y = 770), draft.recipe.thing(3))
        editor.choose("add", words("w_enemy"))
        assertEquals("sends home what can be dragged", When(When.Kind.TOUCHING, 4, 2), draft.recipe.rules.last().on)
        // The strip begins again with each thing
        assertEquals(0, editor.key("thing_rule").let { key -> onScreen { generateSequence(key.parent) { it.parent }.filterIsInstance<HorizontalScrollView>().first().scrollX } })
    }

    @Test fun aThingLeavesWithItsRulesButNotForGood() {
        val (editor, draft) = edit(Recipe.first())
        tap((editor as Editor).stage.middle(2))
        editor.press("remove")
        editor.asks(context.words("w_rules_gone", "${words("w_button")} ${context.words("w_quote", "OK")}", 1))
        assertEquals(1, draft.recipe.rules.size)
        editor.press("undo_remove")
        assertEquals(Recipe.first(), draft.recipe)
    }

    @Test fun aLevelWearsAnotherColourAndIsThrownAway() {
        val (editor, draft) = edit(Recipe.first())
        editor.choose("level", words("w_colour"), words("w_colour_3"))
        assertTrue(waitUntil(8) { shown().let { it is Editor && it != editor } })
        rest(300)
        assertEquals(3, draft.recipe.colour)
        val again = shown() as Editor
        again.choose("level", words("w_delete_level"))
        again.press("delete")
        assertTrue(waitUntil(5) { onScreen { again.isFinishing } })
        assertTrue(kept().mine.isEmpty())
    }

    @Test fun aRuleIsASentenceOfMenus() {
        val (_, draft) = edit(Recipe.first().plus(Thing.Kind.NUMBER))
        open(RulesPage::class.java).run {
            fun first() = draft.recipe.rules[0]
            choose("when", words("w_group_hand"), words("w_when_shake"))
            assertEquals(When(When.Kind.SHAKE), first().on)
            choose("add_if", words("w_if_not"), words("w_group_phone"), words("w_when_plugged"))
            assertEquals(listOf(Condition(When(When.Kind.PLUGGED), isNot = true)), first().ifs)
            choose("add_else", words("w_steps_feel"), words("w_do_sound"))
            choose("tune", words("w_tune_purr"))
            assertEquals(listOf(Step(Step.Kind.SOUND, tune = Step.Tune.PURR)), first().orElse)
            choose("often", words("w_count_times"), context.words("w_one_in", 3))
            assertEquals(3, first().nth)
            choose("delay", "0.5 s")
            choose("add_step", words("w_steps_move"), words("w_pick_do_jump"))
            assertEquals("the button, rather than the bar", 2, first().then[1].thing)
            choose("pause", "1 s")
            assertEquals(0.5 to 10, first().wait to first().then[1].after)
            choose("thing", words("w_number"), rank = 0)
            assertEquals(3, first().then[0].thing)
            // Made without leaving the sentence
            choose("thing", words("w_add"), words("w_bar"), rank = 0)
            assertEquals(4, first().then[0].thing)
            press("twin_rule")
            assertEquals(draft.recipe.rules[0], draft.recipe.rules[1])
            press("remove_rule")
            assertTrue(waitUntil(5) { draft.recipe.rules.size == 2 })
            choose("new_rule", words("w_group_time"), words("w_when_always"))
            assertTrue("all along", draft.recipe.rules.last().goesOn)
            while (onScreen { draft.canUndo }) press("undo")
            assertEquals(Recipe.first().plus(Thing.Kind.NUMBER), draft.recipe)
        }
    }

    /** What only Android can feel is offered here, and said to be so. */
    @Test fun onlyAndroidOffersThese() {
        val (_, draft) = edit(Recipe.first())
        open(RulesPage::class.java).run {
            for (kind in When.ONLY_ANDROID) {
                choose("when", words("w_group_phone"), words("w_when_${kind.key}"))
                assertEquals(kind, draft.recipe.rules[0].on.kind)
                assertTrue(onScreen { texts().any { words("w_only_android") in it } })
            }
        }
    }

    private fun Activity.texts(): List<String> = mutableListOf<String>().also { all ->
        fun read(view: View) {
            if (view is android.widget.TextView) all += view.text.toString()
            if (view is android.view.ViewGroup) for (index in 0 until view.childCount) read(view.getChildAt(index))
        }
        read(window.decorView)
    }

    @Test fun anAmountCanBeTyped() {
        val (_, draft) = edit(Recipe.first())
        open(RulesPage::class.java).run {
            choose("amount", words("w_other"))
            val field = onScreen { findViewById<EditText>(R.id.field) }
            onScreen { field.setText("nope") }
            press("ok")
            assertNotNull("still asked", question())
            onScreen { field.setText("37") }
            press("ok")
            assertEquals(37, draft.recipe.rules[0].then[0].amount)
            choose("delay", words("w_other"))
            onScreen { findViewById<EditText>(R.id.field).setText("2,5") }
            press("ok")
            assertEquals(2.5, draft.recipe.rules[0].wait, 0.0)
        }
    }

    /** With a finger, in the menus of Android. */
    @Test fun theMenusAreThoseOfAndroid() {
        // Those of every window, and not of the screen under the menu
        instrumentation.uiAutomation.run { serviceInfo = serviceInfo.apply { flags = flags or android.accessibilityservice.AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS } }
        val (editor, draft) = edit(Recipe())
        val key = editor.key("level")
        tap(onScreen { IntArray(2).also(key::getLocationOnScreen).let { it[0] + key.width / 2f to it[1] + key.height / 2f } })
        pressSeen(words("w_colour"))
        pressSeen(words("w_colour_2"))
        assertTrue(waitUntil(8) { draft.recipe.colour == 2 })
    }

    private fun pressSeen(text: String) {
        var place: Pair<Float, Float>? = null
        assertTrue("$text is seen", waitUntil(8) {
            val found = instrumentation.uiAutomation.windows.mapNotNull { it.root }.flatMap { it.findAccessibilityNodeInfosByText(text) }.firstOrNull { it.text?.toString() == text }
            // Once the menu has come to its place
            val before = place
            place = found?.let { node -> android.graphics.Rect().also(node::getBoundsInScreen).let { it.exactCenterX() to it.exactCenterY() } }
            rest(200)
            place != null && place == before
        })
        tap(place!!)
        rest(300)
    }

    @Test fun everyScreenOpensWithEveryRule() {
        fun about(kind: When.Kind) = When(kind, if (kind.takesThing) 1 else null, if (kind.takesOther) 2 else null, 5).let { if (kind.takesMood) it.copy(mood = Thing.Mood.HAPPY) else it }
        val all = Thing.Kind.entries.fold(Recipe.first(), Recipe::plus)
        val whens = all.copy(rules = When.Kind.entries.map { kind -> Rule(about(kind), ifs = if (kind.isState) listOf(Condition(about(kind), isNot = true)) else emptyList(), then = listOf(Step(Step.Kind.ADD, 1, amount = 5), Step(Step.Kind.WIN))) })
        val steps = all.copy(rules = Step.Kind.entries.map { kind -> rule(When(When.Kind.TAP), Step(kind, if (kind.takesThing) 1 else null, if (kind.takesOther) 2 else null, 5).let { if (kind.takesMood) it.copy(mood = Thing.Mood.HAPPY) else it }) })
        for (recipe in listOf(whens, steps)) {
            assertTrue(recipe.isSound)
            val (editor, draft) = edit(recipe)
            for (thing in recipe.things) {
                onScreen {
                    draft.selected = thing.id
                    (editor as Editor).stage.letGo()
                }
            }
            open(RulesPage::class.java).run {
                assertEquals(recipe.rules.size, (1..100).count { find("rule$it") != null })
                // Every menu of every sentence can be made
                onScreen {
                    fun look(view: View) {
                        view.choices?.forEach { it.inside?.size }
                        if (view is android.view.ViewGroup) for (index in 0 until view.childCount) look(view.getChildAt(index))
                    }
                    look(window.decorView)
                }
            }
        }
        // A level of everything can be opened as well
        shelf.save(Shelf.Item(listOf(whens.copy(rules = whens.rules.filter { it.on.kind != When.Kind.START }.map { it.copy(then = it.then.take(1)) })), isReceived = true, code = "AAAAAA"))
        open(MadeLevel.of(context, shelf.received.last()))
        rest(1_000)
        assertTrue(shown() is MadeLevel)
    }

    /** Who cannot drag moves a thing by its actions, which are told by the names of the things. */
    @Test fun whoCannotSeeFindsTheThings() {
        val (editor, draft) = edit(Recipe.first())
        val stage = (editor as Editor).stage
        onScreen {
            val provider = stage.accessibilityNodeProvider!!
            val node = provider.createAccessibilityNodeInfo(2)!!
            assertEquals("${words("w_button")} ${context.words("w_quote", "OK")}", node.contentDescription)
            assertTrue(words("w_do_left") in node.actionList.mapNotNull { it.label?.toString() })
            provider.performAction(2, android.view.accessibility.AccessibilityNodeInfo.ACTION_CLICK, null)
            assertEquals(2, draft.selected)
            provider.performAction(2, R.id.move_left, null)
            provider.performAction(2, R.id.make_wider, null)
        }
        assertEquals(470 to 170, draft.recipe.thing(2)!!.let { it.x to it.w })
        // Every key says what it is
        onScreen {
            fun look(view: View) {
                if (view is android.widget.Button && view.isShown) assertTrue("${view.tag}", !view.contentDescription.isNullOrEmpty() || view.text.any { it.isLetterOrDigit() })
                if (view is android.view.ViewGroup) for (index in 0 until view.childCount) look(view.getChildAt(index))
            }
            look(editor.window.decorView)
        }
    }

    // Chains

    @Test fun levelsAreChainedAndPlayedInARow() {
        for (colour in 1..3) shelf.save(Shelf.Item(listOf(instant(colour)), isWon = true))
        shelf.save(Shelf.Item(listOf(Recipe.first())))
        open(Workshop::class.java).press("new_chain")
        waitFor(ChainPage::class.java).run {
            assertFalse(find("try")!!.isEnabled)
            assertNull("only what is won", find("choice4"))
            repeat(3) { press("choice${it + 1}") }
            choose("link1", words("w_later"))
            assertEquals(listOf(2, 3, 1), kept().chains.single().recipes.map { it.colour })
            press("try")
        }
        waitFor(ChainPage::class.java).asks(context.words("w_chain_won", 3))
        assertTrue(kept().chains.single().isWon)
        assertTrue(hasEarned(Achievement.CHAIN_REACTION))
    }

    @Test fun aChainLeftHalfwayGoesOnThere() {
        val chain = Shelf.Item(listOf(instant(1), Recipe.first(), instant(3)), isChain = true)
        shelf.save(chain)
        open(Workshop::class.java).choose("chain1_more", context.getString(R.string.play))
        assertTrue(waitUntil { (shown() as? MadeLevel)?.let { it.find("rank") != null && it.reads("rank") == "2/3" } == true })
        rest(700)
        shell("input keyevent BACK")
        waitFor(Workshop::class.java)
        assertEquals(1, kept().chains.single().reached)
        assertNull("nothing is won", shown()!!.question())
    }

    @Test fun anExampleIsOpenedAsACopy() {
        open(Workshop::class.java).choose("example1_more", words("w_see_how"))
        val editor = waitFor(Editor::class.java)
        editor.asks(words("w_is_copy"))
        editor.press("ok")
        editor.choose("add", words("w_disc"))
        assertEquals(Samples.ALL, kept().received.map { it.recipes[0] })
        assertEquals(1, kept().mine.size)
    }

    @Test fun deletingIsAskedForAndListsStayWhereTheyWere() {
        repeat(14) { shelf.save(Shelf.Item(listOf(instant(it + 1)))) }
        open(Workshop::class.java).run {
            val scroll = key("mine1").let { key -> onScreen { generateSequence(key.parent) { it.parent }.filterIsInstance<ScrollView>().first() } }
            onScreen { scroll.scrollTo(0, 200) }
            choose("mine1_more", words("w_delete"))
            press("stay")
            assertEquals(14, shelf.mine.size)
            choose("mine1_more", words("w_delete"))
            press("delete")
            rest(300)
            assertEquals(13, kept().mine.size)
            assertTrue(abs(onScreen { scroll.scrollY } - 200) < 3)
        }
    }

    // Playing

    private fun play(recipe: Recipe): MadeLevel {
        shelf.save(Shelf.Item(listOf(recipe), isReceived = true, code = "AAAAAA"))
        return open(MadeLevel.of(context, shelf.received.last())) as MadeLevel
    }

    private val isWon get() = kept().received.last().isWon

    @Test fun theSamplesAreWon() {
        open(Workshop::class.java).press("example3")
        waitFor(MadeLevel::class.java).run {
            // Past the cat, once it is away
            assertTrue(waitUntil(8) { onScreen { stage.state(3)!!.y > 750 } })
            drag(stage.middle(1), stage.middle(2))
        }
        waitFor(Workshop::class.java)
        assertTrue(waitUntil(5) { kept().received[2].isWon })
        assertFalse("an example is nobody's", hasEarned(Achievement.HOME_MADE))

        shown()!!.press("example2")
        waitFor(MadeLevel::class.java).run {
            val limit = System.currentTimeMillis() + 15_000
            while (!game.isOver && System.currentTimeMillis() < limit) {
                send(android.view.MotionEvent.ACTION_DOWN, android.os.SystemClock.uptimeMillis(), stage.middle(2))
                rest(20)
                send(android.view.MotionEvent.ACTION_UP, android.os.SystemClock.uptimeMillis(), stage.middle(2))
                rest(60)
            }
        }
        waitFor(Workshop::class.java)
        assertTrue(waitUntil(5) { kept().received[1].isWon })
    }

    @Test fun theVolumeIsFelt() {
        play(Recipe(rules = listOf(rule(on(When.Kind.VOLUME_DOWN), Step(Step.Kind.WIN)))))
        instrumentation.sendKeyDownUpSync(KeyEvent.KEYCODE_VOLUME_DOWN)
        assertTrue(waitUntil(5) { isWon })
    }

    @Test fun leavingAndComingBackIsFelt() {
        play(Recipe().plus(Thing.Kind.NUMBER).copy(rules = listOf(
            rule(on(When.Kind.COME_BACK), Step(Step.Kind.READ_AWAY, 1)), rule(on(When.Kind.AT_LEAST, 1, amount = 2), Step(Step.Kind.WIN))
        ))).sleep(2_300)
        assertTrue(waitUntil(15) { isWon })
    }

    /** The screen is not made again: the level goes on, and knows. */
    @Test fun theDarkModeIsFelt() {
        shell("cmd uimode night no")
        rest(500)
        try {
            val level = play(Recipe(rules = listOf(rule(on(When.Kind.DARK), Step(Step.Kind.WIN)))))
            rest(500)
            assertFalse(isWon)
            shell("cmd uimode night yes")
            assertTrue(waitUntil(10) { onScreen { level.game.isOver } })
        } finally {
            shell("cmd uimode night no")
        }
    }

    @Test fun theAirplaneModeIsFelt() {
        play(Recipe(rules = listOf(rule(on(When.Kind.AIRPLANE), Step(Step.Kind.WIN)))))
        rest(500)
        assertFalse(isWon)
        try {
            shell("cmd connectivity airplane-mode enable")
            assertTrue(waitUntil(10) { isWon })
        } finally {
            shell("cmd connectivity airplane-mode disable")
        }
    }

    @Test fun theLampIsFelt() {
        val cameras = context.getSystemService(CameraManager::class.java)
        val camera = cameras.cameraIdList.firstOrNull { cameras.getCameraCharacteristics(it).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true }
        assumeTrue("this phone has a lamp", camera != null)
        play(Recipe(rules = listOf(rule(on(When.Kind.LAMP), Step(Step.Kind.WIN)))))
        rest(500)
        assertFalse(isWon)
        try {
            cameras.setTorchMode(camera!!, true)
            assertTrue(waitUntil(10) { isWon })
        } finally {
            cameras.setTorchMode(camera!!, false)
        }
    }

    /** Nothing is listened to once the level is left, nor while it is only behind. */
    @Test fun nothingStaysOnAfterLeaving() {
        fun listened() = read("dumpsys sensorservice").substringAfter("active connections").substringBefore("Previous Registrations").lines().count { "com.bastlast.progressbar" in it }
        val level = play(Recipe(rules = listOf(When.Kind.SHAKE, When.Kind.NEAR, When.Kind.NIGHT, When.Kind.NORTH).map { rule(on(it), Step(Step.Kind.BUZZ)) }))
        rest(500)
        assertTrue(listened() > 0)
        onScreen { level.finish() }
        rest(1_500)
        assertEquals(0, listened())
    }

    private fun read(command: String) = android.os.ParcelFileDescriptor.AutoCloseInputStream(instrumentation.uiAutomation.executeShellCommand(command)).bufferedReader().readText()

    @Test fun startingAgainPutsEverythingBack() {
        val level = play(Recipe.first().copy(clue = "press again"))
        repeat(3) { tap(level.stage.middle(2)) }
        rest(200)
        assertEquals(30.0, onScreen { level.game.machine.states.getValue(1).value }, 0.0)
        level.press("again")
        rest(200)
        assertEquals(0.0, onScreen { level.game.machine.states.getValue(1).value }, 0.0)
        // While the clue is read, the level holds its breath
        level.press("clue")
        level.asks(context.read("press again"))
        tap(level.stage.middle(2))
        assertEquals(0.0, onScreen { level.game.machine.states.getValue(1).value }, 0.0)
        level.press("ok")
        repeat(10) { tap(level.stage.middle(2)) }
        assertTrue(waitUntil(5) { isWon })
    }

    /** Opened from a place that is no more: nothing to play, and no crash. */
    @Test fun aLevelThatIsGoneGoesBack() {
        context.startActivity(Intent(context, MadeLevel::class.java).putExtra(MadeLevel.ITEM, "nothing").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
        context.startActivity(Intent(context, Editor::class.java).putExtra(DraftPage.ID, "nothing").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        rest(1_500)
        assertTrue(shown().let { it == null || it.isFinishing || it !is Page })
    }
}
