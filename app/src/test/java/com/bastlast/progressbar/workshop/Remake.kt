package com.bastlast.progressbar.workshop

import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt

/** The folder of the repository: tests are run from that of the app. */
val ROOT: File = generateSequence(File("").absoluteFile) { it.parentFile }.first { File(it, "settings.gradle").exists() }

/**
 * One of the hundred levels, made again in the workshop, with the way to win it. The files are those of the iPhone
 * (ios/ProgressBarTests/Remakes), which both machines have to win the same way.
 */
class Remake(json: Any?) {
    private val all = Fields(json)
    val id = all.int("id")

    /** same: played as the real one; close: the idea is there, something is lost; none: it cannot be made. */
    val verdict = all.string("verdict")
    private val lost = all.string("lost")
    val recipe = all["recipe"]?.let(Recipe::of)
    private val play = all.listOrNull("play") { it as Map<*, *> }

    /** What must not win: the obvious wrong way. Doing nothing for ten seconds never may, unless `idle` says so. */
    private val wrong = all.listOrNull("wrong") { it as Map<*, *> }
    private val mayIdle = all["idle"] == true

    /** What is amiss, or nothing. */
    fun problems(): List<String> {
        if (verdict == "none") return if (lost.isEmpty()) listOf("$id: says nothing of what is missing") else emptyList()
        if (recipe == null || play == null) return listOf("$id: no recipe or no way to play it")
        if (!recipe.isSound) return listOf("$id: the recipe is not sound")
        val found = mutableListOf<String>()
        for ((width, height) in listOf(760.0 to 428.0, 867.0 to 400.0, 760.0 to 570.0)) {
            val hand = Hand(recipe, width, height)
            hand.play(play)
            if (hand.covered.isNotEmpty()) found += "$id: covered when pressed: ${hand.covered.sorted()}"
            if (!hand.machine.isWon) found += "$id: not won on ${width}x$height, values ${hand.values}"
            if (!mayIdle && Hand(recipe, width, height).apply { pass(10.0) }.machine.isWon) found += "$id: won by doing nothing"
            if (wrong != null && Hand(recipe, width, height).apply { play(wrong) }.machine.isWon) found += "$id: won the wrong way"
        }
        return found
    }

    companion object {
        val ALL: List<Remake> by lazy { File(ROOT, "ios/ProgressBarTests/Remakes").listFiles { file -> file.extension == "json" }!!.map { Remake(Json.read(it.readText())) } }
    }
}

/** Plays a made level without a screen, as that of the iPhone's tests does. */
class Hand(private val recipe: Recipe, width: Double, height: Double) {
    val machine = Machine(recipe, width, height)

    /** The things a finger could not reach by their middle when it was asked to: something lay on them. */
    val covered = mutableSetOf<Int>()

    init {
        pass(0.4)
    }

    val values get() = machine.states.entries.joinToString(" ") { (id, state) -> "$id=${(state.value * 10).roundToInt() / 10.0}${if (state.isHidden) "h" else ""}" }

    fun pass(seconds: Double) {
        repeat(max(1, (seconds * 60).roundToInt())) {
            if (machine.isWon) return
            machine.world.still += 1 / 60.0
            machine.tick(1 / 60.0)
        }
    }

    private fun isOn(id: Int, p: Spot) = !machine.states.getValue(id).isHidden && machine.frame(id).holds(p)

    private fun down(id: Int) {
        val middle = machine.frame(id).middle
        val top = recipe.things.lastOrNull { isOn(it.id, middle) }
        if (top != null && top.id != id) covered += id
        // What cannot be seen cannot be touched
        if (machine.states.getValue(id).isHidden) return
        touch()
        machine.post(When.Kind.TAP, id)
        machine.world.held += id
        machine.world.over += id
        machine.world.finger = middle
        machine.post(When.Kind.PRESS, id)
    }

    private fun up(id: Int) {
        if (!machine.world.held.remove(id)) return
        lift()
        machine.post(When.Kind.RELEASE, id)
    }

    private fun lift() {
        machine.world.over = emptySet()
        machine.world.finger = null
    }

    private fun touch() {
        machine.world.still = 0.0
    }

    private fun point(at: List<*>) = Spot((at[0] as Number).toDouble() / 1000 * machine.width, (at[1] as Number).toDouble() / 1000 * machine.height)

    private fun finger(p: Spot) {
        touch()
        machine.world.finger = p
        machine.world.over = recipe.things.map { it.id }.filter { isOn(it, p) }.toSet()
        machine.world.over.forEach(machine::crossed)
    }

    fun play(moves: List<Map<*, *>>) {
        for (move in moves) if (!machine.isWon) play(move)
    }

    fun play(vararg move: Pair<String, Any>) = play(mapOf(*move))

    @Suppress("UNCHECKED_CAST")
    private fun play(move: Map<*, *>) {
        fun id(name: String) = (move[name] as? Number)?.toInt()
        fun number(name: String) = (move[name] as? Number)?.toDouble()
        fun flag(name: String) = move[name] as? Boolean
        fun list(name: String) = move[name] as? List<*>

        val times = id("times")
        val then = list("then")
        if (times != null && then != null) {
            val until = list("until")
            repeat(times) {
                if (machine.isWon || until != null && machine.states.getValue((until[0] as Number).toInt()).value >= (until[1] as Number).toDouble()) return
                play(then as List<Map<*, *>>)
            }
            return
        }
        id("hold")?.let { down(it); pass(FRAME) }
        id("release")?.let { up(it); pass(FRAME) }
        id("press")?.let { down(it); pass(0.05); up(it); pass(0.05) }
        (move["event"] as? String)?.let { name -> When.Kind.entries.first { it.key == name } }?.let { event ->
            touch()
            if (event.key.startsWith("swipe")) machine.post(When.Kind.TAP)
            machine.post(event)
            pass(FRAME)
        }
        val drag = id("drag")
        val to = list("to")
        if (drag != null && to != null) drag(drag, point(to))
        list("slide")?.map { point(it as List<*>) }?.let(::slide)
        list("up")?.let { up ->
            machine.world.up = DoubleArray(3) { (up[it] as Number).toDouble() }
            touch()
        }
        number("heading")?.let { machine.world.heading = it; touch() }
        number("brightness")?.let { machine.world.brightness = it }
        flag("plugged")?.let { machine.world.isPlugged = it }
        flag("near")?.let { machine.world.isNear = it }
        flag("loudest")?.let { machine.world.isLoudest = it }
        flag("airplane")?.let { machine.world.isFlying = it }
        id("seconds")?.let { machine.world.seconds = it }
        number("away")?.let { machine.world.away = it }
        number("turned")?.let { turned ->
            repeat(30) {
                touch()
                machine.world.turned = turned / 30
                pass(FRAME)
            }
        }
        flag("dark")?.let { machine.world.isDark = it }
        pass(number("wait") ?: FRAME)
    }

    private fun drag(id: Int, end: Spot) {
        val way = recipe.thing(id)?.loose ?: return
        if (way == Thing.Loose.NO) return
        val start = machine.frame(id)
        machine.dropped.clear()
        down(id)
        for (step in 1..20) {
            val share = step / 20.0
            val p = Spot(if (way == Thing.Loose.UP_AND_DOWN) start.x else start.x + (end.x - start.x) * share, if (way == Thing.Loose.ACROSS) start.y else start.y + (end.y - start.y) * share)
            // Torn from the finger
            if (id in machine.dropped) break
            machine.move(id, p)
            finger(p)
            pass(FRAME)
        }
        up(id)
        pass(FRAME)
    }

    private fun slide(way: List<Spot>) {
        finger(way.first())
        machine.post(When.Kind.TAP)
        pass(FRAME)
        way.zipWithNext { from, to ->
            for (step in 1..15) {
                val share = step / 15.0
                finger(Spot(from.x + (to.x - from.x) * share, from.y + (to.y - from.y) * share))
                pass(FRAME)
            }
        }
        lift()
        pass(FRAME)
    }

    private companion object {
        const val FRAME = 1 / 60.0
    }
}
