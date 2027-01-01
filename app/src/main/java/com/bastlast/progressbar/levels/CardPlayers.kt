package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withSkew
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin

/**
 * Those the player of [CardGame] plays with, behind the bar: a fox, a goose and an owl, who cheat openly, with their
 * cards face down in front of them and the biscuits at stake.
 */
internal class CardPlayers(private val back: Scene, private val front: Scene) {
    private companion object {
        const val FOX = 0
        const val GOOSE = 1
        const val OWL = 2

        /** Where each sits, and where its card lies. */
        val SEATS = floatArrayOf(-236f, 84f, 252f)
        val CARDS = listOf(PointF(-262f, 66f), PointF(152f, 48f), PointF(282f, 78f))
        val SKEWS = floatArrayOf(-0.25f, 0.1f, 0.25f)
        const val CARD_WIDE = 92f
        const val CARD_HIGH = 46f

        /** The two piles of biscuits on the bar, their places once won, and how many each ends up with. */
        val PILES = floatArrayOf(-128f, -66f)
        const val WON_X = 162f
        const val PILE = 5
        const val LASTS_S = 1f

        fun path(build: Path.() -> Unit) = Path().apply(build)

        /** Two sets of lines across the back of a card, each cut where it leaves it. */
        fun lattice(wide: Float, high: Float) = path {
            val right = wide / 2 - high * 0.11f - 3
            val low = high / 2 - high * 0.11f - 3
            var x = -right - 2 * low + high * 0.13f
            while (x < right) {
                val from = maxOf(x, -right)
                val to = minOf(x + 2 * low, right)
                for (way in listOf(-1f, 1f)) {
                    moveTo(from, way * (from - x - low))
                    lineTo(to, way * (to - x - low))
                }
                x += high * 0.26f
            }
        }

        val EAR = path { moveTo(-46f, -12f); quadTo(-52f, -46f, -46f, -66f); quadTo(-22f, -58f, -6f, -38f); close() }
        val INNER_EAR = path { moveTo(-39f, -32f); quadTo(-41f, -46f, -39f, -54f); quadTo(-29f, -49f, -21f, -41f); close() }
        val FOX_FACE = path {
            moveTo(0f, -46f)
            cubicTo(28f, -46f, 48f, -38f, 50f, -12f)
            lineTo(62f, 10f)
            cubicTo(44f, 18f, 32f, 42f, 0f, 42f)
            cubicTo(-32f, 42f, -44f, 18f, -62f, 10f)
            lineTo(-50f, -12f)
            cubicTo(-48f, -38f, -28f, -46f, 0f, -46f)
            close()
        }
        val MUZZLE = path {
            moveTo(-60f, 9f)
            cubicTo(-36f, 2f, -18f, 4f, -10f, 8f)
            quadTo(0f, 0f, 10f, 8f)
            cubicTo(18f, 4f, 36f, 2f, 60f, 9f)
            cubicTo(44f, 18f, 32f, 42f, 0f, 42f)
            cubicTo(-32f, 42f, -44f, 18f, -60f, 9f)
            close()
        }
        val SHOULDERS = path { moveTo(-52f, 110f); cubicTo(-52f, 52f, -34f, 30f, 0f, 30f); cubicTo(34f, 30f, 52f, 52f, 52f, 110f); close() }
        val CHEST = path { moveTo(-20f, 110f); quadTo(-26f, 60f, 0f, 30f); quadTo(26f, 60f, 20f, 110f); close() }
        val LAUGH = path { moveTo(-15f, 22f); quadTo(0f, 26f, 15f, 20f); quadTo(12f, 37f, 0f, 37f); quadTo(-12f, 37f, -15f, 22f); close() }
        val SMIRK = path { moveTo(-13f, 26f); quadTo(4f, 35f, 16f, 20f) }
        val POUT = path { moveTo(-11f, 32f); quadTo(0f, 22f, 11f, 32f) }
        val OWL_BODY = path {
            moveTo(-54f, 110f)
            cubicTo(-62f, 30f, -60f, -30f, -50f, -58f)
            quadTo(-34f, -46f, 0f, -46f)
            quadTo(34f, -46f, 50f, -58f)
            cubicTo(60f, -30f, 62f, 30f, 54f, 110f)
            close()
        }
        val CROWN = path { moveTo(-28f, -48f); cubicTo(-30f, -88f, 30f, -88f, 28f, -48f); close() }
        val BAND = path { moveTo(-28f, -48f); lineTo(-27f, -60f); lineTo(27f, -60f); lineTo(28f, -48f); close() }
        val OWL_BEAK = path { moveTo(-9f, 2f); quadTo(0f, -5f, 9f, 2f); lineTo(0f, 20f); close() }
        val GOOSE_HEAD = path {
            moveTo(-26f, 2f)
            cubicTo(-26f, -24f, 8f, -26f, 20f, -12f)
            cubicTo(26f, -4f, 26f, 8f, 18f, 13f)
            cubicTo(4f, 22f, -26f, 22f, -26f, 2f)
            close()
        }
        val BEAK = path { moveTo(17f, -12f); cubicTo(30f, -12f, 44f, -4f, 54f, 4f); quadTo(36f, 8f, 18f, 5f); close() }
        val JAW = path { moveTo(18f, 5f); quadTo(34f, 9f, 46f, 7f); quadTo(36f, 16f, 17f, 13f); close() }
    }

    /** How much of the card is seen, how full the bar is, and how much they sulk: all from 0 to 1. */
    private var seen = 1f
    private var pot = 0f
    private var sulk = 0f

    /** Seconds they still chew. */
    private var chewing = 0f
    private var won = 0f

    /** Where a finger hides the card from them, if one does, and how far they have leaned to look round it. */
    var covered: Float? = null
    private var round = 0f

    /** Seconds each still looks innocent, and still holds its card tight. */
    private val innocent = FloatArray(3)
    private val tight = FloatArray(3)
    private val at = Array(3) { PointF() }
    private val neck = Path()
    private val small = lattice(CARD_WIDE, CARD_HIGH)
    private val large = lattice(CardGame.WIDE, CardGame.HIGH)

    private val time get() = back.time

    fun step(seconds: Float, seen: Float, pot: Float, won: Float) {
        this.seen = seen
        chewing = if (pot < this.pot) 0.25f else (chewing - seconds).coerceAtLeast(0f)
        this.pot = pot
        this.won = won
        sulk = sulk.towards(if (won > 0) 1f else 0f, 9f, seconds)
        round = round.towards(covered?.let { if (it < 0) 1f else -1f } ?: 0f, 9f, seconds)
        for (who in 0..2) {
            innocent[who] = (innocent[who] - seconds).coerceAtLeast(0f)
            tight[who] = (tight[who] - seconds).coerceAtLeast(0f)
            place(who)
        }
    }

    /** While the card turns up, they stretch to see over it; then they sit back. */
    private fun place(who: Int) {
        val stretch = sin(seen * PI.toFloat()) * 20 + abs(round) * 16
        val side = if (who == FOX) 1 else -1
        val near = (18 * seen + round * 26) * (1 - sulk) - 12 * sulk
        val jolt = if (isLaughing(who)) abs(sin(time * 15 + who)) * 5 else 0f
        val shy = (innocent[who] * 4).coerceAtMost(1f)
        if (who == GOOSE) {
            at[who].set(26f + round * 46 + shy * 34 - 8 * sulk, -64f - stretch * 1.3f - (1 - seen) * 46 - shy * 34 + jolt + sin(time * 1.3f) * 5 * seen + sulk * 38)
        } else {
            at[who].set(SEATS[who] + side * near * (1 - shy) - side * 8 * shy, -76f - stretch * (1 - shy) + jolt + 12 * sulk + sin(time * 1.7f + who) * 1.5f)
        }
    }

    private fun isLaughing(who: Int) = seen > 0.6f && innocent[who] == 0f && tight[who] == 0f && won == 0f && sin(time * 1.5f + who * 2.1f) > 0.1f

    /** Whoever is touched looks elsewhere; who owns the card that is, holds it. */
    fun touch(finger: PointF): Boolean {
        for (who in 0..2) {
            if (abs(finger.x - CARDS[who].x) < CARD_WIDE / 2 + 8 && abs(finger.y - CARDS[who].y) < CARD_HIGH / 2 + 10) {
                tight[who] = LASTS_S
                return true
            }
        }
        val who = (0..2).minBy { hypot(finger.x - at[it].x, finger.y - at[it].y) }
        if (hypot(finger.x - at[who].x, finger.y - at[who].y) > 75) return false
        innocent[who] = LASTS_S
        return true
    }

    // The players

    fun Canvas.heads() {
        goose()
        fox()
        owl()
        for (who in 0..2) if (innocent[who] > 0) whistle(at[who], 1 - innocent[who] / LASTS_S)
    }

    /** A thin blank around each part tells it from the next, whatever the look. */
    private fun Canvas.part(path: Path, colour: Int) {
        drawPath(path, back.line(back.ground, 7f))
        drawPath(path, back.solid(colour))
    }

    private fun Canvas.fox() = withTranslation(at[FOX].x, at[FOX].y) {
        part(SHOULDERS, back.fill)
        part(CHEST, back.ink)
        withRotation(7 * seen * (1 - sulk) + round * 8 - innocent[FOX].coerceAtMost(0.3f) * 30) {
            for (side in listOf(1f, -1f)) withScale(side, 1f) {
                withRotation(-46 * sulk - 8 * (1 - seen), -28f, -28f) {
                    part(EAR, back.fill)
                    drawPath(INNER_EAR, back.solid(back.ground))
                }
            }
            part(FOX_FACE, back.fill)
            drawPath(MUZZLE, back.line(back.ground, 4f))
            drawPath(MUZZLE, back.solid(back.ink))
            drawOval(-8f, 8f, 8f, 18f, back.solid(back.ground))
            mouth(FOX)
            for (side in listOf(-1f, 1f)) eye(FOX, side * 21, -14f, 10f, back.ink, 4.5f, side)
        }
    }

    private fun Canvas.mouth(who: Int) = when {
        innocent[who] > 0 -> drawCircle(0f, 29f, 4f, back.solid(back.ground))
        sulk > 0.5f || seen < 0.35f -> drawPath(POUT, back.line(back.ground, 4f))
        isLaughing(who) -> drawPath(LAUGH, back.solid(back.ground))
        else -> drawPath(SMIRK, back.line(back.ground, 4f))
    }

    private fun Canvas.owl() = withTranslation(at[OWL].x, at[OWL].y) {
        part(OWL_BODY, back.shade(0.48f))
        for (row in 0..1) for (feather in -1..1) {
            val x = feather * 22f + row * 11 - 5
            val y = 42f + row * 14
            drawLine(x - 5, y, x, y + 5, back.line(back.ground, 3.5f))
            drawLine(x, y + 5, x + 5, y, back.line(back.ground, 3.5f))
        }
        withRotation(-6 * seen * (1 - sulk) + round * 8 + innocent[OWL].coerceAtMost(0.3f) * 30) {
            for (side in listOf(-1f, 1f)) drawCircle(side * 22, -14f, 26f, back.solid(back.shade(0.85f)))
            for (side in listOf(-1f, 1f)) eye(OWL, side * 22, -14f, 17f, back.fill, 8f, side)
            val open = beak(OWL)
            withTranslation(0f, open * 0.25f) { part(OWL_BEAK, back.shade(0.3f)) }
            part(OWL_BEAK, back.fill)
            // Its hat comes down with its hopes
            withTranslation(0f, 22 * sulk - (if (isLaughing(OWL)) abs(sin(time * 15)) * 4 else 0f)) {
                part(CROWN, back.shade(0.3f))
                drawPath(BAND, back.solid(back.fill))
                drawLine(-40f, -47f, 40f, -47f, back.line(back.ground, 14f))
                drawLine(-40f, -47f, 40f, -47f, back.line(back.shade(0.3f), 8f))
            }
        }
    }

    private fun Canvas.goose() {
        val head = at[GOOSE]
        val seat = SEATS[GOOSE]
        neck.rewind()
        neck.moveTo(seat, 40f)
        neck.cubicTo(seat + 26, -60f, head.x + 92 - 30 * sulk, head.y - 78 + 20 * sulk, head.x + 6, head.y)
        drawOval(seat - 34, -36f, seat + 62, 60f, back.line(back.ground, 7f))
        drawPath(neck, back.line(back.ground, 37f))
        drawOval(seat - 34, -36f, seat + 62, 60f, back.solid(back.ink))
        drawPath(neck, back.line(back.ink, 30f))
        // Its scarf
        withTranslation(seat + 8, -40f) {
            drawLine(-16f, 0f, 18f, 2f, back.line(back.ground, 21f))
            drawLine(14f, 2f, 28f, 22f, back.line(back.ground, 20f))
            drawLine(14f, 2f, 28f, 22f, back.line(back.fill, 13f))
            drawLine(-16f, 0f, 18f, 2f, back.line(back.fill, 14f))
        }
        val shy = (innocent[GOOSE] * 4).coerceAtMost(1f)
        withTranslation(head.x, head.y) {
            withScale(if (shy > 0.5f) 1.15f else -1.15f, 1.15f) {
                withRotation(if (shy > 0.5f) -14f else 46 * seen * (1 - sulk) + 8) {
                    withRotation(beak(GOOSE), 18f, 6f) { part(JAW, back.shade(0.6f)) }
                    part(BEAK, back.fill)
                    drawPath(GOOSE_HEAD, back.solid(back.ink))
                    eye(GOOSE, 2f, -2f, 9f, back.ink, 4.5f, 1f)
                }
            }
        }
    }

    private fun beak(who: Int) = when {
        innocent[who] > 0 -> 8f
        isLaughing(who) -> 8 + abs(sin(time * 15 + who)) * 18
        else -> 0f
    }

    /** It looks at the card, and from closer as it vanishes; the brow says what it thinks of it. */
    private fun Canvas.eye(who: Int, x: Float, y: Float, size: Float, colour: Int, pupil: Float, side: Float) = withTranslation(x, y) {
        val isShut = (time * 0.31f + who * 0.37f) % 1 < 0.035f
        if (isShut) {
            drawLine(-size + 2, 0f, size - 2, 0f, back.line(back.ground, 4f))
            return@withTranslation
        }
        drawCircle(0f, 0f, size, back.solid(back.ground))
        drawCircle(0f, 0f, size - 2.5f, back.solid(colour))
        val far = size - 2 - pupil
        val inwards = when (who) { FOX -> 1f; OWL -> -1f; else -> 0.9f }
        val (lookX, lookY) = when {
            innocent[who] > 0 -> -inwards * 0.5f to -0.9f
            tight[who] > 0 -> -inwards * 0.3f to 0.95f
            sulk > 0.5f -> -inwards * 0.8f to 0.5f
            else -> inwards * (0.75f - round * 0.3f) to 0.3f + 0.4f * seen
        }
        drawCircle(lookX * far, lookY * far, pupil + (1 - seen) * 1.2f, back.solid(back.ground))
        // Sly, then worried, then cross
        val tilt = when {
            innocent[who] > 0 -> -6f
            tight[who] > 0 -> 24f
            else -> 16 * seen * (1 - sulk) - 22 * (1 - seen) - 20 * sulk
        } * if (who == GOOSE) 0.5f else side
        val height = -size - (if (innocent[who] > 0) 9f else if (who == GOOSE) 0f else 2f + (1 - seen) * 5)
        withRotation(tilt, 0f, height) {
            drawLine(-size * 0.75f, height, size * 0.75f, height, back.line(back.ground, 4.5f))
        }
    }

    private fun Canvas.whistle(from: PointF, age: Float) {
        val x = from.x + sin(age * 9) * 5 + 52 + age * 14
        val y = from.y - 18 - age * 34
        val colour = back.fill.faded(sin(age * PI.toFloat()))
        drawOval(x - 6, y - 4, x + 5, y + 4, back.solid(colour))
        drawLine(x + 4, y, x + 4, y - 20, back.line(colour, 3f))
        drawLine(x + 4, y - 20, x + 12, y - 14, back.line(colour, 3f))
    }

    // The table

    fun Canvas.table(top: Float) {
        val edges = front.edges
        drawRect(edges.left, top, edges.right, edges.bottom, front.solid(front.shade(0.09f)))
        for (who in 0..2) {
            val hold = (tight[who] * 4).coerceAtMost(1f)
            val card = CARDS[who]
            val shiver = if (hold > 0) sin(time * 50) * 2 * hold else 0f
            withTranslation(card.x + shiver, card.y - hold * 10) { withSkew(SKEWS[who], 0f) { cardBack(CARD_WIDE, CARD_HIGH) } }
            arm(who, card.x + shiver, card.y - hold * 10, hold)
        }
    }

    /** Over the bar, down to its card. */
    private fun Canvas.arm(who: Int, x: Float, y: Float, hold: Float) {
        val from = when (who) { FOX -> at[FOX].x - 26; GOOSE -> SEATS[GOOSE] + 42; else -> at[OWL].x + 30 }
        val colour = when (who) { FOX -> front.fill; GOOSE -> front.ink; else -> front.shade(0.48f) }
        val paw = if (who == FOX) front.ink else colour
        val tapping = if (hold == 0f) (sin(time * 6 + who * 2) - 0.6f).coerceAtLeast(0f) * 8 else 0f
        val toX = x + (from - x) * 0.35f
        val toY = y - 6 + hold * 6 - tapping
        drawLine(from, -6f, toX, toY, front.line(front.ground, 29f))
        drawLine(from, -6f, toX, toY, front.line(colour, 22f))
        drawOval(toX - 15 - hold * 4, toY - 9, toX + 15 + hold * 4, toY + 13, front.line(front.ground, 5f))
        drawOval(toX - 15 - hold * 4, toY - 9, toX + 15 + hold * 4, toY + 13, front.solid(paw))
        for (finger in -1..1 step 2) drawLine(toX + finger * 5, toY + 4, toX + finger * 5, toY + 11, front.line(front.ground, 3f))
    }

    fun Canvas.cardPaper(wide: Float, high: Float) {
        val round = high * 0.1f
        drawRoundRect(-wide / 2, -high / 2, wide / 2, high / 2, round, round, front.line(front.ground, 6f))
        drawRoundRect(-wide / 2, -high / 2, wide / 2, high / 2, round, round, front.solid(front.ink))
    }

    /** The same lattice on all of them, that of the player included. */
    fun Canvas.cardBack(wide: Float, high: Float) {
        cardPaper(wide, high)
        val rim = high * 0.11f
        val right = wide / 2 - rim
        val low = high / 2 - rim
        drawRoundRect(-right, -low, right, low, 3f, 3f, front.solid(front.ground))
        drawRoundRect(-right + 1.5f, -low + 1.5f, right - 1.5f, low - 1.5f, 3f, 3f, front.solid(front.fill))
        drawPath(if (wide == CARD_WIDE) small else large, front.line(front.ground, 2.5f))
    }

    /** They pile up with the bar. Won, they jump over to the card of the player. */
    fun Canvas.biscuits(middle: Float) {
        crumbs(middle)
        for (pile in 0..1) {
            val count = 2 + ((PILE - 2) * pot + 0.01f).toInt()
            for (rank in 0 until count) {
                val way = ((won - 0.12f - (count - rank) * 0.07f) / 0.4f).coerceIn(0f, 1f)
                val toX = if (pile == 0) -WON_X else WON_X
                val x = PILES[pile] + (toX - PILES[pile]) * way + if (rank % 2 == 0) 1.5f else -1.5f
                val from = -18f - rank * 17
                val to = middle + 54 - (count - 1 - rank) * 17
                biscuit(x, from + (to - from) * way - sin(way * PI.toFloat()) * 50, isBitten = way == 0f && rank == count - 1)
            }
        }
    }

    private fun Canvas.biscuit(x: Float, y: Float, isBitten: Boolean) {
        val right = if (isBitten) x + 7 else x + 26
        drawRoundRect(x - 29, y - 11, right + 3, y + 11, 7f, 7f, front.solid(front.ground))
        drawRoundRect(x - 23, y - 4, right - 3, y + 4, 1f, 1f, front.solid(front.fill))
        drawRoundRect(x - 26, y - 8.5f, right, y - 2.5f, 3f, 3f, front.solid(front.shade(0.72f)))
        drawRoundRect(x - 26, y + 2.5f, right, y + 8.5f, 3f, 3f, front.solid(front.shade(0.72f)))
    }

    /** They eat what they can, as long as the card is seen. */
    private fun Canvas.crumbs(middle: Float) {
        if (chewing == 0f || seen < 0.5f) return
        for (crumb in 0..5) {
            val age = (time * 1.9f + crumb * 0.37f) % 1
            val x = (if (crumb % 2 == 0) at[FOX].x + 4 else at[GOOSE].x - 30) + sin(crumb * 2.4f) * (6 + age * 20)
            drawCircle(x, at[if (crumb % 2 == 0) FOX else GOOSE].y + 34 + age * age * middle * 0.5f, 3f, front.solid(front.shade(0.72f).faded(1 - age * age)))
        }
    }
}
