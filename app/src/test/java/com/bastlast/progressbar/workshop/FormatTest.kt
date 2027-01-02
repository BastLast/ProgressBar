package com.bastlast.progressbar.workshop

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule as Around
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** What is written, kept and sent. */
class FormatTest {
    @get:Around val folder = TemporaryFolder()
    private val file by lazy { File(folder.root, "levels.json") }

    /** As is, so that what is asked for can be told. */
    private val name = { key: String -> if (key == "w_quote") "“%s”" else key }

    @Test fun aRecipeComesBackTheSameAndStaysSmall() {
        for (recipe in Samples.ALL + Recipe.first()) {
            assertTrue(recipe.isSound)
            val text = Json.write(recipe.toJson())
            assertTrue("${text.length}", text.length < 2_500)
            assertEquals(recipe, Recipe.of(Json.read(text)))
        }
    }

    @Test fun anUnsoundRecipeIsRefused() {
        fun refused(how: (Recipe) -> Recipe) = assertFalse(how(Recipe.first()).isSound)
        refused { it.copy(clue = "call me") }
        refused { one -> one.change(2) { it.copy(words = "https://example.com") } }
        refused { one -> one.change(1) { it.copy(w = 100_000) } }
        refused { it.copy(things = it.things + it.things[0]) }
        refused { one -> one.changeRule(0) { it.copy(on = it.on.copy(thing = 9)) } }
        refused { one -> one.changeRule(0) { it.copy(on = it.on.copy(thing = null)) } }
        refused { one -> one.changeRule(0) { it.copy(then = emptyList()) } }
        refused { one -> one.changeRule(0) { it.copy(ifs = listOf(Condition(When(When.Kind.TAP)))) } }
        refused { one -> one.changeRule(0) { it.copy(wait = Double.NaN) } }
        refused { one -> one.copy(rules = List(61) { one.rules[0] }) }
        refused { it.copy(format = 2) }
        refused { one -> one.change(1) { it.copy(value = 9999) } }
        refused { it.copy(decor = "moon") }
        for (name in listOf("dragon", "hello", "")) refused { one -> one.plus(Thing.Kind.ACTOR).change(3) { it.copy(words = name) } }
        refused { one -> one.change(2) { it.copy(words = "penguin") } }
        refused { one -> one.changeRule(0) { it.copy(then = listOf(Step(Step.Kind.MOOD, 1))) } }
        refused { one -> one.changeRule(0) { it.copy(on = When(When.Kind.MOOD, 1)) } }
        refused { one -> one.changeRule(0) { it.copy(then = listOf(Step(Step.Kind.MOOD, mood = Thing.Mood.HAPPY))) } }
        refused { it.copy(clue = "hello" + " ".repeat(500)) }
        refused { one -> (0 until 20).fold(one) { recipe, _ -> recipe.plus(Thing.Kind.WORDS).let { more -> more.change(more.things.last().id) { it.copy(w = 1000, h = 1000) } } } }
    }

    /** What a stranger sends is taken as it is written, or not at all. */
    @Test fun whatIsNotOurFormatIsRefused() {
        for (text in listOf(
            "", "{", "[1,]", "{\"a\" 1}", "nope", "{'a':1}", "\"\\x\"", "01", "1 2", "[".repeat(5_000), "\"a\nb\"", "1e999"
        )) assertThrows(text.take(20), Json.Broken::class.java) { Json.read(text) }
        for (text in listOf(
            """{"things":[]}""", """{"format":"1"}""", """{"format":1,"things":{}}""", """{"format":1,"things":[{"id":1,"kind":"robot"}]}""", """{"format":1,"colour":1.5}""",
            """{"format":1,"colour":99999999999}""", """{"format":1,"rules":[{"when":{"kind":"tap"}}]}""", """{"format":1,"things":[{"id":1,"kind":"bar","isHidden":1}]}""", "[]", "3"
        )) assertThrows(text, Json.Broken::class.java) { Recipe.of(Json.read(text)) }
        assertEquals(mapOf("a" to listOf(1L, -2.5, true, null, "é\n\"\\ / \u00e9")), Json.read(" {\"a\" : [1,-2.5,true,null,\"é\\n\\\"\\\\ \\/ \\u00e9\"]} "))
        assertEquals("""{"a":[1,1.5,2],"b":"\"\\\u000a"}""", Json.write(mapOf("a" to listOf(1, 1.5, 2.0), "b" to "\"\\\n")))
    }

    /** What a later version adds: a name, or a field that says something. One that says nothing stops nobody. */
    @Test fun whatALaterVersionAddsIsNotPassedOver() {
        fun reads(json: String) = try { Recipe.of(Json.read(json)).isSound } catch (_: Json.Broken) { false }
        for (blank in listOf("null", "false", "0", "\"\"", "[]")) {
            assertTrue(blank, reads("""{"format":1,"weather":$blank,"things":[{"id":1,"kind":"bar","glow":$blank}]}"""))
        }
        for (json in listOf(
            """{"format":1,"weather":"rain"}""", """{"format":1,"things":[{"id":1,"kind":"bar","glow":3}]}""", """{"format":1,"things":[{"id":1,"kind":"bar","glow":{"a":1}}]}""",
            """{"format":1,"things":[{"id":1,"kind":"cloud"}]}""", """{"format":1,"things":[{"id":1,"kind":"actor","mood":"angry"}]}""",
            """{"format":1,"rules":[{"when":{"kind":"tap"},"then":[{"kind":"win","loud":true}]}]}""", """{"format":1,"rules":[{"when":{"kind":"tap","twice":true},"then":[{"kind":"win"}]}]}"""
        )) assertFalse(json, reads(json))
    }

    /** With all that there is of them. */
    private val company = Thing.ACTORS.fold(Recipe(colour = 4, decor = "circus")) { recipe, _ -> recipe.plus(Thing.Kind.ACTOR) }.let { recipe ->
        recipe.copy(
            things = recipe.things.mapIndexed { index, thing ->
                thing.copy(words = Thing.ACTORS[index], x = 80 + index * 90, y = 500, w = 64, h = 64, mood = Thing.Mood.entries[index % 4], isMirrored = index % 2 == 1)
            },
            rules = Thing.Mood.entries.mapIndexed { index, mood ->
                Rule(
                    When(When.Kind.MOOD, index + 1, mood = mood), ifs = listOf(Condition(When(When.Kind.MOOD, 10, mood = mood), isNot = true)), wait = 0.5,
                    then = listOf(Step(Step.Kind.MOOD, index + 1, mood = Thing.Mood.HAPPY), Step(Step.Kind.WIN, after = 8))
                )
            }
        )
    }

    private fun sorted(value: Any?): Any? = when (value) {
        is Map<*, *> -> value.entries.sortedBy { it.key.toString() }.associate { it.key to sorted(it.value) }
        is List<*> -> value.map(::sorted)
        else -> value
    }

    /**
     * Both games read and write this file the same: the iPhone one writes it (WorkshopTests). Ours are the same levels as
     * theirs, and one with every character goes from each to the other.
     */
    @Test fun levelsAreWrittenAsOnTheIPhone() {
        val written = File(ROOT, "ios/ProgressBarTests/Written.txt").readLines().filter(String::isNotEmpty)
        val all = Templates.ALL.map { it.second } + Samples.ALL + company
        assertEquals(written, all.map { Json.write(sorted(it.toJson())) })
        assertEquals(all, written.map { Recipe.of(Json.read(it)) })
        assertTrue(all.all { it.isSound })
    }

    /** A sensor counts once, even one that an iPhone keeps asleep; two movements are felt by one. */
    @Test fun sensorsAreCountedBySort() {
        fun felt(vararg kinds: When.Kind) = Recipe(rules = kinds.map { Rule(When(it), then = listOf(Step(Step.Kind.BUZZ))) }).sensors
        assertEquals(setOf("proximity"), felt(When.Kind.NEAR))
        assertEquals(setOf("motion"), felt(When.Kind.SHAKE, When.Kind.KNOCK))
        assertEquals(setOf("proximity", "android", "compass"), felt(When.Kind.NEAR, When.Kind.LAMP, When.Kind.NIGHT, When.Kind.NORTH))
    }

    @Test fun figuresStandSideBySide() {
        assertEquals("42!", Words.read("4 2 !", name))
        assertEquals("", Words.read("", name))
        assertEquals("Word_hello word_cat…", Words.read("hello cat …", name))
    }

    @Test fun theShelfKeepsAndForgets() {
        val shelf = Shelf(file)
        assertEquals(Samples.ALL.size, shelf.received.size)
        assertTrue(shelf.mine.isEmpty())
        val draft = Draft(Shelf.Item(listOf(Recipe.first())), shelf)
        draft.won()
        fun kept() = Shelf(file).mine.first()
        assertTrue(kept().isWon)
        draft.change { it.copy(colour = 3) }
        assertTrue("its colour changes nothing", kept().isWon)
        draft.undo()
        draft.change { recipe -> recipe.changeRule(0) { it.copy(wait = 1.0) } }
        assertFalse(kept().isWon)
        draft.undo()
        assertEquals(listOf(Recipe.first()), kept().recipes)
        assertFalse(draft.canUndo)
        draft.delete()
        assertTrue(Shelf(file).mine.isEmpty())
    }

    /** What this version cannot read is for the one that could. */
    @Test fun theShelfKeepsWhatItCannotRead() {
        file.writeText(
            """[{"id":"00000000-0000-0000-0000-000000000001","recipes":[{"format":1,"things":[{"id":1,"kind":"bar"}]}]},
            {"id":"00000000-0000-0000-0000-000000000002","recipes":[{"format":9}],"more":[1,2]}, "nonsense"]"""
        )
        val shelf = Shelf(file)
        // Only its bar is told, all the rest being as usual
        assertEquals(listOf(listOf(Recipe().plus(Thing.Kind.BAR))), shelf.mine.map { it.recipes })
        shelf.save(Shelf.Item(listOf(Recipe.first())))
        val after = Json.read(file.readText()) as List<*>
        assertEquals(4, after.size)
        assertTrue(after.any { (it as? Map<*, *>)?.get("more") == listOf(1L, 2L) })
        file.writeText("{")
        assertTrue(Shelf(file).items.isEmpty())
        assertEquals(1, folder.root.list()!!.count { it.startsWith("levels.json.") })
    }

    @Test fun anOldExampleIsThatOfThisVersion() {
        val shelf = Shelf(file)
        shelf.save(shelf.received[0].let { it.copy(recipes = listOf(it.recipes[0].copy(clue = "hello")), isWon = true) })
        assertEquals(Samples.ALL[0], Shelf(file).received[0].recipes[0])
        assertFalse(Shelf(file).received[0].isWon)
    }

    /** Who leaves halfway finds the chain where it was. */
    @Test fun aChainGoesOnWhereItWasLeft() {
        val chain = Shelf.Item(listOf(Recipe.first(), Samples.ALL[0]), isChain = true)
        assertFalse(chain.isAtItsEnd)
        val half = chain.won()
        assertEquals(Samples.ALL[0], half.next)
        assertFalse(half.isWon)
        assertTrue(half.isAtItsEnd)
        assertTrue(half.won().isWon)
        assertEquals(Recipe.first(), half.won().next)
    }

    @Test fun aThingLeavesWithItsRules() {
        val draft = Draft(Shelf.Item(listOf(Recipe.first())), Shelf(file))
        draft.change { it.without(2) }
        assertEquals(1, draft.recipe.rules.size)
        draft.change { it.without(1) }
        assertTrue(draft.recipe.rules.isEmpty())
        assertTrue(draft.recipe.isSound)
    }

    @Test fun thingsAreToldApart() {
        val draft = Draft(Shelf.Item(listOf(Recipe.first())), Shelf(file))
        fun told(id: Int) = draft.name(id, name)
        assertEquals("w_bar", told(1))
        assertEquals("w_button “Word_ok”", told(2))
        draft.double(draft.recipe.things[1])
        assertEquals(3, draft.selected)
        assertEquals(listOf("w_button 1", "w_button 2"), listOf(2, 3).map(::told))
        draft.add(Thing.Kind.BAR)
        assertEquals("w_bar 2", told(4))
        draft.add(Thing.Kind.NUMBER) { it.copy(words = "secret") }
        assertEquals("Word_secret", told(5))
        draft.addActor("fox")
        assertEquals("w_actor_fox", told(6))
        draft.change { it.without(6) }
        draft.change(1) { it.copy(loose = Thing.Loose.FREE) }
        draft.addEnemy()
        assertEquals("w_sign_ladybug", told(6))
        assertEquals(Rule(When(When.Kind.TOUCHING, 6, 1), then = listOf(Step(Step.Kind.HOME, 1), Step(Step.Kind.FAIL))), draft.recipe.rules.last())
    }

    // Codes

    private fun post(status: Int, body: String = "{}", seen: (Post.Request) -> Unit = {}) = Post { request ->
        seen(request)
        Post.Answer(status, body)
    }

    private fun trouble(act: () -> Unit) = assertThrows(Post.Trouble::class.java) { act() }.kind

    @Test fun codesAreReadAsTheyAreTyped() {
        assertEquals("K7QM2X", Post.read(" k7q-m2x "))
        assertEquals("K7Q-M2X", Post.write("K7QM2X"))
        // Neither too short, nor with a letter that could be another, nor the secret of the settings
        for (typed in listOf("K7QM2", "K7QM20", "K7QMIX", "", "fzbyeifea")) assertNull(typed, Post.read(typed))
    }

    @Test fun whatIsSentSaysNothingMore() {
        val item = Shelf.Item(listOf(Recipe.first().plus(Thing.Kind.NUMBER).change(3) { it.copy(words = "secret") }))
        var sent: Post.Request? = null
        assertEquals("K7QM2X", post(201, """{"code":"K7QM2X","key":"k"}""") { sent = it }.share(item).code)
        assertEquals("POST" to "/levels", sent!!.method to sent!!.path)
        assertFalse("secret" in sent!!.body!!)
        assertFalse(item.id in sent!!.body!!)
        assertEquals(Post.Trouble.Kind.OFFLINE, trouble { post(201, "<html>").share(item) })
    }

    @Test fun whatComesIsNotTrusted() {
        val sound = Json.write(Recipe.first().toJson())
        val good = post(200, """{"recipes":[$sound],"chain":false}""").fetch("K7QM2X")
        assertTrue(good.isReceived)
        assertFalse(good.isWon)
        assertEquals("K7QM2X", good.code)
        // No level at all: whoever answered is not the server
        for (body in listOf("""{"recipes":[],"chain":true}""", """{"recipes":[$sound,$sound],"chain":false}""", "<html>", """{"recipes":[$sound]}""", """{"recipes":[{"clue":"hello"}],"chain":false}""")) {
            assertEquals(body, Post.Trouble.Kind.OFFLINE, trouble { post(200, body).fetch("K7QM2X") })
        }
        // One that the server took, and that this version cannot play: of another format, or with more than it knows in the same
        for (recipe in listOf(
            """{"format":2}""", """{"format":2,"scenes":[{"things":{}}]}""", """{"format":1,"clue":"dragon"}""", """{"format":1,"decor":"moon"}""", """{"format":1,"weather":"rain"}""",
            """{"format":1,"things":[{"id":1,"kind":"actor","words":"dragon"}]}""", """{"format":1,"things":[{"id":1,"kind":"cloud"}]}""",
            """{"format":1,"rules":[{"when":{"kind":"tap"},"then":[{"kind":"fly"}]}]}"""
        )) for (body in listOf("""{"recipes":[$recipe],"chain":false}""", """{"recipes":[$sound,$recipe],"chain":true}""")) {
            assertEquals(body, Post.Trouble.Kind.NEWER, trouble { post(200, body).fetch("K7QM2X") })
        }
        val troubles = mapOf(
            404 to Post.Trouble.Kind.UNKNOWN, 410 to Post.Trouble.Kind.GONE, 429 to Post.Trouble.Kind.TOO_MANY, 400 to Post.Trouble.Kind.TOO_NEW, 503 to Post.Trouble.Kind.OFFLINE
        )
        for ((status, kind) in troubles) assertEquals(kind, trouble { post(status).fetch("K7QM2X") })
        assertEquals(Post.Trouble.Kind.OFFLINE, trouble { Post { null }.fetch("K7QM2X") })
    }

    /** One edits one's level, not a copy: only its code is no longer the right one. */
    @Test fun changingASharedLevelAsksForANewCode() {
        val item = Shelf.Item(listOf(Recipe.first()), isWon = true).shared("AAAAAA", "one")
        val shelf = Shelf(file)
        shelf.save(item)
        Draft(item, shelf).change { it.copy(rules = it.rules.reversed()) }
        var now = Shelf(file).mine[0]
        assertTrue(now.isChanged)
        assertNull(now.share)
        assertFalse(now.isWon)
        now = now.shared("BBBBBB", "two")
        assertEquals("BBBBBB", now.share?.code)
        // Both can still be taken back
        assertEquals(listOf("one", "two"), now.shares.map { it.key })
        val asked = mutableListOf<String>()
        post(410) { asked += "${it.method} ${it.path} ${it.key}" }.takeBack(now)
        assertEquals(listOf("DELETE /levels/AAAAAA one", "DELETE /levels/BBBBBB two"), asked)
        // The same content again has the same code, without its key
        assertEquals("one", now.shared("AAAAAA", null).share?.key)
    }
}
