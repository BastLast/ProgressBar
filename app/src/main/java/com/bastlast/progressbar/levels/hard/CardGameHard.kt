package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withTranslation
import kotlin.math.sin
import kotlin.random.Random

/**
 * What only the HARDCORE version of [CardGame] has: three hands, each as long as it pleases, which only the buzz ends.
 * Then the card is to be shown again at once, or it goes: a mouse lies in wait under the table for a card nobody looks at.
 */
internal class CardHands {
    enum class Event { BUZZ, TICK, STOLEN }

    private var won = 0
    private var held = 0f
    private var lasts = draw()

    /** Seconds since the buzz, as long as the card is not shown. */
    var late: Float? = null
        private set
    private var next = 0f

    /** How full all that makes the bar. */
    val share get() = (won + if (late != null) 1f else held / lasts) / HANDS

    private fun draw() = SHORTEST + Random.nextFloat() * (LONGEST - SHORTEST)

    fun step(seconds: Float, isFaceDown: Boolean, isUp: Boolean): Event? {
        val since = late
        if (since == null) {
            held = if (isFaceDown) held + seconds else (held - seconds * 2).coerceAtLeast(0f)
            if (held < lasts) return null
            late = 0f
            next = FIRST_TICK
            return if (won < HANDS - 1) Event.BUZZ else null
        }
        if (isUp) {
            won++
            held = 0f
            lasts = draw()
            late = null
            return null
        }
        late = since + seconds
        return when {
            since + seconds > LATE -> Event.STOLEN
            since + seconds > next -> Event.TICK.also { next += 0.06f + (LATE - next) * 0.2f }
            else -> null
        }
    }

    companion object {
        const val HANDS = 3

        /** What a hand lasts, when the first warning comes after it, and when it is too late. */
        private const val SHORTEST = 0.8f
        private const val LONGEST = 2.2f
        private const val FIRST_TICK = 0.45f
        private const val LATE = 1.7f
    }
}

/** The bar is cut in as many pieces as there are hands. */
internal fun Canvas.hands(scene: Scene) {
    for (cut in 1 until CardHands.HANDS) {
        val x = scene.reach * (2f * cut / CardHands.HANDS - 1)
        drawLine(x, -7f, x, 7f, scene.line(scene.ground, 5f))
    }
}

/** From its ears, all that is seen of it, to its paw on the card: [out] goes from 0 to 1. */
internal fun Canvas.thief(scene: Scene, x: Float, low: Float, card: Float, out: Float) {
    val grey = scene.shade(0.62f)
    withTranslation(x + sin(scene.time * 17) * out, low + 16 - out * 50) {
        for (side in listOf(-1f, 1f)) {
            drawCircle(side * 20, -21f, 17f, scene.solid(scene.ground))
            drawCircle(side * 20, -21f, 13.5f, scene.solid(grey))
            drawCircle(side * 20, -21f, 7f, scene.solid(scene.fill))
        }
        val head = from(-27f, -2f) { cubicTo(-26f, -32f, 26f, -32f, 27f, -2f); cubicTo(22f, 16f, 8f, 26f, 0f, 27f); cubicTo(-8f, 26f, -22f, 16f, -27f, -2f); close() }
        drawPath(head, scene.line(scene.ground, 7f))
        drawOval(-26f, 22f, 26f, 90f, scene.solid(grey))
        drawPath(head, scene.solid(grey))
        // Masked, as thieves are
        drawRoundRect(-26f, -13f, 26f, 6f, 9f, 9f, scene.solid(scene.ground))
        for (side in listOf(-1f, 1f)) {
            drawCircle(side * 11, -4f, 6.5f, scene.solid(scene.ink))
            drawCircle(side * 11 - 3, -5f, 3f, scene.solid(scene.ground))
        }
        drawCircle(0f, 24f, 5.5f, scene.solid(scene.fill))
    }
    val reach = ((out - 0.5f) * 2).coerceAtLeast(0f)
    if (reach > 0) {
        val toX = x - 24 + (card - x + 24) * reach
        val y = low - 22 - 12 * reach
        drawLine(x - 24, low + 4, toX, y, scene.line(scene.ground, 18f))
        drawLine(x - 24, low + 4, toX, y, scene.line(grey, 11f))
        drawCircle(toX, y, 9f, scene.solid(scene.fill))
    }
}
