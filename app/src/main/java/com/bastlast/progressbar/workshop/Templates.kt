package com.bastlast.progressbar.workshop

private fun rule(kind: When.Kind, thing: Int? = null, vararg then: Step, other: Int? = null, amount: Int = 0, goesOn: Boolean = false) =
    Rule(When(kind, thing, other, amount), goesOn, then = then.toList())

private fun add(amount: Int) = Step(Step.Kind.ADD, 1, amount = amount)

private fun mood(thing: Int, mood: Thing.Mood, after: Int = 0) = Step(Step.Kind.MOOD, thing, mood = mood, after = after)

/** Who won is seen to be glad of it. */
private val win = Step(Step.Kind.WIN, after = 8)

/** What it shows, where, and how large: for what is as wide as it is high. */
private fun Thing.be(words: String, x: Int, y: Int, size: Int) = copy(words = words, x = x, y = y, w = size, h = size)

/** Two holes in the disc that is the second thing, which make a cheese of it. */
private fun Recipe.pierced(vararg holes: Int): Recipe = things[1].let { cheese ->
    change(holes[0]) { it.be("", cheese.x - 18, cheese.y - 30, 20).copy(tint = Thing.Tint.GROUND) }
        .change(holes[1]) { it.be("", cheese.x + 16, cheese.y + 42, 14).copy(tint = Thing.Tint.GROUND) }
}

private fun make(colour: Int, decor: String, vararg kinds: Thing.Kind, clue: String = "", rules: List<Rule>, how: (Thing) -> Thing): Recipe =
    kinds.fold(Recipe(colour = colour, decor = decor, clue = clue), Recipe::plus).let { it.copy(things = it.things.map(how), rules = rules) }

/** Small levels to start from: each shows one idea, whole and short enough to be read. The same as on the iPhone. */
object Templates {
    /** The bar is the first thing: full, it wins. */
    private val full = rule(When.Kind.AT_LEAST, 1, Step(Step.Kind.WIN), amount = 100)

    /** Shaken, until it wakes up. */
    private val cat = make(2, "bedroom", Thing.Kind.BAR, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.SHAKE, null, add(8)), rule(When.Kind.AT_LEAST, 1, mood(2, Thing.Mood.SURPRISED), win, amount = 100)
    )) { if (it.id == 2) it.be("cat", 500, 745, 170).copy(mood = Thing.Mood.ASLEEP) else it }

    /** To be caught five times. */
    private val crab = make(1, "sea", Thing.Kind.NUMBER, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.PRESS, 2, add(1), Step(Step.Kind.JUMP, 2)), rule(When.Kind.AT_LEAST, 1, Step(Step.Kind.WIN), amount = 5)
    )) { if (it.id == 2) it.be("crab", 500, 720, 130) else it }

    /** The finger frightens it, all the way to its cheese. */
    private val mouse = make(7, "bedroom", Thing.Kind.ACTOR, Thing.Kind.DISC, Thing.Kind.DISC, Thing.Kind.DISC, rules = listOf(
        rule(When.Kind.OVER, 1, mood(1, Thing.Mood.SURPRISED), Step(Step.Kind.TOWARD, 1, 2, amount = 200), goesOn = true),
        rule(When.Kind.TOUCHING, 1, mood(1, Thing.Mood.HAPPY), win, other = 2)
    )) { if (it.id == 1) it.be("mouse", 150, 790, 120) else if (it.id == 2) it.be("", 850, 800, 100) else it }.pierced(3, 4)

    private val heart = make(6, "circus", Thing.Kind.SIGN, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.TOUCHING, 1, Step(Step.Kind.HIDE, 1), mood(2, Thing.Mood.HAPPY), win, other = 2)
    )) { if (it.id == 1) it.be("heart", 200, 600, 90).copy(loose = Thing.Loose.FREE) else it.be("puppet", 790, 660, 220).copy(isMirrored = true) }

    /** A stubborn one: it wants a hand on it, all along. */
    private val mule = make(4, "street", Thing.Kind.BAR, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.PRESS, 2, mood(2, Thing.Mood.HAPPY)), rule(When.Kind.HELD, 2, add(30), goesOn = true),
        rule(When.Kind.RELEASE, 2, Step(Step.Kind.SET, 1), mood(2, Thing.Mood.CALM), Step(Step.Kind.FAIL)), full
    )) { if (it.id == 2) it.be("mule", 500, 735, 180) else it }

    /** It only goes on when it is left alone. */
    private val snail = make(3, "meadow", Thing.Kind.ACTOR, Thing.Kind.SIGN, rules = listOf(
        rule(When.Kind.STILL, null, Step(Step.Kind.TOWARD, 1, 2, amount = 90), amount = 10, goesOn = true),
        rule(When.Kind.TAP, null, Step(Step.Kind.HOME, 1), Step(Step.Kind.FAIL)), rule(When.Kind.TOUCHING, 1, mood(1, Thing.Mood.HAPPY), win, other = 2)
    )) { if (it.id == 1) it.be("snail", 150, 790, 120) else it.be("leaf", 850, 800, 80) }

    /** It walks in its sleep, in front of the button: the one to press, and not the other. */
    private val bear = make(6, "meadow", Thing.Kind.BAR, Thing.Kind.BUTTON, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.PRESS, 2, add(25)),
        rule(When.Kind.PRESS, 3, Step(Step.Kind.SET, 1), mood(3, Thing.Mood.SURPRISED), Step(Step.Kind.FAIL), mood(3, Thing.Mood.ASLEEP, after = 10)), full
    )) { if (it.id == 3) it.be("bear", 500, 740, 150).copy(mood = Thing.Mood.ASLEEP, roam = Thing.Roam.ACROSS, pace = 400) else it }

    private val penguins = make(2, "ice", Thing.Kind.ACTOR, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.ALWAYS, null, Step(Step.Kind.SLIDE, 2, amount = 300), goesOn = true),
        rule(When.Kind.TOUCHING, 2, mood(1, Thing.Mood.HAPPY), mood(2, Thing.Mood.HAPPY), win, other = 1)
    )) { if (it.id == 1) it.be("penguin", 800, 560, 120).copy(isMirrored = true) else it.be("penguin", 200, 780, 120) }

    /** It shows nobody how it plays. */
    private val fox = make(5, "street", Thing.Kind.BAR, Thing.Kind.ACTOR, rules = listOf(
        rule(When.Kind.FACE_DOWN, null, mood(2, Thing.Mood.HAPPY), Step(Step.Kind.SOUND)), rule(When.Kind.FACE_DOWN, null, add(40), goesOn = true), full
    )) { if (it.id == 2) it.be("fox", 500, 735, 180) else it }

    /** It runs away from who comes with too much light. */
    private val mole = make(7, "meadow", Thing.Kind.ACTOR, Thing.Kind.SIGN, rules = listOf(
        rule(When.Kind.PRESS, 1, mood(1, Thing.Mood.HAPPY), win).copy(ifs = listOf(Condition(When(When.Kind.DIM))), orElse = listOf(Step(Step.Kind.JUMP, 1)))
    )) { if (it.id == 1) it.be("mole", 500, 760, 150) else it.be("sun.max", 500, 230, 90) }

    val ALL: List<Pair<String, Recipe>> = listOf(
        "button" to Recipe.first().copy(decor = "circus"), "cat" to cat, "crab" to crab, "mouse" to mouse, "heart" to heart, "mule" to mule,
        "snail" to snail, "bear" to bear, "penguins" to penguins, "fox" to fox, "mole" to mole, "empty" to Recipe()
    )
}

/** A few levels to begin with, as if received: they show what can be made. */
object Samples {
    /** Shake to play with the cat, whose bar leaks; then let it sleep, as level 51 taught: with the screen off. */
    private val shaken = make(2, "bedroom", Thing.Kind.BAR, Thing.Kind.ACTOR, Thing.Kind.SIGN, clue = "shake then sleep", rules = listOf(
        rule(When.Kind.SHAKE, null, add(8)),
        rule(When.Kind.AT_MOST, 1, Step(Step.Kind.TAKE, 1, amount = 5), amount = 89, goesOn = true),
        rule(When.Kind.AT_LEAST, 1, mood(2, Thing.Mood.HAPPY), Step(Step.Kind.SHOW, 3), Step(Step.Kind.BUZZ), amount = 90),
        rule(When.Kind.COME_BACK, null, mood(2, Thing.Mood.ASLEEP), win).copy(ifs = listOf(Condition(When(When.Kind.VISIBLE, 3))))
    )) { if (it.id == 2) it.be("cat", 500, 745, 170) else if (it.id == 3) it.be("moon", 500, 210, 80).copy(isHidden = true) else it }

    /** A crab that runs away each time it is pressed. */
    private val runaway = make(4, "sea", Thing.Kind.BAR, Thing.Kind.ACTOR, clue = "fast !", rules = listOf(
        rule(When.Kind.PRESS, 2, add(20), Step(Step.Kind.JUMP, 2)),
        rule(When.Kind.ALWAYS, null, Step(Step.Kind.TAKE, 1, amount = 12), goesOn = true),
        rule(When.Kind.AT_LEAST, 1, Step(Step.Kind.WIN), amount = 100)
    )) { if (it.id == 2) it.be("crab", 500, 720, 130) else it }

    /** The mouse to bring to its cheese, past a cat that walks up and down. */
    private val cheese = make(5, "bedroom", Thing.Kind.ACTOR, Thing.Kind.DISC, Thing.Kind.ACTOR, Thing.Kind.DISC, Thing.Kind.DISC, clue = "patience", rules = listOf(
        rule(When.Kind.TOUCHING, 1, mood(1, Thing.Mood.HAPPY), win, other = 2),
        rule(When.Kind.TOUCHING, 3, Step(Step.Kind.HOME, 1), Step(Step.Kind.FAIL), other = 1)
    )) {
        when (it.id) {
            1 -> it.be("mouse", 150, 500, 90).copy(loose = Thing.Loose.FREE)
            2 -> it.be("", 850, 500, 100)
            3 -> it.be("cat", 500, 500, 110).copy(roam = Thing.Roam.UP_AND_DOWN, pace = 500)
            else -> it
        }
    }.pierced(4, 5)

    val ALL: List<Recipe> = listOf(shaken, runaway, cheese)
}
