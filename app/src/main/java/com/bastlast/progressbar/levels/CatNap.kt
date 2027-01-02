package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.isCalm
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** The drawing of [AroundTheScreen]: a mouse and its little ones, a cheese, and a fat cat asleep on its back. */
internal class CatNap(private val scene: Scene) {
    private class Crumb(var x: Float, var y: Float, var speedX: Float, var speedY: Float)

    /** The mouse: where it is, the side it looks at, how fast it goes, and how much of each thing it is doing, from 0 to 1. */
    var x = 0f
    var isFacingRight = true
    var pace = 0f
    var skid = 0f
    var fright = 0f
    var jump = 0f
    var nibble = 0f
    var isCarrying = false

    /** Pieces gone from the cheese, and brought home. */
    var taken = 0
    var stored = 0

    /** Seconds the cat still keeps an eye open. */
    var look = 0f
    var isSnoring = true
    private var eye = 0f
    private var bubble = 0f

    /** How far it has moved in its sleep. */
    private var turned = 0f
    private var twitch = 9f
    private var wobble = 9f
    private var blink = 9f
    private var steps = 0f
    private val crumbs = mutableListOf<Crumb>()
    private val dust = mutableListOf<Crumb>()
    private var nextDust = 0f
    private val path = Path()

    private val hole get() = -scene.reach + 50
    private val cheese get() = scene.reach - 84

    /** In front of its hole, and behind the cheese. */
    val home get() = hole + 66
    val table get() = scene.reach - 8

    /** Where the cat stops it, from either side. */
    fun barrier(isOnTheRight: Boolean) = if (isOnTheRight) 206f else -190f

    fun tease(finger: PointF) {
        when {
            abs(finger.x - hole) < 44 && finger.y > FLOOR - 90 -> blink = 0f
            abs(finger.x - cheese) < 56 && finger.y > FLOOR - 90 -> {
                wobble = 0f
                crumbs += Crumb(cheese - 30, TOP - 40, -30f, -60f)
            }
            abs(finger.x) < 180 && finger.y > FLOOR - 150 -> {
                twitch = 0f
                bubble = 0f
            }
        }
    }

    fun step(seconds: Float) {
        val time = scene.time
        look = max(0f, look - seconds)
        eye = eye.towards(if (look > 0) 1f else 0f, 18f, seconds)
        turned = turned.towards(if (stored > 0) 1f else 0f, 3f, seconds)
        // A bubble at its nose, as large as it breathes; none when it holds its breath
        bubble = if (isSnoring && look == 0f) bubble.towards(0.3f + 0.7f * breath(time), 5f, seconds) else bubble.towards(0f, 30f, seconds)
        twitch += seconds
        wobble += seconds
        blink += seconds
        steps += pace * seconds * 0.07f
        if (skid > 0.3f || pace > 500) {
            nextDust -= seconds
            if (nextDust < 0) {
                nextDust = 0.05f
                dust += Crumb(x, TOP - 3, 0f, 0f)
            }
        }
        dust.forEach { it.speedY += seconds / 0.45f }
        dust.removeAll { it.speedY > 1 }
        if (stored == 2 && crumbs.size < 6) crumbs += Crumb(hole + 10, TOP - 20, (crumbs.size % 3 - 1) * 50f, -90f)
        crumbs.forEach {
            it.speedY += 500 * seconds
            it.x += it.speedX * seconds
            it.y += it.speedY * seconds
        }
        crumbs.removeAll { it.y > TOP }
    }

    private fun breath(time: Float) = (1 - cos(time * 2 * PI.toFloat() / BREATH_SECONDS)) / 2

    fun draw(canvas: Canvas) = canvas.run {
        room()
        withTranslation(hole, TOP) { doorway() }
        withTranslation(cheese, TOP) { cheese() }
        for (puff in dust) drawCircle(puff.x, puff.y - puff.speedY * 8, 3 + puff.speedY * 6, scene.solid(scene.ink.faded(0.3f * (1 - puff.speedY))))
        withTranslation(8f, TOP) { scale(0.95f, 0.95f); cat() }
        for (crumb in crumbs) drawCircle(crumb.x, crumb.y, 3f, scene.solid(scene.fill))
        // What leaves by an edge comes in by the other
        if (stored < 2) for (around in -1..1) withTranslation(x + around * scene.edges.width(), TOP) { mouse() }
    }

    private fun Canvas.room() {
        val edges = scene.edges
        drawRect(edges.left, TOP - 78, edges.right, TOP, scene.solid(scene.shade(0.1f)))
        drawRect(edges.left, TOP - 84, edges.right, TOP - 76, scene.solid(scene.shade(0.2f)))
        drawLine(edges.left, TOP - 66, edges.right, TOP - 66, scene.line(scene.shade(0.16f), 2f))
        // The floor goes on where the bar stops
        for ((from, to) in listOf(edges.left - 9 to -scene.reach - 5, scene.reach + 5 to edges.right + 9)) drawRoundRect(from, TOP, to, FLOOR + 8, 6f, 6f, scene.solid(scene.track))
        drawRect(edges.left, FLOOR + 14, edges.right, edges.bottom, scene.solid(scene.shade(0.07f)))
        for (beam in -4..4) drawLine(beam * 100f + 50, FLOOR + 24, beam * 100f + 50, edges.bottom, scene.line(scene.shade(0.14f), 3f))
    }

    /** Its little ones are behind it: that is who the cheese is for. */
    private fun Canvas.doorway() {
        for ((more, colour) in listOf(6f to scene.shade(0.42f), 0f to scene.ground)) {
            path.rewind()
            path.moveTo(-37 - more, 0f)
            path.lineTo(-37 - more, -34f)
            path.cubicTo(-37 - more, -70 - more * 1.3f, 37 + more, -70 - more * 1.3f, 37 + more, -34f)
            path.lineTo(37 + more, 0f)
            path.close()
            drawPath(path, scene.solid(colour))
        }
        if (stored == 0) {
            // Only eyes, when one knocks or when it is quiet
            val isSeen = blink < 1.6f || scene.time % 6f < 1.2f
            val isShut = blink in 0.5f..0.62f || blink in 0.85f..0.97f
            if (isSeen && !isShut) for (child in listOf(-15f, 11f)) for (side in listOf(-4f, 4f)) drawCircle(child + side, -15f - child * 0.1f, 2.4f, scene.solid(scene.ink))
            return
        }
        val eats = if (isCalm) 0f else sin(scene.time * 17)
        if (stored == 2) withTranslation(-4f, -24 + eats) { scale(0.9f, 0.9f); mouse() }
        for ((index, child) in listOf(-20f, 20f).withIndex()) withTranslation(child, -11 + (if (index == 0) eats else -eats) * 1.2f) { child() }
        val pieces = if (stored == 2) listOf(-12f, 12f) else listOf(0f)
        pieces.forEach { withTranslation(it, -3f) { piece(0.9f) } }
    }

    private fun Canvas.child() {
        for (side in listOf(-1, 1)) {
            drawCircle(side * 8f, -8f, 6f, scene.solid(scene.ink))
            drawCircle(side * 8f, -8f, 3.4f, scene.solid(scene.fill))
        }
        drawOval(-10f, -9f, 10f, 9f, scene.solid(scene.ink))
        for (side in listOf(-1, 1)) drawCircle(side * 4f, -1f, 1.8f, scene.solid(scene.ground))
        drawCircle(0f, 4f, 2f, scene.solid(scene.fill))
    }

    private fun Canvas.piece(size: Float) {
        path.rewind()
        path.moveTo(-10 * size, 3 * size)
        path.lineTo(-10 * size, -9 * size)
        path.lineTo(11 * size, 3 * size)
        path.close()
        drawPath(path, scene.line(scene.ground, 6f))
        drawPath(path, scene.solid(scene.fill))
        drawPath(path, scene.line(scene.fill, 2f))
        drawCircle(-4 * size, -1 * size, 2.3f * size, scene.solid(scene.ground))
    }

    private fun Canvas.cheese() {
        val sway = if (wobble < 0.6f) sin(wobble * 32) * 5 * (1 - wobble / 0.6f) else nibble * sin(nibble * 30) * 2
        withRotation(sway, 0f, 0f) {
            val end = CUTS[taken]
            val high = -66 + (end + 48) * 0.5f
            path.rewind()
            path.moveTo(-48f, 0f)
            path.lineTo(-48f, -66f)
            path.lineTo(end, high)
            if (taken == 0) path.lineTo(end, 0f) else {
                // Toothmarks
                val third = -high / 3
                for (bite in 0 until 3) path.quadTo(end - 11, high + (bite + 0.5f) * third, end, high + (bite + 1) * third)
            }
            path.close()
            drawPath(path, scene.solid(scene.fill))
            drawPath(path, scene.line(scene.fill, 5f))
            drawLine(-46f, -50f, end - 2, high + 16, scene.line(scene.onFill.faded(0.3f), 3f))
            for ((holeX, holeY, size) in HOLES) if (holeX + size < end - 6) drawOval(holeX - size, holeY - size * 0.85f, holeX + size, holeY + size * 0.85f, scene.solid(scene.onFill.faded(0.55f)))
        }
    }

    /** It looks to the right, its feet at 0. */
    private fun Canvas.mouse() {
        val run = min(1f, pace / 500)
        val long = 1 + run * 0.16f - skid * 0.14f - jump * 0.08f
        val beat = if (run > 0.1f) abs(sin(steps)) * 4 * run else 0f
        withTranslation(0f, -jump * 26 - beat) {
            scale((if (isFacingRight) 1.15f else -1.15f) * long, 1.15f / long)
            withRotation(-skid * 16 - run * 3, -14f, 0f) {
                val sniff = if (run < 0.1f && !isCalm) sin(scene.time * 9) * (if (scene.time % 2.6f < 1f) 1.3f else 0f) else 0f
                path.rewind()
                path.moveTo(-26f, -9f)
                path.cubicTo(-40f, -4f - fright * 20, -44f, -24f + sin(scene.time * 3) * 4 - fright * 12, -58f, -12f - fright * 26)
                drawPath(path, scene.line(scene.ground, 8f))
                drawPath(path, scene.line(scene.shade(0.65f), 4f))
                for ((index, foot) in listOf(-18f, -10f, 8f, 15f).withIndex()) {
                    val swing = if (skid > 0.3f) 9f else sin(steps * 1.6f + index * 1.7f) * 10 * run
                    drawLine(foot, -7f, foot + swing, -1f, scene.line(scene.shade(0.65f), 4.5f))
                }
                drawCircle(17f, -30f - fright * 3, 8f, scene.solid(scene.shade(0.6f)))
                body(5f, scene.ground)
                body(0f, scene.ink)
                drawCircle(7f, -30f - fright * 3, 12f, scene.solid(scene.ground))
                drawCircle(7f, -30f - fright * 3, 9.5f, scene.solid(scene.ink))
                drawCircle(7f, -30f - fright * 3, 6f, scene.solid(scene.fill))
                if (fright > 0.4f) {
                    drawCircle(21f, -19f, 5f, scene.solid(scene.ground))
                    drawCircle(22f, -19f, 1.7f, scene.solid(scene.ink))
                } else if (scene.time % 3.3f > 0.12f) drawCircle(21f, -18f + sniff, 2.3f, scene.solid(scene.ground))
                for (whisker in -1..1) drawLine(28f, -11f + sniff, 21f, -8f + whisker * 3 + sniff, scene.line(scene.shade(0.5f), 1.3f))
                drawCircle(34f, -13f + sniff, 3f, scene.solid(scene.fill))
                if (isCarrying) withTranslation(37f, -5f) { piece(1f) }
            }
        }
    }

    private fun Canvas.body(more: Float, colour: Int) {
        path.rewind()
        path.moveTo(-27f, -5f)
        path.cubicTo(-34f, -30f, -4f, -34f, 8f, -28f)
        path.cubicTo(20f, -30f, 28f, -20f, 34f, -13f)
        path.cubicTo(28f, -5f, 14f, -4f, 6f, -4f)
        path.close()
        if (more > 0) drawPath(path, scene.line(colour, more)) else drawPath(path, scene.solid(colour))
    }

    /** On its back, its belly up, which goes up and down as it snores. */
    private fun Canvas.cat() {
        val coat = scene.shade(0.36f)
        val white = scene.shade(0.88f)
        val breath = if (isSnoring && !isCalm) breath(scene.time) else 0.3f
        val up = 1 + breath * (0.05f + 0.03f * turned)
        val sway = if (isCalm) 0f else sin(scene.time * 1.1f) * 3
        // Its tail, along the floor
        path.rewind()
        path.moveTo(112f, -14f)
        path.cubicTo(150f, -4f, 168f, -10f, 166f, -36f - sway)
        drawPath(path, scene.line(coat, 17f))
        path.rewind()
        path.moveTo(167f, -25f - sway * 0.6f)
        path.lineTo(166f, -37f - sway)
        drawPath(path, scene.line(white, 16f))
        limb(112f, -50f * up, 150f, -76f * up, 148f + sway, -112f * up, coat, white)
        limb(-22f, -96f * up, -34f, -128f * up, -14f + sway, -138f * up, coat, white)
        path.rewind()
        path.moveTo(-112f, 0f)
        path.cubicTo(-128f, -84f * up, -66f, -122f * up, 2f, -124f * up)
        path.cubicTo(74f, -126f * up, 146f, -92f * up, 138f, -30f)
        path.cubicTo(136f, -8f, 126f, 0f, 112f, 0f)
        path.close()
        drawPath(path, scene.line(scene.ground, 7f))
        drawPath(path, scene.solid(coat))
        // The white of its belly
        path.rewind()
        path.moveTo(-78f, -88f * up)
        path.cubicTo(-52f, -132f * up, 58f, -134f * up, 82f, -88f * up)
        path.cubicTo(50f, -62f * up, -40f, -58f * up, -78f, -88f * up)
        drawPath(path, scene.solid(white))
        drawLine(12f, -86f * up, 20f, -82f * up, scene.line(coat, 3f))
        // Later in its sleep, this paw comes down and hangs over the edge
        fun fallen(high: Float, low: Float) = high + (low - high) * turned
        limb(fallen(70f, 56f), fallen(-74f * up, -36f), fallen(92f, 68f), fallen(-116f * up, -6f), fallen(74f - sway, 58f + sway * 0.6f), fallen(-140f * up, 30f), coat, white)
        limb(-64f, -84f * up, -74f, -118f * up, -52f - sway, -126f * up, coat, white)
        withTranslation(-112f, -44f) { head(coat, white) }
    }

    private fun Canvas.limb(fromX: Float, fromY: Float, kneeX: Float, kneeY: Float, toX: Float, toY: Float, coat: Int, white: Int) {
        path.rewind()
        path.moveTo(fromX, fromY)
        path.quadTo(kneeX, kneeY, toX, toY)
        drawPath(path, scene.line(scene.ground, 30f))
        drawPath(path, scene.line(coat, 23f))
        drawCircle(toX, toY, 12.5f, scene.solid(white))
    }

    /** Upside down, its ears on the floor. */
    private fun Canvas.head(coat: Int, white: Int) = withRotation(168f) {
        val flick = if (twitch < 0.7f) sin(twitch * 26) * 16 * (1 - twitch / 0.7f) else 0f
        for (side in listOf(-1, 1)) withRotation(if (side < 0) flick else 0f, side * 26f, -22f) {
            for ((more, colour) in listOf(7f to scene.ground, 3f to coat)) {
                path.rewind()
                path.moveTo(side * 8f, -28f)
                path.lineTo(side * 37f, -41f)
                path.lineTo(side * 38f, -10f)
                path.close()
                drawPath(path, scene.line(colour, more))
                if (more == 3f) drawPath(path, scene.solid(colour))
            }
            path.rewind()
            path.moveTo(side * 19f, -27f)
            path.lineTo(side * 33f, -35f)
            path.lineTo(side * 33f, -18f)
            path.close()
            drawPath(path, scene.solid(scene.fill))
        }
        drawOval(-47f, -37f, 47f, 37f, scene.solid(scene.ground))
        drawOval(-43f, -33f, 43f, 33f, scene.solid(coat))
        drawOval(-24f, 2f, 24f, 31f, scene.solid(white))
        drawOval(-7f, 1f, 7f, 10f, scene.solid(scene.fill))
        for (side in listOf(-1, 1)) {
            drawArc(side * 7f - 7, 8f, side * 7f + 7, 21f, 10f, 160f, false, scene.line(scene.ground, 2.6f))
            for (whisker in 0..1) drawLine(side * 24f, 12f + whisker * 7, side * 48f, 9f + whisker * 11, scene.line(scene.shade(0.6f), 2f))
        }
        // One eye only: the other goes on sleeping
        drawArc(8f, -18f, 26f, -2f, 20f, 140f, false, scene.line(white, 3.5f))
        if (eye > 0.15f) {
            drawOval(-30f, -8 - 12 * eye, -6f, -8 + 12 * eye, scene.solid(scene.fill))
            val to = if (x < 0) 1 else -1
            drawOval(-18f + to * 5 - 3.5f, -8 - 9.5f * eye, -18f + to * 5 + 3.5f, -8 + 9.5f * eye, scene.solid(scene.ground))
        } else {
            drawArc(-26f, -18f, -8f, -2f, 20f, 140f, false, scene.line(white, 3.5f))
        }
        if (bubble > 0.03f) {
            val size = bubble * (17 + 8 * turned)
            drawCircle(-8 - size * 0.8f, 8 + size * 0.8f, size, scene.solid(scene.ink.faded(0.25f)))
            drawCircle(-8 - size * 0.8f, 8 + size * 0.8f, size, scene.line(scene.ink, 2.6f))
        }
    }

    companion object {
        /** The middle of the bar, which is the floor, and its surface. */
        const val FLOOR = 148f
        private const val TOP = FLOOR - 8
        private const val BREATH_SECONDS = 3.2f

        /** Where the cheese stops, whole, then bitten once and twice. */
        private val CUTS = listOf(48f, 20f, -8f)
        private val HOLES = listOf(Triple(-28f, -24f, 9f), Triple(-4f, -16f, 6f), Triple(-16f, -42f, 5f), Triple(18f, -20f, 7f), Triple(-38f, -8f, 4f))
    }
}
