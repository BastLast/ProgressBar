package com.bastlast.progressbar.levels

import kotlin.random.Random

/**
 * What only the HARDCORE version of [CardGame] has: three hands, each as long as it pleases, which only the buzz ends.
 * Then the card is to be shown at once: the fox creeps nearer and nearer, and has a look under it.
 */
internal class CardHands {
    enum class Event { BUZZ, TICK, SHOWN, PEEKED }

    var won = 0
        private set
    private var held = 0f
    private var lasts = draw()

    /** Seconds since the buzz, as long as the card is not shown. */
    var late: Float? = null
        private set
    private var next = 0f

    /** How near he is, from 0 to 1. */
    val haste get() = (late ?: 0f) / LATE

    /** How full all that makes the bar. */
    val share get() = (won + if (late != null) 1f else held / lasts) / COUNT

    private fun draw() = SHORTEST + Random.nextFloat() * (LONGEST - SHORTEST)

    fun step(seconds: Float, isFaceDown: Boolean, isUp: Boolean): Event? {
        val since = late
        if (since == null) {
            held = if (isFaceDown) held + seconds else (held - seconds * 2).coerceAtLeast(0f)
            if (held < lasts) return null
            late = 0f
            next = FIRST_TICK
            return if (won < COUNT - 1) Event.BUZZ else null
        }
        if (isUp) {
            won++
            held = 0f
            lasts = draw()
            late = null
            return Event.SHOWN
        }
        late = since + seconds
        return when {
            since + seconds > LATE -> Event.PEEKED
            since + seconds > next -> Event.TICK.also { next += 0.06f + (LATE - next) * 0.2f }
            else -> null
        }
    }

    companion object {
        const val COUNT = 3

        /** What a hand lasts, when the first warning comes after it, and when it is too late. */
        private const val SHORTEST = 0.8f
        private const val LONGEST = 2.2f
        private const val FIRST_TICK = 0.45f
        private const val LATE = 1.7f
    }
}
