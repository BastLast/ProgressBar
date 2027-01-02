package com.bastlast.progressbar.workshop

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.random.Random

/** A place, in points of the canvas. */
data class Spot(val x: Double, val y: Double) {
    fun distance(other: Spot): Double = hypot(x - other.x, y - other.y)

    operator fun minus(other: Spot) = Spot(x - other.x, y - other.y)

    operator fun plus(other: Spot) = Spot(x + other.x, y + other.y)
}

/** What a thing covers before it is turned, in points of the canvas. */
class Frame(val x: Double, val y: Double, val w: Double, val h: Double) {
    val left get() = x - w / 2
    val right get() = x + w / 2
    val top get() = y - h / 2
    val bottom get() = y + h / 2
    val middle get() = Spot(x, y)

    /** Whether a finger is on it, the small ones being as easy to touch as the others. */
    fun holds(p: Spot, least: Double = 44.0): Boolean = abs(p.x - x) < max(w, least) / 2 && abs(p.y - y) < max(h, least) / 2
}

/**
 * Makes a recipe live. It knows nothing of the screen nor of the sensors: it is told what happens, and tells what
 * everything has become. It is the same, tick for tick, as that of the iPhone (ios/ProgressBar/Workshop/Machine.swift):
 * a level won on one has to be won on the other.
 */
class Machine(val recipe: Recipe, val width: Double, val height: Double, private val random: Random = Random) {
    class State(
        /** In thousandths of the screen. */
        var x: Double,
        var y: Double,
        var value: Double,
        var words: String,
        var tint: Thing.Tint,
        var isHidden: Boolean,
        /** In degrees, and in points of the canvas. */
        var turn: Double,
        var w: Double,
        var h: Double,
        /** In points per second, for what slides. */
        var vx: Double = 0.0,
        var vy: Double = 0.0,
        /** How a character feels, and since when. */
        var mood: Thing.Mood = Thing.Mood.CALM,
        var moodSince: Double = 0.0,
        /** The one it was last sent to, which it looks at. */
        var goal: Int? = null
    )

    /** How the phone is, as long as it is so. */
    class World {
        val held = mutableSetOf<Int>()

        /** What a finger on the screen is over, wherever it came down. */
        var over = setOf<Int>()
        var finger: Spot? = null

        /** Where the sky is, along the axes of the screen, in g. */
        var up = doubleArrayOf(0.0, 0.5, 0.87)
        var heading: Double? = null

        /** Turned flat since the last tick, clockwise, in degrees. */
        var turned = 0.0
        var isPlugged = false
        var isNear = false
        var isDark = false
        var isLoudest = false
        var isFlying = false
        var isLit = false
        var isNight = false
        var seconds = 0

        /** How long the player was last away, in seconds. */
        var away = 0.0
        var brightness = 0.5

        /** Since the last touch or movement, in seconds. */
        var still = 0.0
    }

    data class Effect(val kind: Kind, val tune: Step.Tune? = null) {
        enum class Kind { FAIL, SOUND, BUZZ }
    }

    private class Event(val kind: When.Kind, val thing: Int?)

    private class Later(val at: Double, val steps: List<Step>)

    private class Range(var low: Double, var high: Double)

    val world = World()
    private val things = recipe.things.associateBy { it.id }
    private val now = LinkedHashMap<Int, State>()
    val states: Map<Int, State> get() = now
    var time = 0.0
        private set
    var isWon = false
        private set

    /** Where the win comes from: what the rule that gave it is about. */
    var winner: Int? = null
        private set

    /** What is to be heard and felt, for who shows the level to take. */
    val effects = mutableListOf<Effect>()
    private val lastEffects = mutableMapOf<Effect, Double>()

    private var events = mutableListOf<Event>()
    private val was = BooleanArray(recipe.rules.size)
    private val clocks = DoubleArray(recipe.rules.size)

    /** Whether the trigger alone was so, for what is to be done otherwise; how many times each rule was due. */
    private val wasBare = BooleanArray(recipe.rules.size)
    private val counts = IntArray(recipe.rules.size)
    private var later = mutableListOf<Later>()

    /** When the level opened, or was last started over. */
    private var began: Double? = null

    /** Sent elsewhere all at once: no finger holds them any more. */
    val dropped = mutableSetOf<Int>()
    private val crossing = mutableSetOf<Int>()
    private var lastFinger: Spot? = null
    private var pulled = Spot(0.0, 0.0)

    /**
     * How high and how low each count went during this tick and the one before: a bar that is full for an instant was
     * full, even if another rule empties it at once.
     */
    private var reached = mutableMapOf<Int, Range>()
    private var reaching = mutableMapOf<Int, Range>()

    init {
        layOut()
    }

    private fun layOut() {
        now.clear()
        for (thing in recipe.things) {
            now[thing.id] = State(
                thing.x.toDouble(), thing.y.toDouble(), thing.value.toDouble(), thing.words, thing.tint, thing.isHidden,
                thing.turn.toDouble(), thing.w.toDouble(), thing.h.toDouble(), mood = thing.mood, moodSince = time - SETTLED
            )
        }
        for (thing in recipe.things) {
            if (thing.roam == Thing.Roam.ROUND) shift(thing.id, 0.0, -thing.reach(width, height))
        }
    }

    /** Something happened; the rules hear of it at the next tick. */
    fun post(kind: When.Kind, thing: Int? = null) {
        if (events.size < 50) events += Event(kind, thing)
    }

    /** A finger went over it, perhaps between two ticks. */
    fun crossed(id: Int) {
        crossing += id
    }

    fun move(id: Int, to: Spot) {
        now[id]?.x = (to.x / width * 1000).coerceIn(0.0, 1000.0)
        now[id]?.y = (to.y / height * 1000).coerceIn(0.0, 1000.0)
    }

    fun frame(id: Int): Frame = now.getValue(id).let { Frame(it.x / 1000 * width, it.y / 1000 * height, it.w, it.h) }

    fun tick(dt: Double) {
        if (isWon) return
        time += dt
        val heard = events
        val isStarting = began == null
        if (isStarting) began = time - dt
        events = mutableListOf()
        val due = later.filter { it.at <= time }
        later.removeAll { it.at <= time }
        // How far the finger went since the last tick, as long as it is the same one
        val finger = world.finger
        pulled = lastFinger?.let { last -> finger?.minus(last) } ?: Spot(0.0, 0.0)
        lastFinger = finger
        for (one in due) run(one.steps, 1.0)
        for (thing in recipe.things) {
            if (thing.roam != Thing.Roam.NO && !(thing.loose != Thing.Loose.NO && thing.id in world.held)) roam(thing, dt)
        }
        // What just happened is weighed against how things were: a rule must not open the way to the next one, or a
        // button could never switch something on, then off
        val allowed = recipe.rules.map { it.on.kind.isState || allows(it) }
        for ((index, rule) in recipe.rules.withIndex()) {
            if (isWon) break
            follow(index, rule, allowed[index], heard, isStarting, dt)
            if (isWon && winner == null) winner = rule.on.other ?: rule.on.thing
        }
        crossing.clear()
        reached = reaching
        reaching = mutableMapOf()
        glide(dt)
        world.turned = 0.0
    }

    private fun follow(index: Int, rule: Rule, isAllowed: Boolean, heard: List<Event>, isStarting: Boolean, dt: Double) {
        val on = rule.on
        if (on.kind.isState) {
            // Once both the thing and its conditions are so, whichever came last
            val isSo = if (rule.goesOn) holds(on) else (holds(on) || passed(on)) && allows(rule)
            val before = was[index]
            was[index] = isSo
            if (isSo && rule.goesOn) {
                val steps = if (allows(rule)) rule.then else rule.orElse
                if (steps.isNotEmpty()) {
                    clocks[index] += dt
                    run(steps, dt, beats(index))
                }
            } else if (isSo && !before) {
                fire(index)
            }
            if (rule.orElse.isNotEmpty() && !rule.goesOn) {
                val bare = holds(on) || passed(on)
                val isNew = bare && !wasBare[index]
                wasBare[index] = bare
                if (isNew && !isSo) run(rule.orElse, 1.0)
            }
        } else if (on.kind == When.Kind.EVERY) {
            clocks[index] += dt
            // Never more than once per tick, however short it is
            if (clocks[index] >= max(0.1, on.amount / 10.0)) {
                clocks[index] = 0.0
                fire(index, isAllowed)
            }
        } else if (on.kind == When.Kind.START) {
            if (isStarting) fire(index, isAllowed)
        } else {
            for (event in heard) {
                // Touching elsewhere is touching the screen, but not that thing
                val isIt = if (on.kind == When.Kind.ELSEWHERE) event.kind == When.Kind.TAP && event.thing != on.thing
                else event.kind == on.kind && (on.thing == null || event.thing == on.thing)
                if (isIt) fire(index, isAllowed)
            }
        }
    }

    private fun forget(id: Int?) {
        val value = value(id) ?: return
        reached.remove(id)
        reaching[id!!] = Range(value, value)
    }

    private fun passed(on: When): Boolean {
        val id = on.thing ?: return false
        return listOfNotNull(reached[id], reaching[id]).any {
            if (on.kind == When.Kind.AT_LEAST) it.high >= on.amount - 0.001 else on.kind == When.Kind.AT_MOST && it.low <= on.amount + 0.001
        }
    }

    /** What goes on and on is only heard, or thrown about, from time to time. */
    private fun beats(index: Int): Boolean {
        if (clocks[index] < 0.3) return false
        clocks[index] = 0.0
        return true
    }

    private fun fire(index: Int, isAllowed: Boolean = true) {
        val rule = recipe.rules[index]
        if (isWon) return
        if (!isAllowed) {
            run(rule.orElse, 1.0)
            return
        }
        if (rule.isLucky) {
            if (random.nextInt(rule.nth) != 0) return
        } else {
            counts[index]++
            if (counts[index] % rule.nth != 0 || rule.isSingle && counts[index] != rule.nth) return
        }
        // One step may wait for the one before
        var at = rule.wait
        var group = mutableListOf<Step>()
        fun send() {
            if (group.isEmpty()) return
            if (at > 0) {
                if (later.size < 200) later += Later(time + at, group)
            } else {
                run(group, 1.0)
            }
            group = mutableListOf()
        }
        for (step in rule.then) {
            if (step.after > 0) {
                send()
                at += step.after / 10.0
            }
            group += step
        }
        send()
    }

    private fun allows(rule: Rule): Boolean = rule.ifs.all { holds(it.on) != it.isNot }

    private fun holds(on: When): Boolean {
        val (x, y, z) = world.up
        val amount = on.amount.toDouble()
        return when (on.kind) {
            When.Kind.HELD -> on.thing in world.held
            When.Kind.ALWAYS -> true
            When.Kind.OVER -> on.thing in world.over || on.thing in crossing
            When.Kind.FINGER -> world.finger != null || world.held.isNotEmpty()
            When.Kind.LOUDEST -> world.isLoudest
            When.Kind.MORE -> compare(on) { one, other -> one > other + 0.001 }
            When.Kind.TILT_LEFT -> x > 0.25
            When.Kind.TILT_RIGHT -> x < -0.25
            When.Kind.FLAT -> z > 0.97
            When.Kind.FACE_DOWN -> z < -0.85
            When.Kind.UPRIGHT -> y > 0.9
            When.Kind.ON_END -> abs(x) > 0.85
            When.Kind.UPSIDE_DOWN -> y < -0.7
            When.Kind.NORTH -> world.heading?.let { min(it, 360 - it) < 15 } ?: false
            When.Kind.PLUGGED -> world.isPlugged
            When.Kind.NEAR -> world.isNear
            When.Kind.BRIGHT -> world.brightness > 0.8
            When.Kind.DIM -> world.brightness < 0.2
            When.Kind.DARK -> world.isDark
            When.Kind.AIRPLANE -> world.isFlying
            When.Kind.LAMP -> world.isLit
            When.Kind.NIGHT -> world.isNight
            When.Kind.AFTER -> time - (began ?: 0.0) >= amount / 10
            When.Kind.STILL -> world.still >= amount / 10
            When.Kind.AT_LEAST -> value(on.thing)?.let { it >= amount - 0.001 } ?: false
            When.Kind.AT_MOST -> value(on.thing)?.let { it <= amount + 0.001 } ?: false
            When.Kind.SAME -> compare(on) { one, other -> abs(other - one) < 0.5 }
            When.Kind.VISIBLE -> now[on.thing]?.isHidden == false
            When.Kind.MOOD -> now[on.thing]?.mood == on.mood
            When.Kind.TOUCHING -> now[on.thing]?.isHidden == false && now[on.other]?.isHidden == false && meet(outline(on.thing!!), outline(on.other!!))
            else -> false
        }
    }

    private inline fun compare(on: When, how: (Double, Double) -> Boolean): Boolean {
        val one = value(on.thing) ?: return false
        val other = value(on.other) ?: return false
        return how(one, other)
    }

    /** Its corners as it is turned; those of something round are many. */
    private fun outline(id: Int): List<Spot> {
        val state = now.getValue(id)
        val box = frame(id)
        val turn = state.turn * PI / 180
        return (if (things.getValue(id).isSquare) ROUND else CORNERS).map { corner ->
            val x = corner.x * state.w / 2
            val y = corner.y * state.h / 2
            Spot(box.x + x * cos(turn) - y * sin(turn), box.y + x * sin(turn) + y * cos(turn))
        }
    }

    /** Two outlines without a hollow meet unless a line can be drawn between them, along one of their sides. */
    private fun meet(a: List<Spot>, b: List<Spot>): Boolean {
        for (shape in listOf(a, b)) {
            shape.forEachIndexed { index, p ->
                val next = shape[(index + 1) % shape.size]
                val x = next.y - p.y
                val y = p.x - next.x
                fun Spot.along() = this.x * x + this.y * y
                if (a.maxOf { it.along() } < b.minOf { it.along() } || b.maxOf { it.along() } < a.minOf { it.along() }) return false
            }
        }
        return true
    }

    private fun value(id: Int?): Double? = now[id]?.value

    /** [share] is how much of the amounts to apply: all of them, or the part of a second that went by. */
    private fun run(steps: List<Step>, share: Double, isBeat: Boolean = true) {
        for (step in steps) {
            if (isWon) return
            run(step, step.amount * share, share, isBeat)
        }
    }

    private fun run(step: Step, amount: Double, share: Double, isBeat: Boolean) {
        val id = step.thing
        when (step.kind) {
            Step.Kind.ADD -> count(id) { it + amount }
            Step.Kind.TAKE -> count(id) { it - amount }
            // What it was before is forgotten: a count put back to nothing was not "just" full
            Step.Kind.SET -> write(id) { step.amount.toDouble() }
            Step.Kind.COPY -> value(step.other)?.let { other -> write(id) { other } }
            Step.Kind.MEASURE -> measure(id, step.other)
            Step.Kind.READ_LIGHT -> write(id) { world.brightness * 100 }
            Step.Kind.READ_TILT -> write(id, 90.0) { -asin(world.up[0].coerceIn(-1.0, 1.0)) * 180 / PI }
            Step.Kind.READ_NORTH -> {
                world.heading?.let { heading -> count(id) { min(heading, 360 - heading) } }
                forget(id)
            }
            Step.Kind.READ_TURN -> write(id) { it + world.turned }
            Step.Kind.READ_SECONDS -> write(id) { world.seconds.toDouble() }
            Step.Kind.READ_AWAY -> write(id) { world.away }
            Step.Kind.RANDOM -> if (isBeat) count(id) { random.nextInt(1, max(1, step.amount) + 1).toDouble() }
            Step.Kind.LEFT -> shift(id, -amount, 0.0)
            Step.Kind.RIGHT -> shift(id, amount, 0.0)
            Step.Kind.UP -> shift(id, 0.0, -amount)
            Step.Kind.DOWN -> shift(id, 0.0, amount)
            Step.Kind.NOTHING -> Unit
            Step.Kind.HOME -> things[id]?.let { own ->
                change(id) {
                    place(own.x.toDouble(), own.y.toDouble())
                    goal = null
                }
                dropped += own.id
            }
            Step.Kind.GO_TO -> {
                if (share == 1.0 && id != null) dropped += id
                now[step.other]?.let { to -> change(id) { place(to.x, to.y) } }
            }
            Step.Kind.STICK -> stick(id, step.other)
            Step.Kind.TOWARD -> head(id, step.other, amount)
            Step.Kind.DRIFT -> shift(id, pulled.x * step.amount / 100, pulled.y * step.amount / 100)
            Step.Kind.LEAN -> lean(id, step.amount.toDouble())
            // A marble: it gathers speed down the slope, and keeps some at the edges
            Step.Kind.SLIDE -> change(id) {
                vx -= world.up[0] * amount
                vy += world.up[1] * amount
            }
            Step.Kind.TURN_TO -> value(step.other)?.let { turned -> change(id) { turn = (things[id]?.turn ?: 0) + turned } }
            Step.Kind.TOGGLE -> if (isBeat) change(id) { isHidden = !isHidden }
            Step.Kind.FOLLOW -> world.finger?.let { finger -> if (id != null) move(id, finger) }
            // Down the slope, as a marble would
            Step.Kind.ROLL -> shift(id, -world.up[0] * amount, world.up[1] * amount)
            Step.Kind.TURN -> change(id) { turn = (turn + amount) % 360 }
            Step.Kind.WIDEN -> resize(id, amount, 0.0)
            Step.Kind.HEIGHTEN -> resize(id, 0.0, amount)
            Step.Kind.JUMP -> if (isBeat) {
                if (id != null) dropped += id
                change(id) {
                    x = random.nextDouble(120.0, 880.0)
                    y = random.nextDouble(150.0, 850.0)
                }
            }
            Step.Kind.SHOW -> change(id) { isHidden = false }
            Step.Kind.HIDE -> change(id) { isHidden = true }
            Step.Kind.WRITE -> change(id) { words = step.words }
            Step.Kind.PAINT -> change(id) { tint = step.tint }
            Step.Kind.MOOD -> change(id) {
                if (step.mood != null && mood != step.mood) {
                    mood = step.mood
                    moodSince = time
                }
            }
            Step.Kind.FAIL -> if (isBeat) effect(Effect(Effect.Kind.FAIL))
            Step.Kind.SOUND -> if (isBeat) effect(Effect(Effect.Kind.SOUND, step.tune))
            Step.Kind.BUZZ -> if (isBeat) effect(Effect(Effect.Kind.BUZZ))
            Step.Kind.RESET -> startOver()
            Step.Kind.WIN -> isWon = true
        }
    }

    /** Asked for by the player, and not by a rule. */
    fun startAgain() {
        world.held.clear()
        world.over = emptySet()
        world.finger = null
        events.clear()
        startOver()
    }

    /** Everything as it was, time included. */
    private fun startOver() {
        layOut()
        dropped += things.keys
        later.clear()
        reached.clear()
        reaching.clear()
        began = null
        clocks.fill(0.0)
        counts.fill(0)
        recipe.rules.forEachIndexed { index, rule -> was[index] = !rule.goesOn && holds(rule.on) && rule.on.kind != When.Kind.AFTER }
    }

    /** There and back, or round, every four seconds; what the rules do to it adds up. */
    private fun roam(thing: Thing, dt: Double) {
        val along = (time - (began ?: time)) * PI / 2
        val step = thing.reach(width, height) * PI / 2 * dt
        when (thing.roam) {
            Thing.Roam.NO -> Unit
            Thing.Roam.ACROSS -> shift(thing.id, cos(along) * step, 0.0)
            Thing.Roam.UP_AND_DOWN -> shift(thing.id, 0.0, cos(along) * step)
            // Its place is the middle of the ring: it starts from the top
            Thing.Roam.ROUND -> shift(thing.id, cos(along) * step, sin(along) * step)
        }
    }

    private fun glide(dt: Double) {
        for ((id, state) in now) {
            if (state.vx == 0.0 && state.vy == 0.0) continue
            shift(id, state.vx * dt, state.vy * dt)
            val box = frame(id)
            val drag = 0.55.pow(dt)
            state.run {
                vx *= drag
                vy *= drag
                if (box.left <= 0 && vx < 0 || box.right >= width && vx > 0) vx *= -0.45
                // Never into the edge, where it would lie half hidden
                if (w < width) x = x.coerceIn(w / 2 / width * 1000, 1000 - w / 2 / width * 1000)
                if (h < height) y = y.coerceIn(h / 2 / height * 1000, 1000 - h / 2 / height * 1000)
                if (box.top <= 0 && vy < 0 || box.bottom >= height && vy > 0) vy *= -0.45
                if (abs(vx) + abs(vy) < 1) {
                    vx = 0.0
                    vy = 0.0
                }
            }
        }
    }

    /** Keeps the gap the two had when the level opened. */
    private fun stick(id: Int?, other: Int?) {
        val one = things[id] ?: return
        val to = things[other] ?: return
        val at = now.getValue(to.id)
        val x = (at.x + (one.x - to.x)).coerceIn(0.0, 1000.0)
        val y = (at.y + (one.y - to.y)).coerceIn(0.0, 1000.0)
        change(id) {
            this.x = x
            this.y = y
        }
    }

    /** Straight to another one, or away from it, stopping on it. */
    private fun head(id: Int?, other: Int?, amount: Double) {
        if (now[id] == null || now[other] == null) return
        change(id) { goal = other }
        val (x, y) = frame(other!!).middle - frame(id!!).middle
        val far = hypot(x, y)
        if (far <= 0.01) return
        val step = min(amount, far)
        shift(id, x / far * step, y / far * step)
    }

    /** Where it was at first, pushed down the slope by as much as it is steep. */
    private fun lean(id: Int?, amount: Double) {
        val home = things[id] ?: return
        change(id) {
            x = home.x.toDouble()
            y = home.y.toDouble()
        }
        shift(id, -world.up[0] * amount, (world.up[1] - 0.5) * amount)
    }

    private fun resize(id: Int?, wider: Double, higher: Double) {
        if (wider >= 0 && higher >= 0 && now.values.sumOf { it.w * it.h } >= Recipe.MOST_ROOM) return
        change(id) {
            w = (w + wider).coerceIn(1.0, 1000.0)
            h = (h + higher).coerceIn(1.0, 1000.0)
        }
    }

    /** Fills a bar up to where something is along it. */
    private fun measure(id: Int?, other: Int?) {
        val bar = now[id] ?: return
        if (now[other] == null) return
        val (x, y) = frame(other!!).middle - frame(id!!).middle
        val turn = bar.turn * PI / 180
        count(id) { ((x * cos(turn) + y * sin(turn)) / max(1.0, bar.w) + 0.5) * 100 }
    }

    /** Rules may chase each other: the phone is not to shake at every frame. */
    private fun effect(new: Effect) {
        if (time - (lastEffects[new] ?: -1.0) <= 0.12) return
        lastEffects[new] = time
        effects += new
    }

    private inline fun change(id: Int?, how: State.() -> Unit) {
        now[id]?.how()
    }

    private fun State.place(x: Double, y: Double) {
        this.x = x
        this.y = y
        vx = 0.0
        vy = 0.0
    }

    private inline fun count(id: Int?, most: Double = 9999.0, how: (Double) -> Double) {
        val state = now[id] ?: return
        val isBar = things.getValue(id!!).kind == Thing.Kind.BAR
        state.value = how(state.value).coerceIn(if (isBar) 0.0 else -most, if (isBar) 100.0 else most)
        val range = reaching.getOrPut(id) { Range(state.value, state.value) }
        range.low = min(range.low, state.value)
        range.high = max(range.high, state.value)
    }

    private inline fun write(id: Int?, most: Double = 9999.0, how: (Double) -> Double) {
        count(id, most, how)
        forget(id)
    }

    /** In points of the canvas. */
    private fun shift(id: Int?, x: Double, y: Double) = change(id) {
        this.x = (this.x + x / width * 1000).coerceIn(0.0, 1000.0)
        this.y = (this.y + y / height * 1000).coerceIn(0.0, 1000.0)
    }

    companion object {
        /** How long after it began a mood no longer changes what it looks like, in seconds. */
        const val SETTLED = 10.0
        private val CORNERS = listOf(Spot(-1.0, -1.0), Spot(1.0, -1.0), Spot(1.0, 1.0), Spot(-1.0, 1.0))
        private val ROUND = List(12) { Spot(cos(it * PI / 6), sin(it * PI / 6)) }
    }
}
