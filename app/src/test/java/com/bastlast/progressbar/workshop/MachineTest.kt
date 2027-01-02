package com.bastlast.progressbar.workshop

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.roundToInt
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

private const val FRAME = 1 / 60.0

/** What makes the levels of players live: the same tests as WorkshopTests.swift. */
class MachineTest {
    private fun machine(vararg rules: Rule, kinds: List<Thing.Kind> = listOf(Thing.Kind.BAR, Thing.Kind.BUTTON)): Machine {
        val recipe = kinds.fold(Recipe(), Recipe::plus).copy(rules = rules.toList())
        assertTrue(recipe.isSound)
        return Machine(recipe, 800.0, 400.0)
    }

    private fun Machine.wait(seconds: Double) = repeat((seconds * 60).roundToInt()) { tick(FRAME) }

    private fun Machine.value(id: Int) = states.getValue(id).value

    private fun Machine.does(kind: When.Kind, thing: Int? = null) {
        post(kind, thing)
        tick(FRAME)
    }

    private fun on(kind: When.Kind, thing: Int? = null, other: Int? = null, amount: Int = 0) = When(kind, thing, other, amount)
    private fun add(amount: Int, after: Int = 0) = Step(Step.Kind.ADD, 1, amount = amount, after = after)
    private val win = Step(Step.Kind.WIN)
    private fun rule(on: When, vararg then: Step) = Rule(on, then = then.toList())

    @Test fun theFirstLevelIsWonInTenPresses() {
        val machine = Machine(Recipe.first(), 800.0, 400.0)
        for (press in 1..10) {
            assertFalse(machine.isWon)
            machine.does(When.Kind.PRESS, 2)
            assertEquals(press * 10.0, machine.value(1), 0.0)
        }
        // The rule that wins comes after the one that fills
        assertTrue(machine.isWon)
        assertEquals("the bar is what won", 1, machine.winner)
    }

    @Test fun whatLastsIsDoneOnceOrAllAlong() {
        val rule = rule(on(When.Kind.TILT_LEFT), add(10))
        val tilted = doubleArrayOf(0.5, 0.0, 0.8)
        val once = machine(rule)
        once.world.up = tilted
        once.wait(2.0)
        assertEquals(10.0, once.value(1), 0.0)
        once.world.up = doubleArrayOf(0.0, 0.0, 1.0)
        once.wait(0.1)
        once.world.up = tilted
        once.wait(0.1)
        assertEquals(20.0, once.value(1), 0.0)
        val along = machine(rule.copy(goesOn = true))
        along.world.up = tilted
        along.wait(2.0)
        assertEquals(20.0, along.value(1), 0.01)
    }

    @Test fun conditionsAndTheirContrary() {
        val machine = machine(
            rule(on(When.Kind.TAP), win).copy(ifs = listOf(Condition(on(When.Kind.VISIBLE, 2), isNot = true))),
            rule(on(When.Kind.TAP), Step(Step.Kind.HIDE, 2))
        )
        machine.does(When.Kind.TAP)
        assertFalse(machine.isWon)
        machine.does(When.Kind.TAP)
        assertTrue(machine.isWon)
    }

    @Test fun time() {
        val machine = machine(
            rule(on(When.Kind.EVERY, amount = 5), add(1)),
            rule(on(When.Kind.START), Step(Step.Kind.WRITE, 2, words = "bravo")).copy(wait = 1.5),
            rule(on(When.Kind.STILL, amount = 20), win)
        )
        machine.wait(1.4)
        assertEquals(2.0, machine.value(1), 0.0)
        assertEquals("ok", machine.states.getValue(2).words)
        machine.wait(0.2)
        assertEquals("bravo", machine.states.getValue(2).words)
        machine.world.still = 2.0
        machine.tick(FRAME)
        assertTrue(machine.isWon)
    }

    @Test fun thingsMoveMeetAndStayOnTheScreen() {
        val machine = machine(
            rule(on(When.Kind.TAP), Step(Step.Kind.LEFT, 1, amount = 9000)),
            rule(on(When.Kind.SWIPE_RIGHT), Step(Step.Kind.GO_TO, 1, 2)),
            rule(on(When.Kind.TOUCHING, 1, 2), win),
            kinds = listOf(Thing.Kind.DISC, Thing.Kind.SIGN)
        )
        machine.post(When.Kind.TAP)
        machine.move(1, Spot(100.0, 100.0))
        machine.tick(FRAME)
        assertEquals(0.0, machine.states.getValue(1).x, 0.0)
        assertFalse(machine.isWon)
        machine.does(When.Kind.SWIPE_RIGHT)
        assertTrue(machine.isWon)
    }

    /** Two rules on one button: on, then off. */
    @Test fun aButtonCanSwitchOnAndOff() {
        fun shown(isNot: Boolean) = listOf(Condition(on(When.Kind.VISIBLE, 1), isNot))
        val machine = machine(
            rule(on(When.Kind.PRESS, 2), Step(Step.Kind.SHOW, 1)).copy(ifs = shown(isNot = true)),
            rule(on(When.Kind.PRESS, 2), Step(Step.Kind.HIDE, 1)).copy(ifs = shown(isNot = false))
        )
        for (isHidden in listOf(true, false, true, false)) {
            machine.does(When.Kind.PRESS, 2)
            assertEquals(isHidden, machine.states.getValue(1).isHidden)
        }
    }

    /** Whichever of the two comes last. */
    @Test fun aConditionMayComeAfter() {
        val machine = machine(rule(on(When.Kind.FACE_DOWN), win).copy(ifs = listOf(Condition(on(When.Kind.PLUGGED)))))
        machine.world.up = doubleArrayOf(0.0, 0.0, -1.0)
        machine.wait(0.5)
        assertFalse(machine.isWon)
        machine.world.isPlugged = true
        machine.tick(FRAME)
        assertTrue(machine.isWon)
    }

    @Test fun startingOverStartsTimeOver() {
        val machine = machine(rule(on(When.Kind.AFTER, amount = 10), add(50), Step(Step.Kind.RESET)), rule(on(When.Kind.START), add(7)))
        machine.wait(0.5)
        assertEquals(7.0, machine.value(1), 0.0)
        machine.wait(2.2)
        assertEquals(7.0, machine.value(1), 0.0)
        assertEquals(0.0, machine.value(2), 0.0)
    }

    @Test fun aBarMeasuresWhereSomethingIs() {
        val machine = machine(rule(on(When.Kind.AFTER), Step(Step.Kind.MEASURE, 1, 2)).copy(goesOn = true))
        // The bar is 560 wide, in the middle of 800
        machine.move(2, Spot(120.0 + 140, 300.0))
        machine.tick(FRAME)
        assertEquals(25.0, machine.value(1), 0.1)
    }

    /** What was just set is no longer what it was. */
    @Test fun aCountPutBackWasNotJustFull() {
        val machine = machine(
            rule(on(When.Kind.PRESS, 2), Step(Step.Kind.SET, 1), Step(Step.Kind.SHOW, 3)),
            rule(on(When.Kind.AT_LEAST, 1, amount = 50), win).copy(ifs = listOf(Condition(on(When.Kind.VISIBLE, 3)))),
            rule(on(When.Kind.START), Step(Step.Kind.SET, 1, amount = 60), Step(Step.Kind.HIDE, 3)),
            kinds = listOf(Thing.Kind.BAR, Thing.Kind.BUTTON, Thing.Kind.DISC)
        )
        machine.tick(FRAME)
        machine.post(When.Kind.PRESS, 2)
        machine.wait(0.2)
        assertFalse(machine.isWon)
    }

    @Test fun thingsGoTogetherChaseAndRoll() {
        val machine = machine(
            rule(on(When.Kind.AFTER), Step(Step.Kind.STICK, 2, 1), Step(Step.Kind.TOWARD, 3, 1, 100), Step(Step.Kind.SLIDE, 4, amount = 800)).copy(goesOn = true),
            kinds = listOf(Thing.Kind.DISC, Thing.Kind.SIGN, Thing.Kind.BOX, Thing.Kind.DISC)
        )
        val gap = machine.recipe.things[1].x - machine.recipe.things[0].x
        val start = machine.states.getValue(4).x
        machine.move(1, Spot(200.0, 100.0))
        machine.world.up = doubleArrayOf(-0.4, 0.0, 0.9)
        machine.wait(0.5)
        assertEquals(250.0 + gap, machine.states.getValue(2).x, 0.1)
        assertTrue(machine.states.getValue(4).x > start)
        machine.wait(9.0)
        assertEquals(250.0, machine.states.getValue(3).x, 0.5)
        assertTrue(machine.states.getValue(4).x <= 1000)
    }

    @Test fun sensorsAreReadAsNumbers() {
        val machine = machine(
            rule(on(When.Kind.AFTER), Step(Step.Kind.READ_LIGHT, 1), Step(Step.Kind.READ_TILT, 2), Step(Step.Kind.READ_NORTH, 3), Step(Step.Kind.READ_TURN, 4)).copy(goesOn = true),
            kinds = listOf(Thing.Kind.BAR, Thing.Kind.NUMBER, Thing.Kind.NUMBER, Thing.Kind.NUMBER)
        )
        machine.world.run {
            brightness = 0.3
            up = doubleArrayOf(-0.5, 0.0, 0.87)
            heading = 350.0
            turned = 45.0
        }
        machine.wait(2 * FRAME)
        assertEquals(listOf(30, 30, 10, 45), (1..4).map { machine.value(it).roundToInt() })
    }

    @Test fun aRuleMayWaitForItsThirdTimeOrServeOnce() {
        val press = on(When.Kind.PRESS, 2)
        val machine = machine(rule(press, add(10)).copy(nth = 3), rule(press, add(1)).copy(isSingle = true))
        repeat(7) { machine.does(When.Kind.PRESS, 2) }
        assertEquals(21.0, machine.value(1), 0.0)
    }

    @Test fun stepsMayFollowEachOther() {
        val machine = machine(rule(on(When.Kind.TAP), add(10), add(20, after = 10)))
        machine.post(When.Kind.TAP)
        machine.wait(0.5)
        assertEquals(10.0, machine.value(1), 0.0)
        machine.wait(0.6)
        assertEquals(30.0, machine.value(1), 0.0)
    }

    @Test fun whatGoesAboutComesBack() {
        val machine = Machine(Recipe().plus(Thing.Kind.DISC).change(1) { it.copy(roam = Thing.Roam.ACROSS, y = 500) }, 800.0, 400.0)
        machine.wait(1.0)
        assertTrue(machine.states.getValue(1).x > 650)
        machine.wait(2.0)
        assertTrue(machine.states.getValue(1).x < 350)
        machine.wait(1.0)
        assertEquals(500.0, machine.states.getValue(1).x, 6.0)
        assertEquals(500.0, machine.states.getValue(1).y, 0.0)
    }

    /** However far it is asked to go, it stays in sight, round its place. */
    @Test fun whatGoesRoundStaysOnTheScreen() {
        for ((roam, y) in listOf(Thing.Roam.ROUND to 700, Thing.Roam.ROUND to 300, Thing.Roam.UP_AND_DOWN to 850, Thing.Roam.ACROSS to 500)) {
            val machine = Machine(Recipe().plus(Thing.Kind.SIGN).change(1) { it.copy(roam = roam, pace = 500, y = y) }, 800.0, 400.0)
            var sum = 0.0
            repeat(240) {
                machine.tick(FRAME)
                sum += machine.states.getValue(1).y
                val frame = machine.frame(1)
                assertTrue("$roam $y", frame.left >= -2 && frame.right <= 802 && frame.top >= -2 && frame.bottom <= 402)
            }
            assertEquals("$roam", y.toDouble(), sum / 240, 15.0)
        }
    }

    @Test fun touchingElsewhere() {
        val machine = machine(rule(on(When.Kind.ELSEWHERE, 2), win), kinds = listOf(Thing.Kind.BAR, Thing.Kind.BUTTON, Thing.Kind.DISC))
        machine.does(When.Kind.TAP, 2)
        assertFalse(machine.isWon)
        // Another thing, as well as nothing at all
        machine.does(When.Kind.TAP, 3)
        assertTrue(machine.isWon)
    }

    @Test fun chance() {
        val machine = machine(rule(on(When.Kind.PRESS, 2), add(1)).copy(nth = 3, isLucky = true), kinds = listOf(Thing.Kind.NUMBER, Thing.Kind.BUTTON))
        repeat(900) { machine.does(When.Kind.PRESS, 2) }
        assertTrue("${machine.value(1)}", machine.value(1).toInt() in 200..400)
    }

    /** Nothing new hides what is there, nor is hidden by it. */
    @Test fun whatIsAddedFindsItsPlace() {
        val recipe = listOf(Thing.Kind.NUMBER, Thing.Kind.BUTTON, Thing.Kind.BOX, Thing.Kind.SIGN, Thing.Kind.DISC).fold(Recipe.first(), Recipe::plus)
        val machine = Machine(recipe, 867.0, 400.0)
        val frames = recipe.things.map { machine.frame(it.id) }
        frames.forEachIndexed { index, one ->
            for (other in frames.drop(index + 1)) assertFalse(abs(one.x - other.x) < (one.w + other.w) / 2 && abs(one.y - other.y) < (one.h + other.h) / 2)
        }
    }

    @Test fun otherwise() {
        val isFull = listOf(Condition(on(When.Kind.AT_LEAST, 1, amount = 50)))
        val machine = machine(
            rule(on(When.Kind.PRESS, 2), win).copy(ifs = isFull, orElse = listOf(add(30))),
            rule(on(When.Kind.FACE_DOWN), win).copy(ifs = isFull, orElse = listOf(Step(Step.Kind.HIDE, 2)))
        )
        machine.world.up = doubleArrayOf(0.0, 0.0, -1.0)
        machine.wait(0.2)
        assertTrue(machine.states.getValue(2).isHidden)
        machine.world.up = doubleArrayOf(0.0, 0.0, 1.0)
        repeat(2) { machine.does(When.Kind.PRESS, 2) }
        assertEquals(60.0, machine.value(1), 0.0)
        assertFalse(machine.isWon)
        machine.does(When.Kind.PRESS, 2)
        assertTrue(machine.isWon)
    }

    @Test fun startingOverPutsEverythingBack() {
        val machine = machine(
            rule(on(When.Kind.PRESS, 2), add(40), Step(Step.Kind.HIDE, 2)),
            rule(on(When.Kind.SHAKE), Step(Step.Kind.RESET))
        )
        machine.does(When.Kind.PRESS, 2)
        assertTrue(machine.states.getValue(2).isHidden)
        machine.does(When.Kind.SHAKE)
        assertEquals(0.0, machine.value(1), 0.0)
        assertFalse(machine.states.getValue(2).isHidden)
    }

    /** Rules that feed each other must neither hang nor pile up. */
    @Test fun rulesThatChaseEachOther() {
        val machine = machine(
            rule(on(When.Kind.EVERY), Step(Step.Kind.SET, 1, amount = 100)).copy(wait = 60.0),
            rule(on(When.Kind.AT_LEAST, 1, amount = 100), Step(Step.Kind.SET, 1)),
            rule(on(When.Kind.AT_MOST, 1), Step(Step.Kind.SET, 1, amount = 100))
        )
        machine.wait(90.0)
        assertFalse(machine.isWon)
    }

    @Test fun whatIsTurnedTouchesAsItLooks() {
        for ((turn, touches) in listOf(0 to false, 90 to true, 30 to false)) {
            val recipe = Recipe().plus(Thing.Kind.BAR).plus(Thing.Kind.DISC).change(1) { it.copy(turn = turn, y = 500) }.change(2) { it.copy(x = 500, y = 950) }
                .copy(rules = listOf(rule(on(When.Kind.TOUCHING, 1, 2), win)))
            val machine = Machine(recipe, 800.0, 400.0)
            machine.tick(FRAME)
            assertEquals("$turn", touches, machine.isWon)
        }
    }

    /** What an iPhone cannot feel, which is written the same there. */
    @Test fun onlyAndroidFeelsThese() {
        val set: Map<When.Kind, Machine.World.() -> Unit> = mapOf(When.Kind.AIRPLANE to { isFlying = true }, When.Kind.LAMP to { isLit = true }, When.Kind.NIGHT to { isNight = true }, When.Kind.NEAR to { isNear = true })
        assertEquals(When.ONLY_ANDROID, set.keys)
        for ((kind, change) in set) {
            val machine = machine(rule(on(kind), win))
            machine.wait(0.5)
            assertFalse(machine.isWon)
            machine.world.change()
            machine.tick(FRAME)
            assertTrue("$kind", machine.isWon)
        }
    }

    @Test fun aCharacterFeelsAndIsAsked() {
        val asleep = Thing.Mood.ASLEEP
        val machine = machine(
            rule(on(When.Kind.TAP), win).copy(ifs = listOf(Condition(When(When.Kind.MOOD, 2, mood = asleep), isNot = true))),
            rule(on(When.Kind.SHAKE), Step(Step.Kind.MOOD, 2, mood = asleep)),
            rule(When(When.Kind.MOOD, 2, mood = asleep), add(10)),
            rule(on(When.Kind.TURN_LEFT), Step(Step.Kind.RESET)),
            kinds = listOf(Thing.Kind.BAR, Thing.Kind.ACTOR)
        )
        fun mood() = machine.states.getValue(2).mood
        assertEquals(Thing.Mood.CALM, mood())
        machine.wait(1.0)
        repeat(2) {
            machine.post(When.Kind.SHAKE)
            machine.wait(0.5)
        }
        // Since it fell asleep, not since it was told to again; and once
        assertEquals(1.0, machine.time - machine.states.getValue(2).moodSince, 0.05)
        assertEquals(10.0, machine.value(1), 0.0)
        machine.does(When.Kind.TAP)
        assertFalse(machine.isWon)
        machine.does(When.Kind.TURN_LEFT)
        assertEquals(Thing.Mood.CALM, mood())
        machine.does(When.Kind.TAP)
        assertTrue(machine.isWon)
    }

    @Test fun aCharacterWalksTurnsAndLooks() {
        val state = Machine(Recipe().plus(Thing.Kind.ACTOR).change(1) { it.copy(w = 64, h = 64) }, 800.0, 400.0).states.getValue(1)
        var gait = Gait()
        var x = 400.0
        fun go(speed: Double, seconds: Double, looking: Spot? = null, isMirrored: Boolean = false) = repeat((seconds * 60).toInt()) {
            x += speed / 60
            gait.follow(state, Spot(x, 200.0), isMirrored, looking, 0.0, FRAME)
        }
        go(0.0, 1.0)
        assertEquals(0.0, gait.walk, 0.0)
        assertEquals(1.0, gait.facing, 0.0)
        go(-60.0, 1.0)
        assertEquals(-1.0, gait.facing, 0.0)
        // 64 points wide, told as if it were 100
        assertEquals(60 * 100 / 64.0, gait.walk, 2.0)
        // What is before it is ahead, whichever way it faces
        go(-60.0, 1.0, looking = Spot(-500.0, 200.0))
        assertTrue(gait.gaze.x > 0.9)
        // Put elsewhere, it has not walked there, nor turned
        val walked = gait.walk
        x += 300
        go(0.0, 0.5)
        assertEquals(walked, gait.walk, 0.0)
        assertEquals(-1.0, gait.facing, 0.0)
        // Drawn the other way round, it goes left without turning
        gait = Gait()
        go(-60.0, 1.0, isMirrored = true)
        assertEquals(1.0, gait.facing, 0.0)
    }

    /** Each one is whole: whoever changes nothing already has a level. */
    @Test fun theTemplatesCanBeWon() {
        val ways: Map<String, Hand.() -> Unit> = mapOf(
            "button" to { repeat(10) { play("press" to 2) } }, "cat" to { repeat(13) { play("event" to "shake") } }, "crab" to { repeat(5) { play("press" to 2) } },
            "heart" to { play("drag" to 1, "to" to listOf(790, 660)) },
            // The finger stays on it as it runs
            "mouse" to { repeat(400) { machine.world.over = setOf(1); pass(FRAME) } },
            "mule" to { play("hold" to 2); play("wait" to 4) }, "snail" to { pass(9.0) }, "bear" to { repeat(4) { play("press" to 2) } },
            "penguins" to {
                // Steered as a hand would: towards the other one, and not too fast
                repeat(600) {
                    val goal = machine.states.getValue(1)
                    val one = machine.states.getValue(2)
                    fun steer(from: Double, to: Double, speed: Double) = ((to - from) * 0.002 - speed * 0.003).coerceIn(-0.5, 0.5)
                    machine.world.up = doubleArrayOf(-steer(one.x, goal.x, one.vx), steer(one.y, goal.y, one.vy), 0.85)
                    pass(FRAME)
                }
            },
            "fox" to { play("wait" to 3, "up" to listOf(0, 0, -1)) }, "mole" to { play("press" to 1); play("brightness" to 0.1); play("press" to 1) }
        )
        // The obvious wrong way
        val wrong: Map<String, Hand.() -> Unit> = mapOf(
            "cat" to { pass(20.0) }, "mouse" to { pass(20.0) }, "mule" to { repeat(2) { play("hold" to 2); play("wait" to 2); play("release" to 2) } },
            "snail" to { repeat(10) { pass(3.0); play("press" to 1) } }, "bear" to { repeat(8) { play("press" to 2); play("press" to 3) } },
            "fox" to { pass(20.0) }, "mole" to { repeat(20) { play("press" to 1) } }
        )
        for ((name, recipe) in Templates.ALL) {
            assertTrue(name, recipe.isSound)
            val way = ways[name] ?: run { assertEquals("empty", name); null } ?: continue
            val hand = Hand(recipe, 867.0, 400.0)
            assertFalse(name, hand.machine.isWon)
            hand.way()
            // Its joy is seen first
            hand.pass(1.0)
            assertTrue("$name ${hand.values}", hand.machine.isWon)
            val other = Hand(recipe, 867.0, 400.0)
            wrong[name]?.invoke(other)
            assertFalse(name, other.machine.isWon)
        }
    }
}

/** Fingers and movements, as the screen tells of them. */
class PlayTest {
    private fun play(recipe: Recipe) = Play(recipe, 867.0, 400.0)

    private fun Play.pass(seconds: Double, gesture: (Double) -> Motion = { Motion() }) = repeat((seconds * 60).roundToInt()) { step ->
        feel(gesture(step * FRAME), FRAME)
        advance(FRAME)
    }

    private fun held(x: Double, y: Double, z: Double) = doubleArrayOf(x, y, z).let { Motion(it) }

    /** From two seconds after it began, as those of the iPhone's tests. */
    private fun gesture(name: String): (Double) -> Motion = gesture@{ time ->
        val t = time - 2
        val rest = Motion()
        if (t <= 0) return@gesture rest
        fun pushed(by: Double) = Motion(force = DoubleArray(3) { rest.up[it] * by })
        when (name) {
            "stand" -> held(-minOf(1.0, t), maxOf(0.0, 0.5 - t), 0.0)
            "shake" -> pushed(if ((t * 8).toInt() % 2 == 0) 2.5 else 0.8)
            "north" -> Motion(heading = maxOf(0.0, 150 - t * 60))
            "spin" -> Motion(spin = -2.0)
            "face" -> held(0.0, 0.0, -1.0)
            "flat" -> held(0.0, 0.0, 1.0)
            "upside" -> held(0.0, -0.95, 0.2)
            "drop" -> if (t % 0.8 < 0.12) Motion(force = doubleArrayOf(0.0, 0.1, 0.1)) else rest
            "knock" -> if (listOf(1.7, 2.1, 2.5).any { t % 6 > it && t % 6 < it + 0.03 }) Motion(force = doubleArrayOf(0.0, 0.5, 2.07)) else rest
            else -> throw AssertionError(name)
        }
    }

    @Test fun whatThePhoneFeelsReachesTheRules() {
        val gestures = mapOf(
            "shake" to When.Kind.SHAKE, "knock" to When.Kind.KNOCK, "drop" to When.Kind.DROP, "spin" to When.Kind.TURN_RIGHT, "stand" to When.Kind.ON_END,
            "face" to When.Kind.FACE_DOWN, "flat" to When.Kind.FLAT, "upside" to When.Kind.UPSIDE_DOWN, "north" to When.Kind.NORTH
        )
        for ((name, kind) in gestures) {
            val play = play(Recipe(rules = listOf(Rule(When(kind), then = listOf(Step(Step.Kind.WIN))))))
            play.pass(1.5)
            assertFalse(name, play.isOver)
            play.pass(8.0, gesture(name))
            assertTrue(name, play.isOver)
        }
    }

    @Test fun theSamplesCanBeWon() {
        val (shaken, runaway, cheese) = Samples.ALL.map(::play)
        shaken.pass(8.0, gesture("shake"))
        assertFalse(shaken.isOver)
        // The screen goes off, then on again
        shaken.comeBack(3.0)
        shaken.pass(0.2)
        assertEquals(Thing.Mood.ASLEEP, shaken.machine.states.getValue(2).mood)
        shaken.pass(1.0)
        assertTrue(shaken.isOver)

        repeat(12) {
            val middle = runaway.machine.frame(2).middle
            if (!runaway.isOver) {
                assertEquals(2, runaway.thing(middle))
                runaway.down(0, middle)
                runaway.up(0, middle)
                runaway.pass(0.1)
            }
        }
        assertTrue(runaway.isOver)

        cheese.pass(0.1)
        fun place(id: Int) = cheese.machine.frame(id).middle
        fun carry(id: Int, to: Spot) {
            val from = place(id)
            cheese.down(0, from)
            for (step in 1..20) {
                cheese.move(0, Spot(from.x + (to.x - from.x) * step / 20, from.y + (to.y - from.y) * step / 20))
                cheese.pass(FRAME)
            }
            cheese.up(0, to)
        }
        // Only the mouse can be taken along
        carry(2, Spot(100.0, 100.0))
        assertEquals(850.0, cheese.machine.states.getValue(2).x, 0.0)
        // Into the cat, which sends it home
        carry(1, place(3))
        cheese.pass(0.1)
        assertEquals(150.0, cheese.machine.states.getValue(1).x, 0.0)
        // Then past it, once it is away
        repeat(300) { if (cheese.machine.states.getValue(3).y < 800) cheese.pass(FRAME) }
        carry(1, place(2))
        cheese.pass(1.2)
        assertTrue(cheese.isOver)
    }

    /** A trap takes the thing out of the finger that holds it. */
    @Test fun aTrapTearsAwayWhatIsHeld() {
        val recipe = Templates.ALL.first { it.first == "heart" }.second.plus(Thing.Kind.DISC).change(3) { it.copy(x = 500, y = 500) }
        val play = play(recipe.copy(rules = recipe.rules + Rule(When(When.Kind.TOUCHING, 1, 3), then = listOf(Step(Step.Kind.HOME, 1)))))
        play.pass(0.2)
        play.down(0, Spot(0.2 * 867, 240.0))
        for (step in 1..40) {
            play.move(0, Spot(867 * (0.2 + 0.6 * step / 40), 240 - 80.0 * step / 40))
            play.pass(FRAME)
        }
        play.up(0, Spot(0.8 * 867, 160.0))
        play.pass(1.0)
        assertFalse(play.isOver)
        assertEquals(200.0, play.machine.states.getValue(1).x, 1.0)
    }

    private fun counts(kind: When.Kind, act: Play.() -> Unit): Int {
        val recipe = Recipe().plus(Thing.Kind.NUMBER).copy(rules = listOf(Rule(When(kind), then = listOf(Step(Step.Kind.ADD, 1, amount = 1)))))
        return play(recipe).run {
            pass(0.1)
            act()
            pass(0.1)
            machine.states.getValue(1).value.toInt()
        }
    }

    @Test fun whatFingersDoIsNamed() {
        val low = Spot(400.0, 350.0)
        fun Play.touch(from: Spot, to: Spot) {
            down(0, from)
            move(0, to)
            up(0, to)
        }
        assertEquals(1, counts(When.Kind.TAP) { touch(low, low) })
        assertEquals(1, counts(When.Kind.DOUBLE_TAP) { repeat(2) { touch(low, low); pass(0.1) } })
        assertEquals("too slow", 0, counts(When.Kind.DOUBLE_TAP) { repeat(2) { touch(low, low); pass(0.5) } })
        assertEquals(1, counts(When.Kind.SWIPE_LEFT) { touch(low, Spot(300.0, 340.0)) })
        assertEquals(1, counts(When.Kind.SWIPE_UP) { touch(low, Spot(390.0, 250.0)) })
        assertEquals("too short", 0, counts(When.Kind.SWIPE_UP) { touch(low, Spot(390.0, 330.0)) })
        fun Play.spread(to: Double) {
            down(0, Spot(350.0, 350.0))
            down(1, Spot(450.0, 350.0))
            move(1, Spot(350 + to, 350.0))
            up(1, Spot(350 + to, 350.0))
            up(0, Spot(350.0, 350.0))
        }
        assertEquals(1, counts(When.Kind.PINCH_OUT) { spread(150.0) })
        assertEquals(1, counts(When.Kind.PINCH_IN) { spread(60.0) })
    }

    /** Small as a grain, a thing is still as easy to touch; turned, it is touched where it is seen. */
    @Test fun fingersFindWhatTheySee() {
        val play = play(Recipe().plus(Thing.Kind.DISC).plus(Thing.Kind.BAR).change(1) { it.copy(x = 500, y = 500, w = 8, h = 8) }.change(2) { it.copy(x = 200, y = 500, w = 300, turn = 90) })
        assertEquals(1, play.thing(Spot(433.0 + 20, 200.0)))
        assertEquals(null, play.thing(Spot(433.0 + 24, 200.0)))
        assertEquals(2, play.thing(Spot(173.0, 340.0)))
        assertEquals(null, play.thing(Spot(300.0, 200.0)))
    }

    /** While a clue is read nothing goes on, and what is let go meanwhile is let go. */
    @Test fun aQuestionHoldsTheLevelStill() {
        val play = play(Templates.ALL.first { it.first == "mule" }.second)
        play.down(0, play.machine.frame(2).middle)
        play.pass(1.0)
        val value = play.machine.states.getValue(1).value
        play.isAsking = true
        play.pass(1.0)
        assertEquals(value, play.machine.states.getValue(1).value, 0.0)
        play.up(0, play.machine.frame(2).middle)
        play.isAsking = false
        play.pass(0.1)
        assertEquals(0.0, play.machine.states.getValue(1).value, 0.0)
    }

    @Test fun aTurnInTheHandIsNotAnotherInTheWrongDirection() {
        fun turned(spin: Double) = play(Recipe(rules = listOf(Rule(When(When.Kind.TURN_LEFT), then = listOf(Step(Step.Kind.WIN)))))).apply { pass(0.4); pass(1.0) { Motion(spin = spin) } }.isOver
        assertTrue(turned(PI / 2))
        assertFalse(turned(-PI / 2))
    }

    @Test fun whatIsLackingIsTold() {
        val recipe = Recipe.first().run { copy(rules = rules + listOf(When.Kind.NEAR, When.Kind.LAMP, When.Kind.TAP).map { Rule(When(it), then = listOf(Step(Step.Kind.BUZZ))) }) }
        assertEquals(emptySet<When.Kind>(), Play.lacks(recipe) { true })
        assertEquals(setOf(When.Kind.NEAR, When.Kind.LAMP), Play.lacks(recipe) { it == When.Kind.TAP || !recipe.uses(it) || it == When.Kind.PRESS || it == When.Kind.AT_LEAST })
        val rolling = Templates.ALL.first { it.first == "penguins" }.second
        assertEquals(setOf(When.Kind.TILT_LEFT), Play.lacks(rolling) { it !in When.OF_MOTION })
    }
}
