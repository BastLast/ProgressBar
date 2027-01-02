package com.bastlast.progressbar.workshop

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * How a character carries itself, which is only for the eye: it walks as it moves, turns where it goes, and looks at what
 * matters. Nothing in a recipe tells it, and no rule knows of it. The same as on the iPhone (Gait.swift).
 */
class Gait {
    /** How far it has walked, its own size being 100. */
    var walk = 0.0
        private set

    /** 1 when it faces the way it is drawn, -1 the other way, and between the two while it turns round. */
    var facing = 1.0
        private set

    /** From -1 to 1, as it sees them: ahead is above 0 on either side. */
    var gaze = Spot(0.0, 0.0)
        private set

    /** How long it has been in its mood, in seconds. */
    var since = Machine.SETTLED
        private set
    private var moodSince: Double? = null
    private var last: Spot? = null

    /** How far it went lately one way or the other: a tremor is no reason to turn round. */
    private var pull = 0.0
    private var way = 1.0

    /** One more instant; [target] is what it looks at, if anything. */
    fun follow(state: Machine.State, place: Spot, isMirrored: Boolean, target: Spot?, now: Double, dt: Double) {
        since = if (moodSince == state.moodSince) since + dt else now - state.moodSince
        moodSince = state.moodSince
        val turn = state.turn * PI / 180

        /** As it is seen from itself. */
        fun own(v: Spot): Spot {
            val x = v.x * cos(turn) + v.y * sin(turn)
            return Spot(if (isMirrored) -x else x, v.y * cos(turn) - v.x * sin(turn))
        }

        val step = last?.let { own(place - it) } ?: Spot(0.0, 0.0)
        val far = hypot(step.x, step.y)
        last = place
        if (far < LEAP) {
            walk += far * 100 / max(1.0, state.w)
            pull = (pull + step.x).coerceIn(-6.0, 6.0)
            if (abs(pull) > 3) way = if (pull > 0) 1.0 else -1.0
        } else {
            pull = 0.0
        }
        facing += (way - facing).coerceIn(-dt * 12, dt * 12)
        // What it looks at, or else where it goes
        var look = Spot(if (far > 0.1) 0.6 else 0.0, 0.0)
        if (target != null) {
            val to = own(target - place)
            val long = hypot(to.x, to.y)
            val share = min(1.0, long / max(1.0, state.w)) / max(0.01, long)
            look = Spot(to.x * share * way, to.y * share)
        }
        val share = min(1.0, dt * 10)
        gaze = Spot(gaze.x + (look.x - gaze.x) * share, gaze.y + (look.y - gaze.y) * share)
    }

    private companion object {
        /** Any further at once is no walk: it was put there. */
        const val LEAP = 60.0
    }
}
