package com.bastlast.progressbar.workshop

/** Small levels to start from: each shows one idea, whole and short enough to be read. The same as on the iPhone. */
object Templates {
    private fun make(colour: Int, vararg kinds: Thing.Kind, rules: List<Rule>, how: (Thing) -> Thing = { it }): Recipe =
        kinds.fold(Recipe(colour = colour), Recipe::plus).let { it.copy(things = it.things.map(how), rules = rules) }

    private fun rule(kind: When.Kind, thing: Int? = null, vararg then: Step, other: Int? = null, amount: Int = 0, goesOn: Boolean = false) =
        Rule(When(kind, thing, other, amount), goesOn, then = then.toList())

    private val win = Step(Step.Kind.WIN)

    /** The bar is always the first thing: full, it wins. */
    private val full = rule(When.Kind.AT_LEAST, 1, win, amount = 100)
    private val spoilt = arrayOf(Step(Step.Kind.SET, 1), Step(Step.Kind.FAIL))
    private fun add(amount: Int) = Step(Step.Kind.ADD, 1, amount = amount)

    val ALL: List<Pair<String, Recipe>> = listOf(
        "button" to Recipe.first(),
        "shake" to make(2, Thing.Kind.BAR, Thing.Kind.SIGN, rules = listOf(rule(When.Kind.SHAKE, null, add(8)), full)) { if (it.id == 2) it.copy(words = "bolt") else it },
        "hold" to make(3, Thing.Kind.BAR, Thing.Kind.BUTTON, rules = listOf(
            rule(When.Kind.HELD, 2, add(30), goesOn = true), rule(When.Kind.RELEASE, 2, *spoilt), full
        )),
        "runaway" to make(4, Thing.Kind.BAR, Thing.Kind.BUTTON, rules = listOf(rule(When.Kind.PRESS, 2, add(20), Step(Step.Kind.JUMP, 2)), full)),
        "still" to make(5, Thing.Kind.BAR, Thing.Kind.BUTTON, rules = listOf(
            rule(When.Kind.STILL, null, add(15), amount = 10, goesOn = true), rule(When.Kind.TAP, null, *spoilt), full
        )),
        "marble" to make(6, Thing.Kind.DISC, Thing.Kind.DISC, rules = listOf(
            rule(When.Kind.ALWAYS, null, Step(Step.Kind.SLIDE, 2, amount = 300), goesOn = true), rule(When.Kind.TOUCHING, 2, win, other = 1)
        )) { if (it.id == 1) it.copy(x = 800, y = 480, w = 76, h = 76, tint = Thing.Tint.LINE) else it.copy(x = 200, y = 700, w = 44, h = 44) },
        "drag" to make(7, Thing.Kind.SIGN, Thing.Kind.SIGN, rules = listOf(rule(When.Kind.TOUCHING, 1, win, other = 2))) {
            if (it.id == 1) it.copy(words = "key", x = 200, y = 600, loose = Thing.Loose.FREE) else it.copy(words = "lock", x = 800, y = 400, tint = Thing.Tint.INK)
        },
        "flip" to make(1, Thing.Kind.BAR, Thing.Kind.SIGN, rules = listOf(rule(When.Kind.FACE_DOWN, null, add(40), goesOn = true), full)) { if (it.id == 2) it.copy(words = "moon") else it },
        "count" to make(2, Thing.Kind.NUMBER, Thing.Kind.BUTTON, rules = listOf(rule(When.Kind.PRESS, 2, add(1)), rule(When.Kind.AT_LEAST, 1, win, amount = 5))),
        // The right one among two
        "trap" to make(3, Thing.Kind.BAR, Thing.Kind.BUTTON, Thing.Kind.BUTTON, rules = listOf(rule(When.Kind.PRESS, 3, add(25)), rule(When.Kind.PRESS, 2, *spoilt), full)) {
            when (it.id) {
                2 -> it.copy(x = 350, y = 720, words = "yes")
                3 -> it.copy(x = 650, y = 720, words = "no")
                else -> it
            }
        },
        "charger" to make(1, Thing.Kind.BAR, Thing.Kind.SIGN, rules = listOf(rule(When.Kind.PLUGGED, null, add(50), goesOn = true), full)) { if (it.id == 2) it.copy(words = "bolt") else it },
        "empty" to Recipe()
    )
}

/** A few levels to begin with, as if received: they show what can be made. */
object Samples {
    /** Shake to fill the bar, which leaks; then let it sleep, as level 51 taught: with the screen off. */
    private val shaken = listOf(Thing.Kind.BAR, Thing.Kind.SIGN, Thing.Kind.SIGN).fold(Recipe(colour = 2, clue = "shake then sleep"), Recipe::plus).let { it.copy(
        things = listOf(it.things[0], it.things[1].copy(words = "bolt"), it.things[2].copy(words = "moon", x = it.things[1].x, y = it.things[1].y, isHidden = true)),
        rules = listOf(
            Rule(When(When.Kind.SHAKE), then = listOf(Step(Step.Kind.ADD, 1, amount = 8))),
            Rule(When(When.Kind.AT_MOST, 1, amount = 89), goesOn = true, then = listOf(Step(Step.Kind.TAKE, 1, amount = 5))),
            Rule(When(When.Kind.AT_LEAST, 1, amount = 90), then = listOf(Step(Step.Kind.HIDE, 2), Step(Step.Kind.SHOW, 3), Step(Step.Kind.BUZZ))),
            Rule(When(When.Kind.COME_BACK), ifs = listOf(Condition(When(When.Kind.VISIBLE, 3))), then = listOf(Step(Step.Kind.WIN)))
        )
    ) }

    /** A button that runs away each time it is pressed. */
    private val runaway = Recipe(colour = 4, clue = "fast !").plus(Thing.Kind.BAR).plus(Thing.Kind.BUTTON).copy(
        rules = listOf(
            Rule(When(When.Kind.PRESS, 2), then = listOf(Step(Step.Kind.ADD, 1, amount = 20), Step(Step.Kind.JUMP, 2))),
            Rule(When(When.Kind.ALWAYS), goesOn = true, then = listOf(Step(Step.Kind.TAKE, 1, amount = 12))),
            Rule(When(When.Kind.AT_LEAST, 1, amount = 100), then = listOf(Step(Step.Kind.WIN)))
        )
    )

    /** Two discs to bring together, without a bar. */
    private val pair = Recipe(colour = 5, clue = "together").plus(Thing.Kind.SIGN).plus(Thing.Kind.SIGN).let { it.copy(
        things = listOf(
            it.things[0].copy(words = "sun.max", x = 200, y = 500, loose = Thing.Loose.FREE),
            it.things[1].copy(words = "moon", x = 800, y = 500, tint = Thing.Tint.INK)
        ),
        rules = listOf(Rule(When(When.Kind.TOUCHING, 1, 2), then = listOf(Step(Step.Kind.WIN))))
    ) }

    val ALL: List<Recipe> = listOf(shaken, runaway, pair)
}
