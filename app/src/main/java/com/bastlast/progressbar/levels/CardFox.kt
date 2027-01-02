package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.sin

/** The one the player of [CardGame] plays against: across the table, which is the bar, both paws on his card. */
internal class CardFox(private val scene: Scene) {
    private companion object {
        const val SIZE = 1.35f
        const val CARD_Y = 51f
        val EAR = told("M -46 -12 Q -52 -46 -46 -66 Q -22 -58 -6 -38 Z")
        val INNER_EAR = told("M -39 -32 Q -41 -46 -39 -54 Q -29 -49 -21 -41 Z")
        val FACE = told("M 0 -46 C 28 -46 48 -38 50 -12 L 62 10 C 44 18 32 42 0 42 C -32 42 -44 18 -62 10 L -50 -12 C -48 -38 -28 -46 0 -46 Z")
        val MUZZLE = told("M -60 9 C -36 2 -18 4 -10 8 Q 0 0 10 8 C 18 4 36 2 60 9 C 44 18 32 42 0 42 C -32 42 -44 18 -60 9 Z")
        val SHOULDERS = told("M -62 110 C -62 52 -40 28 0 28 C 40 28 62 52 62 110 Z")
        val CHEST = told("M -22 110 Q -28 60 0 28 Q 28 60 22 110 Z")
        val LAUGH = told("M -15 22 Q 0 26 15 20 Q 12 37 0 37 Q -12 37 -15 22 Z")
        val SMIRK = told("M -13 26 Q 4 35 16 20")
        val DOUBT = told("M -12 29 Q -6 24 0 29 Q 6 34 12 29")
        val POUT = told("M -11 32 Q 0 22 11 32")
    }

    /** How much of the card of the player he sees, how far he has pushed his own, and how near he creeps: from 0 to 1. */
    private var seen = 1f
    private var pushes = 0f
    private var creeps = 0f

    /** Both cards are turned up: from 0 to 1, what he makes of it. */
    private var beaten = 0f
    private var isShowing = false
    var cardTurned = 180f
        private set

    /** Where a finger hides the card from him, if one does, and how far he has leaned to look round it. */
    var covered: Float? = null
    private var round = 0f

    /** Seconds he still holds his card tighter. */
    var tight = 0f

    /** He has had a look: no need to play any more. */
    var hasThrown = false
    private val at = PointF(0f, -66f)
    private val time get() = scene.time

    fun step(seconds: Float, seen: Float, pushes: Float, isShowing: Boolean, creeps: Float) {
        this.seen = seen
        this.pushes = this.pushes.towards(pushes, 8f, seconds)
        this.isShowing = isShowing
        this.creeps = this.creeps.towards(creeps, 10f, seconds)
        beaten = beaten.towards(if (isShowing) 1f else 0f, 7f, seconds)
        cardTurned = cardTurned.towards(if (isShowing) 0f else 180f, 9f, seconds)
        round = round.towards(covered?.let { if (it < 0) 1f else -1f } ?: 0f, 9f, seconds)
        tight = (tight - seconds).coerceAtLeast(0f)
        // He stretches to see over the card as it turns up, then sits back
        val over = sin(seen * 3.14f) * 14 + abs(round) * 8
        at.set(round * 62 + if (seen < 0.3f) sin(time * 1.4f) * 7 * (1 - creeps) else 0f, -66f - over + 5 * seen * (1 - beaten) + 10 * creeps + 6 * beaten + if (isLaughing) abs(sin(time * 15)) * 4 else 0f)
    }

    private val isLaughing get() = seen > 0.6f && !isShowing && tight == 0f && sin(time * 1.5f) > 0.1f

    fun isOnHisCard(finger: PointF) = abs(finger.x) < 74 && abs(finger.y - CARD_Y) < 44

    private fun Canvas.part(path: Path, colour: Int) {
        drawPath(path, scene.line(scene.ground, 6f))
        drawPath(path, scene.solid(colour))
    }

    /** Behind the table. */
    fun Canvas.body() = withTranslation(at.x, at.y) {
        scale(SIZE + creeps * 0.12f, SIZE + creeps * 0.12f)
        part(SHOULDERS, scene.fill)
        part(CHEST, scene.ink)
        withRotation(round * 9 + (if (seen < 0.3f && !isShowing) sin(time * 1.4f) * 4 else 0f), 0f, 30f) {
            for (side in listOf(1f, -1f)) withScale(side, 1f) {
                withRotation(-50 * beaten, -28f, -28f) {
                    part(EAR, scene.fill)
                    drawPath(INNER_EAR, scene.solid(scene.ground))
                }
            }
            part(FACE, scene.fill)
            drawPath(MUZZLE, scene.line(scene.ground, 4f))
            drawPath(MUZZLE, scene.solid(scene.ink))
            drawOval(-8f, 8f, 8f, 18f, scene.solid(scene.ground))
            when {
                beaten > 0.4f -> drawPath(POUT, scene.line(scene.ground, 4f))
                seen < 0.35f -> drawPath(DOUBT, scene.line(scene.ground, 3.5f))
                isLaughing -> drawPath(LAUGH, scene.solid(scene.ground))
                else -> drawPath(SMIRK, scene.line(scene.ground, 4f))
            }
            for (side in listOf(-1f, 1f)) eye(side)
        }
    }

    /** On the card of the player, as long as he sees it; then here and there. One is enough to peep. */
    private fun Canvas.eye(side: Float) = withTranslation(side * 21, -14f) {
        if (time * 0.31f % 1 < 0.035f || creeps > 0.1f && side < 0) {
            drawLine(-8f, 0f, 8f, 0f, scene.line(scene.ground, 4f))
            return@withTranslation
        }
        val size = 10.5f + creeps * 3
        drawCircle(0f, 0f, size, scene.solid(scene.ground))
        drawCircle(0f, 0f, size - 2.5f, scene.solid(scene.ink))
        val x = if (beaten > 0.4f) -3f * side else if (seen < 0.3f && creeps < 0.1f) sin(time * 1.4f) * 4 else -round * 3
        drawCircle(x, if (beaten > 0.4f || seen < 0.3f && creeps < 0.1f) 1f else 3.5f, 4.5f, scene.solid(scene.ground))
        val tilt = side * (16 * seen * (1 - beaten) - 20 * (1 - seen) - 22 * beaten)
        withRotation(tilt, 0f, -13f) { drawLine(-8f, -13f - (1 - seen) * 4, 8f, -13f - (1 - seen) * 4, scene.line(scene.ground, 4.5f)) }
    }

    /** Over the table: his card, and both paws on it, which let go once it is turned. */
    fun Canvas.paws(card: Canvas.() -> Unit) {
        val hold = (tight * 4).coerceAtMost(1f)
        val y = CARD_Y + pushes * 10 - hold * 7
        withTranslation(if (hold > 0) sin(time * 50) * 2 * hold else 0f, y) {
            if (hasThrown) {
                translate(150f, 8f)
                rotate(38f)
            }
            card()
        }
        for (side in listOf(-1f, 1f)) {
            val from = at.x * 0.5f + side * 76
            val toX = side * (62 - hold * 16 + beaten * 34)
            // He drums with his fingers, for want of knowing
            val drum = if (seen < 0.3f && !isShowing && side > 0) abs(sin(time * 9)) * 6 else 0f
            val toY = y - 2 - drum - beaten * 12
            drawLine(from, -4f, toX, toY, scene.line(scene.ground, 33f))
            drawLine(from, -4f, toX, toY, scene.line(scene.fill, 26f))
            drawOval(toX - 20, toY - 11, toX + 20, toY + 17, scene.line(scene.ground, 5f))
            drawOval(toX - 20, toY - 11, toX + 20, toY + 17, scene.solid(scene.ink))
            for (finger in -1..1 step 2) drawLine(toX + finger * 6.5f, toY + 5, toX + finger * 6.5f, toY + 14, scene.line(scene.ground, 3f))
        }
    }
}

/** The back of a card: the same lattice on both, each of its size. */
internal class CardBack(private val scene: Scene, wide: Float, high: Float) {
    private val right = wide / 2 - high * 0.11f
    private val low = high / 2 - high * 0.11f
    private val lattice = Path().apply {
        var x = -right - 2 * low + 10
        while (x < right) {
            val from = maxOf(x, -right)
            val to = minOf(x + 2 * low, right)
            for (way in listOf(-1f, 1f)) {
                moveTo(from, way * (from - x - low))
                lineTo(to, way * (to - x - low))
            }
            x += 20
        }
    }

    fun Canvas.paint() {
        drawRoundRect(-right, -low, right, low, 3f, 3f, scene.solid(scene.fill))
        drawPath(lattice, scene.line(scene.ground, 2.5f).apply { strokeCap = Paint.Cap.BUTT })
        drawRoundRect(-right, -low, right, low, 3f, 3f, scene.line(scene.ground, 2f).apply { strokeCap = Paint.Cap.ROUND })
    }
}
