package com.bastlast.progressbar.levels

import kotlin.random.Random

/**
 * What only the HARDCORE version of [CardGame] has: the fox plays when he pleases, and the phone buzzes as he does. The
 * card is then to be shown at once, before he has had a look under it.
 */
internal class CardBuzz {
    enum class Event { BUZZ, SHOWN, PEEKED }

    private var held = 0f
    private val lasts = SHORTEST + Random.nextFloat() * (LONGEST - SHORTEST)

    /** Seconds since the buzz, as long as the card is not shown. */
    var late: Float? = null
        private set

    /** How near he is, from 0 to 1. */
    val haste get() = (late ?: 0f) / LATE

    /** How full all that makes the bar. */
    val share get() = if (late != null) 1f else held / lasts

    fun step(seconds: Float, isFaceDown: Boolean, isUp: Boolean): Event? {
        val since = late
        if (since == null) {
            held = if (isFaceDown) held + seconds else (held - seconds * 4).coerceAtLeast(0f)
            if (held < lasts) return null
            late = 0f
            return Event.BUZZ
        }
        if (isUp) return Event.SHOWN
        late = since + seconds
        return if (since + seconds > LATE) Event.PEEKED else null
    }

    private companion object {
        /** How long he waits, and how long after the buzz it is too late. */
        const val SHORTEST = 2.5f
        const val LONGEST = 6.5f
        const val LATE = 1f
    }
}
