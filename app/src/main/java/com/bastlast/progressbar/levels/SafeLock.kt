package com.bastlast.progressbar.levels

import androidx.annotation.VisibleForTesting
import kotlin.math.abs
import kotlin.math.exp
import kotlin.random.Random

/**
 * What is inside the door of [SafeCracking], in degrees the phone is turned, clockwise. A notch hides on one side, the next
 * one on the other: nothing tells where, but the teeth felt on the way are closer and harder around it, and roll once
 * on it. Staying there for an instant draws a bolt. Going past it costs nothing, and going round and round wins nothing.
 */
internal class SafeLock(random: Random = Random) {
    /** From the [middle]: on one side then the other, within easy reach, and never twice at the same place. */
    @VisibleForTesting
    val notches: List<Float> = run {
        val side = if (random.nextBoolean()) 1 else -1
        fun far() = LOW + random.nextFloat() * (HIGH - LOW)
        val first = far()
        listOf(side * first, -side * far(), side * generateSequence { far() }.first { abs(it - first) >= APART })
    }

    /** Where the phone was comfortable: it follows who turns much further, or settles elsewhere. */
    @VisibleForTesting
    var middle = 0f
        private set

    /** How many bolts are drawn. */
    var drawn = 0
        private set
    val isOpen get() = drawn == notches.size

    /** How far the next bolt is drawn, from 0 to 1. */
    var held = 0f
        private set

    /** From 0, where nothing is felt, to 1, on the notch. */
    var near = 0f
        private set
    var isOn = false
        private set

    /** The hand without what makes it tremble. */
    private var hand: Float? = null

    /** Pulled along by the hand as by a slack rope: what trembles in place does not move it, what turns does. */
    private var rope = 0f
    private var rest = 0f
    private var searching = 0f
    private var tooth = 0f
    private var sinceTooth = 0f

    /** Lets the time pass with the phone turned that far; tells how hard a tooth is felt, from 0 for none to 1. */
    fun turn(angle: Float, seconds: Float): Float {
        if (isOpen) return 0f
        val hand = (hand ?: angle).let { it + (angle - it) * (1 - exp(-seconds / SMOOTHING)) }
        this.hand = hand
        val pulled = rope.coerceIn(hand - SLACK, hand + SLACK)
        val moved = abs(pulled - rope)
        rope = pulled
        middle = middle.coerceIn(hand - REACH, hand + REACH)
        rest = (rest + seconds - moved).coerceAtLeast(0f)
        if (rest > SETTLED && abs(hand - middle) > ELSEWHERE && abs(hand - middle - notches[drawn]) > FELT) middle = hand

        // Who searches for long gets a wider notch
        searching += seconds
        val wide = WIDE + ((searching - LONG) * WIDENING).coerceIn(0f, WIDER)
        val distance = abs(hand - middle - notches[drawn])
        isOn = distance <= if (held > 0) wide + GRACE else wide
        near = if (isOn) 1f else (1 - (distance - wide) / (FELT - wide)).coerceIn(0f, 1f)
        held = (held + if (isOn) (seconds - moved * COST) / HOLD else -seconds / FORGETTING).coerceAtLeast(0f)
        if (held >= 1) {
            drawn++
            held = 0f
            searching = 0f
            isOn = false
            near = 0f
            tooth = hand
            return 0f
        }
        return tooth(hand, seconds)
    }

    private fun tooth(hand: Float, seconds: Float): Float {
        sinceTooth += seconds
        val isFelt = if (isOn) sinceTooth >= ROLL else sinceTooth >= QUICKEST && abs(hand - tooth) >= SPARSE + (DENSE - SPARSE) * near
        if (!isFelt) return 0f
        tooth = hand
        sinceTooth = 0f
        return if (isOn) 0.8f + 0.2f * held else 0.12f + 0.5f * near
    }

    companion object {
        /** How far the notches are from the middle, and the third from the first. */
        const val LOW = 9f
        const val HIGH = 17f
        const val APART = 3f

        /** A notch is felt from this far; it is this wide on each side, and a little more for who already is on it. */
        const val FELT = 14f
        const val WIDE = 3.5f
        const val GRACE = 2f

        const val LONG = 12f
        const val WIDENING = 0.15f
        const val WIDER = 3f

        /** Seconds to stay, and those that each degree turned takes away: over 4.5 degrees a second, none is left. */
        const val HOLD = 0.55f
        const val COST = 0.22f
        const val FORGETTING = 0.4f
        const val SMOOTHING = 0.12f
        const val SLACK = 1.5f

        /** Over [HIGH] and [FELT] together: no notch moves while it is felt. */
        const val REACH = 32f
        const val ELSEWHERE = 22f
        const val SETTLED = 2.5f

        /** Degrees between two teeth, far from the notch and beside it, then seconds. */
        const val SPARSE = 4f
        const val DENSE = 1.2f
        const val QUICKEST = 0.045f
        const val ROLL = 0.07f
    }
}
