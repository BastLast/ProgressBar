package com.bastlast.progressbar.workshop

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/** How the phone is held, along the axes of the screen as the player sees it: x to the right, y up, z towards them. */
class Motion(
    /** Where the sky is, in g: (0, 0, 1) when lying on its back, (0, 1, 0) when held upright. */
    val up: DoubleArray = doubleArrayOf(0.0, 0.5, 0.87),
    /** The same with what the hand adds: its length is 1 at rest and 0 in a fall. */
    val force: DoubleArray = up,
    /** Turning flat on a table, in radians per second, anticlockwise. */
    val spin: Double = 0.0,
    /** Where the top of the screen points, in degrees clockwise from the north. */
    val heading: Double? = null
)

private fun DoubleArray.long() = sqrt(sumOf { it * it })

/**
 * A knock comes out of the blue on a phone held still, is over at once, and pushes the phone away from the finger,
 * through its screen. A hand that moves does none of the three, and does not count.
 */
class KnockEar {
    private class Blow(val start: Double, val wasCalm: Boolean) {
        var end = start

        /** At its strongest, and how much of it went through the screen. */
        var strength = 0.0
        var push = 0.0
    }

    private var blow: Blow? = null

    /** The last time the phone was not still. */
    private var stirred = 0.0
    private val smooth = doubleArrayOf(0.0, 0.5, 0.87)

    /** Whether a knock has just ended. Deaf, it still follows the hand. */
    fun hear(force: DoubleArray, dt: Double, time: Double, isDeaf: Boolean): Boolean {
        val jolt = DoubleArray(3) { force[it] - smooth[it] }
        val strength = jolt.long()
        val isLoud = strength > 0.18
        // What is still follows the hand, but hardly the jolts
        for (axis in 0..2) smooth[axis] += jolt[axis] * min(1.0, dt * if (isLoud) 1.5 else 12.0)
        val calm = time - stirred
        if (strength > 0.13) stirred = time
        if (isDeaf) {
            blow = null
            return false
        }
        if (isLoud) {
            val now = blow ?: Blow(time, calm > 0.06).also { blow = it }
            now.end = time
            if (strength > now.strength) {
                now.strength = strength
                now.push = abs(jolt[2])
            }
            return false
        }
        val one = blow ?: return false
        if (time - stirred > 0.05) {
            blow = null
            return one.wasCalm && one.end - one.start < 0.1 && one.push > one.strength * 0.5
        }
        // Still trembling: it was the hand
        if (time - one.start > 0.3) blow = null
        return false
    }
}

/**
 * A made level being played: turns fingers and movements into what the [Machine] knows of, whatever the screen and the
 * sensors. Its places are in points of the canvas, its times in seconds.
 */
class Play(val recipe: Recipe, val width: Double, val height: Double, random: Random = Random) {
    val machine = Machine(recipe, width, height, random)
    val world get() = machine.world

    /** While the player is being asked something, the level holds its breath. */
    var isAsking = false
    val isOver get() = machine.isWon

    /** A button under a finger that has just landed, for who shows it to give way. */
    var onPress: (Int) -> Unit = {}

    private class Finger(var thing: Int?, val from: Spot, val grip: Spot, var at: Spot)

    private val fingers = LinkedHashMap<Int, Finger>()

    /** What follows the finger follows the first one. */
    private var leader: Int? = null
    private var isLifted = false
    private var lastTap = -1.0
    private var lastTapAt = Spot(0.0, 0.0)
    private var spread: Double? = null
    private val torn = mutableSetOf<Int>()

    private val ear = KnockEar()
    private var lastShake = -1.0

    /** The last touch or vibration: the phone would take it for a knock. */
    private var lastTouch = -1.0
    private var turned = 0.0
    private var falling = 0.0
    private val lastForce = DoubleArray(3)

    /** How full each bar was before the last tick. */
    private val before = HashMap<Int, Double>()

    /** How full the bar that has just taken a step is, to be sung. */
    var sung: Double? = null
        private set

    /** One more instant; tells what is to be heard and felt. */
    fun advance(dt: Double): List<Machine.Effect> {
        sung = null
        if (isOver || isAsking) return emptyList()
        world.still += dt
        val bars = recipe.things.filter { it.kind == Thing.Kind.BAR }
        for (bar in bars) before[bar.id] = machine.states.getValue(bar.id).value
        machine.tick(dt)
        // A tap shorter than a frame was seen all the same
        if (isLifted || fingers.isEmpty() && world.finger != null) {
            isLifted = false
            point(null)
        }
        sung = bars.firstNotNullOfOrNull { bar ->
            val now = machine.states.getValue(bar.id)
            now.value.takeIf { !now.isHidden && it - before.getValue(bar.id) >= STEP && it < FULL }
        }
        // Torn from the finger that held it
        for (id in machine.dropped) {
            for (one in fingers.values) {
                if (one.thing == id) {
                    one.thing = null
                    release(id)
                }
            }
        }
        torn.clear()
        torn += machine.dropped
        machine.dropped.clear()
        return machine.effects.toList().also { machine.effects.clear() }
    }

    /** The same level from its beginning, without leaving it. */
    fun startAgain() {
        fingers.clear()
        leader = null
        machine.startAgain()
    }

    /** The player left, and is back after [nap] seconds. */
    fun comeBack(nap: Double) {
        world.away = nap
        machine.post(When.Kind.COME_BACK)
    }

    /** The phone itself vibrates, which it would take for a knock. */
    fun deafen() {
        lastTouch = machine.time
    }

    // Movements

    fun feel(motion: Motion, dt: Double) {
        val time = machine.time
        val change = DoubleArray(3) { motion.force[it] - lastForce[it] }
        for (axis in 0..2) lastForce[axis] += change[axis] * 0.2
        if (change.sumOf { it * it } > 0.003) world.still = 0.0
        world.up = motion.up
        world.heading = motion.heading ?: world.heading
        if (isOver || isAsking || time <= 0.3) return
        val force = motion.force.long()
        if (force > 1.8 && time - lastShake > 0.12) {
            lastShake = time
            machine.post(When.Kind.SHAKE)
        }
        val wasFalling = falling
        falling = if (force < 0.5) falling + dt else 0.0
        if (wasFalling <= 0.08 && falling > 0.08) machine.post(When.Kind.DROP)
        // An eighth of a turn at a time
        turned -= motion.spin * dt
        world.turned -= motion.spin * dt * 180 / PI
        if (abs(turned) > PI / 4) {
            machine.post(if (turned > 0) When.Kind.TURN_RIGHT else When.Kind.TURN_LEFT)
            turned = 0.0
        }
        if (ear.hear(motion.force, dt, time, time - lastTouch < 0.35)) machine.post(When.Kind.KNOCK)
    }

    // Fingers

    /** What lies on top at this point; the small ones are as easy to touch as the others. */
    fun thing(at: Spot): Int? = recipe.things.lastOrNull { isOn(it.id, at) }?.id

    private fun isOn(id: Int, p: Spot): Boolean = machine.states.getValue(id).let { !it.isHidden && machine.frame(id).holds(p.turned(machine.frame(id).middle, it.turn)) }

    fun press(id: Int?) {
        if (isOver || isAsking) return
        world.still = 0.0
        machine.post(When.Kind.TAP, id)
        if (id == null) return
        world.held += id
        machine.post(When.Kind.PRESS, id)
        if (recipe.thing(id)?.kind == Thing.Kind.BUTTON) onPress(id)
    }

    fun release(id: Int?) {
        if (id == null) return
        world.held -= id
        machine.post(When.Kind.RELEASE, id)
    }

    /** Pressed by who cannot see it: once to hold, and once more to let go, where holding is of use. */
    fun activate(id: Int) {
        if (id in world.held) {
            release(id)
            return
        }
        press(id)
        if (!recipe.uses(When.Kind.HELD)) release(id)
    }

    /** One finger less on it: it is let go with the last one. */
    private fun lift(id: Int?) {
        if (fingers.values.none { it.thing == id }) release(id)
    }

    /** Whether it was just taken out of the finger. */
    fun isTorn(id: Int): Boolean = id in torn

    fun drag(id: Int?, to: Spot) {
        if (id == null || isOver || isAsking) return
        val way = recipe.thing(id)?.loose ?: return
        if (way == Thing.Loose.NO) return
        val now = machine.frame(id)
        machine.move(id, Spot(if (way == Thing.Loose.UP_AND_DOWN) now.x else to.x, if (way == Thing.Loose.ACROSS) now.y else to.y))
    }

    /** Where the finger is, null once it is lifted. */
    fun point(p: Spot?) {
        world.finger = p
        world.over = if (p == null) emptySet() else recipe.things.map { it.id }.filter { isOn(it, p) }.toSet()
        // Something small may be crossed between two frames
        world.over.forEach(machine::crossed)
    }

    private fun touched() {
        world.still = 0.0
        lastTouch = machine.time
    }

    fun down(finger: Int, p: Spot) {
        touched()
        if (isAsking || isOver) return
        val id = thing(p)
        fingers[finger] = Finger(id, p, if (id == null) Spot(0.0, 0.0) else p - machine.frame(id).middle, p)
        press(id)
        if (leader == null) leader = finger
        if (leader == finger) point(p)
        // Twice at the same place
        if (machine.time - lastTap < 0.35 && p.distance(lastTapAt) < 50) {
            machine.post(When.Kind.DOUBLE_TAP)
            lastTap = -1.0
        } else {
            lastTap = machine.time
            lastTapAt = p
        }
        spread = gap()
    }

    fun move(finger: Int, p: Spot) {
        touched()
        val one = fingers[finger] ?: return
        one.at = p
        drag(one.thing, p - one.grip)
        if (leader == finger) point(p)
        val far = spread ?: return
        val gap = gap() ?: return
        if (gap > far * 1.4) {
            machine.post(When.Kind.PINCH_OUT)
            spread = gap
        }
        if (gap < far / 1.4) {
            machine.post(When.Kind.PINCH_IN)
            spread = gap
        }
    }

    fun up(finger: Int, p: Spot) {
        touched()
        val one = fingers.remove(finger) ?: return
        lift(one.thing)
        // Dragging something is no swipe
        if ((recipe.thing(one.thing)?.loose ?: Thing.Loose.NO) == Thing.Loose.NO) swipe(one.from, p)
        spread = gap()
        if (leader == finger) {
            leader = null
            // Lifted by `advance`, once the rules have seen it
            isLifted = true
        }
    }

    /** Android took every finger away. */
    fun cancel() {
        val things = fingers.values.mapNotNull { it.thing }.toSet()
        fingers.clear()
        things.forEach(::release)
        leader = null
        spread = null
        point(null)
    }

    private fun swipe(from: Spot, to: Spot) {
        if (isAsking) return
        val (x, y) = to - from
        if (max(abs(x), abs(y)) <= 40) return
        machine.post(if (abs(x) > abs(y)) if (x > 0) When.Kind.SWIPE_RIGHT else When.Kind.SWIPE_LEFT else if (y > 0) When.Kind.SWIPE_DOWN else When.Kind.SWIPE_UP)
    }

    /** How far apart two fingers are. */
    private fun gap(): Double? = fingers.values.map { it.at }.takeIf { it.size == 2 }?.let { (one, other) -> max(20.0, one.distance(other)) }

    companion object {
        const val FULL = 100.0
        private const val STEP = 5.0

        /** What this phone lacks of what a level needs, for a word of warning. */
        fun lacks(recipe: Recipe, has: (When.Kind) -> Boolean): Set<When.Kind> {
            val asked = When.Kind.entries.filter { recipe.uses(it) } +
                (if (recipe.does(Step.Kind.READ_NORTH)) listOf(When.Kind.NORTH) else emptyList()) +
                (if (recipe.does(Step.Kind.READ_TURN)) listOf(When.Kind.TURN_RIGHT) else emptyList()) +
                (if (recipe.rolls) listOf(When.Kind.TILT_LEFT) else emptyList())
            return asked.filterNot(has).toSet()
        }
    }
}

/** A point of the canvas, seen from something turned round its [middle]. */
fun Spot.turned(middle: Spot, degrees: Double): Spot {
    if (degrees == 0.0) return this
    val turn = -degrees * PI / 180
    val x = this.x - middle.x
    val y = this.y - middle.y
    return Spot(middle.x + x * cos(turn) - y * sin(turn), middle.y + x * sin(turn) + y * cos(turn))
}
