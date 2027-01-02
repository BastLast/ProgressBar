package com.bastlast.progressbar.workshop

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * A level made by a player: what lies on the screen, and what makes it move. Nothing in it is code, so that one
 * received from somebody else can do no more than what is written here. It is saved and shared as JSON: a name
 * written there is for ever, and the iPhone game reads the same ones (ios/ProgressBar/Workshop/Recipe.swift).
 *
 * What a later version adds within the same format is a new name, which this one does not know, or a new field. That
 * field has to be false, 0 or empty where it says nothing: a level without anything new can then be read by all, and
 * one that this version would spoil is refused, as coming from a newer one.
 */
data class Recipe(
    val format: Int = FORMAT,
    /** Words of [Words], as every text of a level. */
    val clue: String = "",
    /** The place of the level whose colour it wears. */
    val colour: Int = 1,
    /** What is behind everything, one of [DECORS]; empty for none. */
    val decor: String = "",
    val things: List<Thing> = emptyList(),
    val rules: List<Rule> = emptyList()
) {
    /** With one more thing, which is the last. */
    fun plus(kind: Thing.Kind): Recipe {
        val new = Thing.of((things.maxOfOrNull { it.id } ?: 0) + 1, kind)
        // Beside those already there, not over them, as far as there is room
        fun meets(x: Int, y: Int) = things.any { abs(it.x - x) * 760 < (it.w + new.w + 16) * 500 && abs(it.y - y) * 400 < (it.h + new.h + 16) * 500 }
        val free = if (meets(new.x, new.y)) ROWS(new.y).firstOrNull { (x, y) -> !meets(x, y) } else null
        return copy(things = things + (free?.let { (x, y) -> new.copy(x = x, y = y) } ?: new))
    }

    /** With another thing in the place of one. */
    fun change(id: Int, how: (Thing) -> Thing): Recipe = copy(things = things.map { if (it.id == id) how(it) else it })

    /** With another rule in the place of one. */
    fun changeRule(index: Int, how: (Rule) -> Rule): Recipe = copy(rules = rules.mapIndexed { place, rule -> if (place == index) how(rule) else rule })

    /** A thing taken away takes along the rules that speak of it. */
    fun without(id: Int): Recipe = copy(
        things = things.filter { it.id != id },
        rules = rules.filterNot { it.on.names(id) }.map { rule ->
            rule.copy(ifs = rule.ifs.filterNot { it.on.names(id) }, then = rule.then.filterNot { it.names(id) }, orElse = rule.orElse.filterNot { it.names(id) })
        }.filter { it.then.isNotEmpty() }
    )

    fun thing(id: Int?): Thing? = things.firstOrNull { it.id == id }

    /** Whether it can be played as it is: one that was received may say anything. */
    val isSound: Boolean
        get() {
            val ids = things.map { it.id }.toSet()
            fun knows(id: Int?, isNeeded: Boolean) = if (id == null) !isNeeded else id in ids
            fun holds(on: When) = knows(on.thing, on.kind.takesThing) && knows(on.other, on.kind.takesOther) && (on.mood != null || !on.kind.takesMood) &&
                on.amount in (if (on.kind.isInSeconds) 0..1000 else COUNTS)
            return format == FORMAT && ids.size == things.size && things.size <= MOST_THINGS && rules.size <= MOST_RULES &&
                Words.areKnown(clue) && colour in 0..1000 && (decor.isEmpty() || decor in DECORS) && ids.all { it in 1..9999 } &&
                // Text as large as the screen, forty times over, would take all the memory
                things.sumOf { it.w.coerceIn(0, 1000).toLong() * it.h.coerceIn(0, 1000) } <= MOST_ROOM &&
                things.all { thing ->
                    thing.x in 0..1000 && thing.y in 0..1000 && thing.w in 8..1000 && thing.h in 8..1000 &&
                        thing.hasKnownWords && thing.value in (if (thing.kind == Thing.Kind.BAR) 0..100 else COUNTS) && thing.turn in 0..359 && thing.pace in 0..2000
                } &&
                rules.all { rule ->
                    holds(rule.on) && rule.ifs.size <= MOST_STEPS && rule.ifs.all { it.on.kind.isState && holds(it.on) } &&
                        rule.then.size in 1..MOST_STEPS && rule.orElse.size <= MOST_STEPS && rule.wait in 0.0..60.0 && rule.nth in 1..100 &&
                        rule.steps.all {
                            knows(it.thing, it.kind.takesThing) && knows(it.other, it.kind.takesOther) && (it.mood != null || !it.kind.takesMood) && it.amount in COUNTS &&
                                Words.areKnown(it.words) && it.after in 0..600
                        }
                }
        }

    fun does(kinds: Set<Step.Kind>): Boolean = rules.any { rule -> rule.steps.any { it.kind in kinds } }

    fun does(vararg kinds: Step.Kind): Boolean = does(kinds.toSet())

    /** Whether something follows the way the phone is held. */
    val rolls: Boolean get() = does(Step.OF_MOTION)

    /** Whether anything in it asks for one of these. */
    fun uses(kinds: Set<When.Kind>): Boolean = rules.any { rule -> rule.on.kind in kinds || rule.ifs.any { it.on.kind in kinds } }

    fun uses(vararg kinds: When.Kind): Boolean = uses(kinds.toSet())

    val isWinnable: Boolean get() = does(Step.Kind.WIN)

    /** What it feels the phone with, by sort. */
    val sensors: Set<String>
        get() = setOfNotNull(
            "motion".takeIf { uses(When.OF_MOTION - setOf(When.Kind.STILL, When.Kind.NORTH)) || does(Step.OF_MOTION - Step.Kind.READ_NORTH) },
            "compass".takeIf { uses(When.Kind.NORTH) || does(Step.Kind.READ_NORTH) },
            "volume".takeIf { uses(When.Kind.VOLUME_UP, When.Kind.VOLUME_DOWN, When.Kind.LOUDEST) },
            "charger".takeIf { uses(When.Kind.PLUGGED) },
            "proximity".takeIf { uses(When.Kind.NEAR) },
            "brightness".takeIf { uses(When.Kind.BRIGHT, When.Kind.DIM) || does(Step.Kind.READ_LIGHT) },
            "dark".takeIf { uses(When.Kind.DARK) },
            "android".takeIf { uses(When.ONLY_ANDROID - When.Kind.NEAR) }
        )

    fun toJson(): Map<String, Any?> = mapOf("format" to format, "clue" to clue, "colour" to colour, "decor" to decor, "things" to things.map(Thing::toJson), "rules" to rules.map(Rule::toJson))

    companion object {
        const val FORMAT = 1
        const val MOST_THINGS = 40
        const val MOST_RULES = 60
        const val MOST_STEPS = 8
        const val MOST_ROOM = 1_500_000
        private val COUNTS = -9999..9999
        val DECORS = listOf("meadow", "sea", "street", "circus", "ice", "bedroom")

        /** Where a new thing may lie, its own height first. */
        private val ROWS = { y: Int -> listOf(y, 720, 250, 560, 880).asSequence().flatMap { row -> listOf(500, 300, 700, 150, 850).map { it to row } } }

        /** What a new level starts with: the first one of the game. */
        fun first(): Recipe = Recipe().plus(Thing.Kind.BAR).plus(Thing.Kind.BUTTON).copy(
            rules = listOf(
                Rule(When(When.Kind.PRESS, 2), then = listOf(Step(Step.Kind.ADD, 1, amount = 10))),
                Rule(When(When.Kind.AT_LEAST, 1, amount = 100), then = listOf(Step(Step.Kind.WIN)))
            )
        )

        fun of(json: Any?): Recipe = Fields(json, "format", "clue", "colour", "decor", "things", "rules").run {
            Recipe(int("format"), string("clue"), int("colour", 1), string("decor"), list("things", Thing::of), list("rules", Rule::of))
        }
    }
}

/** Something on the screen. Its centre is in thousandths of the screen, its size in points of the canvas. */
data class Thing(
    val id: Int,
    val kind: Kind,
    val x: Int = 500,
    val y: Int = 430,
    val w: Int = 560,
    val h: Int = 16,
    /** In degrees. */
    val turn: Int = 0,
    /** How full a bar is, or what a number says. */
    val value: Int = 0,
    /** What is written on it; which one it is, for a sign or a character. */
    val words: String = "",
    val tint: Tint = Tint.FILL,
    /** How a character feels at first. */
    val mood: Mood = Mood.CALM,
    val isHidden: Boolean = false,
    /** Whether the finger can take it along, and which way. */
    val loose: Loose = Loose.NO,
    val roam: Roam = Roam.NO,
    /** How fast it does, at most, in points per second; it goes as much further. */
    val pace: Int = 250,
    /** Drawn back to front. */
    val isMirrored: Boolean = false
) {
    enum class Kind : Named { BAR, NUMBER, WORDS, BUTTON, BOX, DISC, SIGN, ACTOR }

    /** How it goes about by itself. */
    enum class Roam : Named { NO, ACROSS, UP_AND_DOWN, ROUND }
    enum class Loose : Named { NO, FREE, ACROSS, UP_AND_DOWN }
    enum class Tint : Named { FILL, INK, MID, LINE, GROUND }

    /** How a character feels. */
    enum class Mood : Named { CALM, HAPPY, SURPRISED, ASLEEP }

    /** How far it goes from its place by itself, in points of the canvas: as asked, or as far as the screen lets it. */
    fun reach(width: Double, height: Double): Double {
        val asked = pace * 2 / PI * (if (roam == Roam.ROUND) 0.5 else 1.0)
        val side = min(x.toDouble(), 1000.0 - x) / 1000 * width - w / 2.0
        val tall = min(y.toDouble(), 1000.0 - y) / 1000 * height - h / 2.0
        val room = when (roam) {
            Roam.ACROSS -> side
            Roam.UP_AND_DOWN -> tall
            else -> min(side, tall)
        }
        return min(asked, max(15.0, room))
    }

    /** Whether it counts something. */
    val counts: Boolean get() = kind == Kind.BAR || kind == Kind.NUMBER

    /** Whether its height follows its width. */
    val isSquare: Boolean get() = kind == Kind.DISC || kind == Kind.SIGN || kind == Kind.ACTOR

    /** Whether it says nothing but what a level may say. */
    val hasKnownWords: Boolean
        get() = when (kind) {
            Kind.SIGN -> words in SIGNS
            Kind.ACTOR -> words in ACTORS
            else -> Words.areKnown(words)
        }

    fun toJson(): Map<String, Any?> = mapOf(
        "id" to id, "kind" to kind.key, "x" to x, "y" to y, "w" to w, "h" to h, "turn" to turn, "value" to value, "words" to words, "tint" to tint.key, "mood" to mood.key,
        "isHidden" to isHidden, "loose" to loose.key, "roam" to roam.key, "pace" to pace, "isMirrored" to isMirrored
    )

    companion object {
        /** Drawn on both games: a sign that one lacks cannot be offered by the other. */
        val SIGNS = listOf(
            "star", "heart", "bolt", "flame", "drop", "moon", "sun.max", "bell", "lock", "key", "eye", "leaf", "arrowshape.right", "music.note", "iphone", "plus",
            "pawprint", "camera", "ladybug", "hare", "tortoise", "ant", "face.smiling", "crown"
        )

        /** The characters, drawn on both games too (ActorDrawing). */
        val ACTORS = listOf("cat", "mouse", "snail", "penguin", "crab", "mole", "fox", "mule", "bear", "puppet")

        /** As it is when it is added. */
        fun of(id: Int, kind: Kind): Thing = when (kind) {
            Kind.BAR -> Thing(id, kind)
            Kind.NUMBER -> Thing(id, kind, w = 160, h = 100, y = 220, tint = Tint.INK)
            Kind.WORDS -> Thing(id, kind, w = 240, h = 32, y = 220, words = "hello", tint = Tint.INK)
            Kind.BUTTON -> Thing(id, kind, w = 150, h = 64, y = 720, words = "ok")
            Kind.BOX -> Thing(id, kind, w = 80, h = 80, y = 700)
            Kind.DISC -> Thing(id, kind, w = 64, h = 64, y = 700)
            Kind.SIGN -> Thing(id, kind, w = 64, h = 64, y = 700, words = SIGNS[0])
            Kind.ACTOR -> Thing(id, kind, w = 90, h = 90, y = 680, words = ACTORS[0])
        }

        fun of(json: Any?): Thing = Fields(json, "id", "kind", "x", "y", "w", "h", "turn", "value", "words", "tint", "mood", "isHidden", "loose", "roam", "pace", "isMirrored").run {
            val usual = of(int("id"), oneOf("kind", Kind.entries) ?: throw Json.Broken("kind"))
            usual.copy(
                x = int("x", usual.x), y = int("y", usual.y), w = int("w", usual.w), h = int("h", usual.h), turn = int("turn", 0), value = int("value", 0),
                words = string("words", usual.words), tint = oneOf("tint", Tint.entries) ?: usual.tint, mood = oneOf("mood", Mood.entries) ?: Mood.CALM, isHidden = flag("isHidden"),
                loose = oneOf("loose", Loose.entries) ?: Loose.NO, roam = oneOf("roam", Roam.entries) ?: Roam.NO, pace = int("pace", 250), isMirrored = flag("isMirrored")
            )
        }
    }
}

/** What the game notices: something that happens, or something that is so for a while. */
data class When(
    val kind: Kind,
    val thing: Int? = null,
    val other: Int? = null,
    /** A count, or tenths of a second. */
    val amount: Int = 0,
    val mood: Thing.Mood? = null
) {
    enum class Kind : Named {
        // The finger
        PRESS, RELEASE, ELSEWHERE, TAP, SWIPE_LEFT, SWIPE_RIGHT, SWIPE_UP, SWIPE_DOWN, DOUBLE_TAP, PINCH_IN, PINCH_OUT, HELD, OVER, FINGER,

        // The phone in the hand
        SHAKE, KNOCK, DROP, TURN_LEFT, TURN_RIGHT, TILT_LEFT, TILT_RIGHT, FLAT, FACE_DOWN, UPRIGHT, ON_END, UPSIDE_DOWN, NORTH,

        // Its sides and its settings
        VOLUME_UP, VOLUME_DOWN, LOUDEST, COME_BACK, PLUGGED, NEAR, BRIGHT, DIM, DARK,

        // Only an Android game can tell
        AIRPLANE, LAMP, NIGHT,

        // Time
        START, ALWAYS, EVERY, AFTER, STILL, MINUTE,

        // The screen
        AT_LEAST, AT_MOST, SAME, MORE, TOUCHING, VISIBLE, MOOD;

        /** Kept, as names are asked for over and over. */
        override val key: String = keyOf(name)

        /** Whether it lasts: only then can it be a condition, or go on and on. */
        val isState: Boolean
            get() = when (this) {
                PRESS, RELEASE, ELSEWHERE, TAP, SWIPE_LEFT, SWIPE_RIGHT, SWIPE_UP, SWIPE_DOWN, DOUBLE_TAP, PINCH_IN, PINCH_OUT, SHAKE, KNOCK, DROP,
                TURN_LEFT, TURN_RIGHT, VOLUME_UP, VOLUME_DOWN, COME_BACK, START, EVERY, MINUTE -> false
                else -> true
            }

        /** Whether it is about a finger on one thing. */
        val isTouch: Boolean get() = this == PRESS || this == RELEASE || this == ELSEWHERE || this == HELD || this == OVER
        val takesThing: Boolean get() = isTouch || needsCount || this == TOUCHING || this == VISIBLE || takesMood
        val takesOther: Boolean get() = this == TOUCHING || this == SAME || this == MORE

        /** Whether what it speaks of has to count something. */
        val needsCount: Boolean get() = this == AT_LEAST || this == AT_MOST || this == SAME || this == MORE

        /** Whether it is about a character, and how it feels. */
        val takesMood: Boolean get() = this == MOOD
        val takesAmount: Boolean get() = this == AT_LEAST || this == AT_MOST || isInSeconds
        val isInSeconds: Boolean get() = this == EVERY || this == AFTER || this == STILL

        fun suits(thing: Thing): Boolean = if (needsCount) thing.counts else !takesMood || thing.kind == Thing.Kind.ACTOR
    }

    fun names(id: Int): Boolean = thing == id || other == id

    fun toJson(): Map<String, Any?> = listOf("kind" to kind.key, "thing" to thing, "other" to other, "amount" to amount, "mood" to mood?.key).filter { it.second != null }.toMap()

    companion object {
        val GROUPS: List<Pair<String, List<Kind>>> = listOf(
            "finger" to listOf(
                Kind.PRESS, Kind.HELD, Kind.RELEASE, Kind.ELSEWHERE, Kind.OVER, Kind.FINGER, Kind.TAP, Kind.DOUBLE_TAP,
                Kind.SWIPE_LEFT, Kind.SWIPE_RIGHT, Kind.SWIPE_UP, Kind.SWIPE_DOWN, Kind.PINCH_OUT, Kind.PINCH_IN
            ),
            "hand" to listOf(
                Kind.SHAKE, Kind.KNOCK, Kind.DROP, Kind.TURN_LEFT, Kind.TURN_RIGHT, Kind.TILT_LEFT, Kind.TILT_RIGHT, Kind.FLAT, Kind.FACE_DOWN,
                Kind.UPRIGHT, Kind.ON_END, Kind.UPSIDE_DOWN, Kind.NORTH
            ),
            "phone" to listOf(
                Kind.VOLUME_UP, Kind.VOLUME_DOWN, Kind.LOUDEST, Kind.PLUGGED, Kind.NEAR, Kind.BRIGHT, Kind.DIM, Kind.DARK, Kind.COME_BACK,
                Kind.AIRPLANE, Kind.LAMP, Kind.NIGHT
            ),
            "time" to listOf(Kind.START, Kind.ALWAYS, Kind.EVERY, Kind.AFTER, Kind.STILL, Kind.MINUTE),
            "screen" to listOf(Kind.AT_LEAST, Kind.AT_MOST, Kind.SAME, Kind.MORE, Kind.TOUCHING, Kind.VISIBLE),
            "actor" to listOf(Kind.MOOD)
        )

        /**
         * What only one of the two games can feel, this one: a level that needs it cannot be won on an iPhone, which
         * keeps its proximity sensor asleep while a game lies on its side.
         */
        val ONLY_ANDROID: Set<Kind> = setOf(Kind.AIRPLANE, Kind.LAMP, Kind.NIGHT, Kind.NEAR)

        /** What some phones and most tablets lack. */
        val RARE: Set<Kind> = setOf(Kind.NEAR, Kind.NORTH)
        val OF_MOTION: Set<Kind> = setOf(
            Kind.SHAKE, Kind.KNOCK, Kind.DROP, Kind.TURN_LEFT, Kind.TURN_RIGHT, Kind.TILT_LEFT, Kind.TILT_RIGHT, Kind.FLAT, Kind.FACE_DOWN,
            Kind.UPRIGHT, Kind.ON_END, Kind.UPSIDE_DOWN, Kind.NORTH, Kind.STILL
        )

        fun of(json: Any?): When = Fields(json, "kind", "thing", "other", "amount", "mood").run {
            When(oneOf("kind", Kind.entries) ?: throw Json.Broken("kind"), intOrNull("thing"), intOrNull("other"), int("amount", 0), oneOf("mood", Thing.Mood.entries))
        }
    }
}

data class Condition(val on: When, val isNot: Boolean = false) {
    fun toJson(): Map<String, Any?> = mapOf("when" to on.toJson(), "isNot" to isNot)

    companion object {
        fun of(json: Any?): Condition = Fields(json, "when", "isNot").run { Condition(When.of(get("when")), flag("isNot")) }
    }
}

/** What a rule does. While it goes on and on, its amount is for one second. */
data class Step(
    val kind: Kind,
    val thing: Int? = null,
    val other: Int? = null,
    val amount: Int = 0,
    val words: String = "",
    val tint: Thing.Tint = Thing.Tint.FILL,
    val tune: Tune = Tune.HINT,
    val mood: Thing.Mood? = null,
    /** How long after the step before, in tenths of a second. */
    val after: Int = 0
) {
    enum class Tune : Named { HINT, STEP, TOKEN, KNOCK, RING, CLICK, DROP, SLICE, PEEL, NET, PURR }

    enum class Kind : Named {
        ADD, TAKE, SET, COPY, MEASURE, RANDOM,

        // A sensor, as a number
        READ_LIGHT, READ_TILT, READ_NORTH, READ_TURN, READ_SECONDS, READ_AWAY,
        HOME, LEFT, RIGHT, UP, DOWN, GO_TO, STICK, TOWARD, FOLLOW, DRIFT, ROLL, SLIDE, LEAN, JUMP,
        TURN, TURN_TO, WIDEN, HEIGHTEN, SHOW, HIDE, TOGGLE,

        /** Not chosen yet. */
        NOTHING,
        WRITE, PAINT, MOOD, FAIL, SOUND, BUZZ, RESET, WIN;

        override val key: String = keyOf(name)

        val takesThing: Boolean get() = this != NOTHING && this != FAIL && this != SOUND && this != BUZZ && this != RESET && this != WIN
        val takesOther: Boolean get() = this == GO_TO || this == STICK || this == TOWARD || this == COPY || this == MEASURE || this == TURN_TO

        /** What reads better after the thing: "the button goes onto the bar". */
        val comesAfter: Boolean get() = takesOther
        val needsCount: Boolean get() = this == ADD || this == TAKE || this == SET || this == COPY || this == MEASURE || this == RANDOM || isReading

        val takesMood: Boolean get() = this == MOOD

        /** What the other one has to be able to say. */
        val otherCounts: Boolean get() = this == COPY || this == TURN_TO
        val isReading: Boolean get() = this in READ_LIGHT..READ_AWAY
        val isMove: Boolean get() = this in HOME..JUMP
        val takesAmount: Boolean
            get() = when (this) {
                ADD, TAKE, SET, RANDOM, LEFT, RIGHT, UP, DOWN, TOWARD, DRIFT, ROLL, SLIDE, LEAN, TURN, WIDEN, HEIGHTEN -> true
                else -> false
            }

        /** A character has colours of its own. */
        fun suits(thing: Thing): Boolean = if (needsCount) thing.counts else if (takesMood) thing.kind == Thing.Kind.ACTOR else this != PAINT || thing.kind != Thing.Kind.ACTOR
    }

    fun names(id: Int): Boolean = thing == id || other == id

    fun toJson(): Map<String, Any?> = listOf(
        "kind" to kind.key, "thing" to thing, "other" to other, "amount" to amount, "words" to words, "tint" to tint.key, "tune" to tune.key, "mood" to mood?.key, "after" to after
    ).filter { it.second != null }.toMap()

    companion object {
        val OF_MOTION: Set<Kind> = setOf(Kind.ROLL, Kind.SLIDE, Kind.LEAN, Kind.READ_TILT, Kind.READ_NORTH, Kind.READ_TURN)

        /** By sort, for the menus. */
        val GROUPS: List<Pair<String, List<Kind>>> = listOf(
            "count" to listOf(Kind.ADD, Kind.TAKE, Kind.SET, Kind.COPY, Kind.MEASURE, Kind.RANDOM),
            "move" to listOf(
                Kind.HOME, Kind.JUMP, Kind.LEFT, Kind.RIGHT, Kind.UP, Kind.DOWN, Kind.GO_TO, Kind.TOWARD, Kind.STICK, Kind.FOLLOW, Kind.DRIFT,
                Kind.ROLL, Kind.SLIDE, Kind.LEAN
            ),
            "look" to listOf(Kind.SHOW, Kind.HIDE, Kind.TOGGLE, Kind.WRITE, Kind.PAINT, Kind.TURN, Kind.TURN_TO, Kind.WIDEN, Kind.HEIGHTEN),
            "actor" to listOf(Kind.MOOD),
            "read" to listOf(Kind.READ_LIGHT, Kind.READ_TILT, Kind.READ_NORTH, Kind.READ_TURN, Kind.READ_SECONDS, Kind.READ_AWAY),
            "feel" to listOf(Kind.FAIL, Kind.SOUND, Kind.BUZZ)
        )

        fun of(json: Any?): Step = Fields(json, "kind", "thing", "other", "amount", "words", "tint", "tune", "mood", "after").run {
            Step(
                oneOf("kind", Kind.entries) ?: throw Json.Broken("kind"), intOrNull("thing"), intOrNull("other"), int("amount", 0), string("words"),
                oneOf("tint", Thing.Tint.entries) ?: Thing.Tint.FILL, oneOf("tune", Tune.entries) ?: Tune.HINT, oneOf("mood", Thing.Mood.entries), int("after", 0)
            )
        }
    }
}

data class Rule(
    /** What sets it off: "when" in the file, a word Kotlin keeps for itself. */
    val on: When,
    /** For what lasts: done as long as it does, rather than once when it begins. */
    val goesOn: Boolean = false,
    /** Done one time in so many, or the first time and never again. */
    val nth: Int = 1,
    val isSingle: Boolean = false,
    /** One chance in [nth], rather than one time in [nth]. */
    val isLucky: Boolean = false,
    val ifs: List<Condition> = emptyList(),
    /** In seconds. */
    val wait: Double = 0.0,
    val then: List<Step>,
    /** When it happens but one of the conditions says no. */
    val orElse: List<Step> = emptyList()
) {
    val steps: List<Step> get() = then + orElse

    fun toJson(): Map<String, Any?> = mapOf(
        "when" to on.toJson(), "goesOn" to goesOn, "nth" to nth, "isSingle" to isSingle, "isLucky" to isLucky, "ifs" to ifs.map(Condition::toJson),
        "wait" to wait, "then" to then.map(Step::toJson), "orElse" to orElse.map(Step::toJson)
    )

    companion object {
        fun of(json: Any?): Rule = Fields(json, "when", "goesOn", "nth", "isSingle", "isLucky", "ifs", "wait", "then", "orElse").run {
            Rule(
                When.of(get("when")), flag("goesOn"), int("nth", 1), flag("isSingle"), flag("isLucky"), list("ifs", Condition::of), double("wait", 0.0),
                listOrNull("then", Step::of) ?: throw Json.Broken("then"), list("orElse", Step::of)
            )
        }
    }
}
