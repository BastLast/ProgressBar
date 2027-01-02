package com.bastlast.progressbar.workshop

import com.bastlast.progressbar.levels.Crayon
import com.bastlast.progressbar.levels.bend
import com.bastlast.progressbar.levels.curve
import com.bastlast.progressbar.levels.faded
import com.bastlast.progressbar.levels.from
import com.bastlast.progressbar.levels.through
import com.bastlast.progressbar.levels.to
import kotlin.math.max
import kotlin.math.sin

// The places of the game, for the levels of its players: so dark that a bar, a number and things are read anywhere on them.
// Drawn the same on iPhone, in DecorDrawing.swift.

/** One of them, as large as that and centred on 0. */
internal fun Crayon.decor(name: String, wide: Float, high: Float) {
    val right = wide / 2f
    val low = high / 2f
    clip(-right, -low, right, low) {
        when (name) {
            "meadow" -> meadowDecor(right, low)
            "sea" -> seaDecor(right, low)
            "street" -> streetDecor(right, low)
            "circus" -> circusDecor(right, low)
            "ice" -> iceDecor(right, low)
            "bedroom" -> bedroomDecor(right, low)
        }
    }
}

/** So many stars without order, always at the same places, down to [low]; some of them twinkle. */
private fun Crayon.stars(count: Int, right: Float, high: Float, low: Float) {
    each(count) { star ->
        val seen = 0.3f + 0.08f * mod(star, 3f) + either(mod(star, 4f) == 0f, 0.14f * sin(time * 1.6f + star), 0f)
        disc((mod(star * 0.5698f + 0.33f, 1f) * 2f - 1f) * right, high + mod(star * 0.7549f + 0.1f, 1f) * (low - high), 1.1f + mod(star, 3f) * 0.5f, shade(seen))
    }
}

/** The night over the sheep of the 8, without them. */
private fun Crayon.meadowDecor(right: Float, low: Float) {
    stars(26, right, -low + 12f, low * 0.1f)
    disc(right - 82f, -low + 62f, 27f, shade(0.34f))
    disc(right - 69f, -low + 53f, 23f, ground)
    // Hills one behind another, and a few trees
    oval(-right * 1.3f, low * 0.3f, right * 0.35f, low * 2.4f, shade(0.06f))
    each(4) { tree ->
        val x = -right * 0.72f + tree * 29f
        val y = low * 0.34f + 3f * sin(tree * 2.4f)
        line(x, y, x, y - 14f, shade(0.13f), 4f)
        disc(x, y - 22f, 13f - mod(tree, 2f) * 3f, shade(0.12f))
    }
    oval(-right * 0.5f, low * 0.42f, right * 1.5f, low * 2.4f, shade(0.1f))
    // The fence
    val grass = low - 34f
    line(-right, grass - 31f, right, grass - 31f, shade(0.16f), 6f)
    line(-right, grass - 13f, right, grass - 13f, shade(0.16f), 6f)
    each(19) { post ->
        val x = (post - 9f) * 58f
        fill(through(x - 5.5f, grass + 6f, x - 5.5f, grass - 41f, x, grass - 47f, x + 5.5f, grass - 41f, x + 5.5f, grass + 6f), shade(0.21f))
    }
    box(-right, grass, right, low, 0f, shade(0.14f))
    each(17) { tuft ->
        val x = (tuft - 8f) * 57f + 14f * sin(tuft * 3f)
        val y = grass + 3f + 15f * mod(tuft * 0.618f, 1f)
        val wind = 1.5f * sin(time * 1.3f + tuft)
        each(3) { blade -> line(x + blade * 4f, y, x + blade * 7f - 3f + wind, y - 10f - 2f * sin(blade * 1.6f), shade(0.24f), 2.4f) }
        if (mod(tuft, 4f) == 1f) { disc(x + 22f + wind, y - 9f, 3.4f, shade(0.34f)); line(x + 22f, y + 2f, x + 22f + wind, y - 6f, shade(0.24f), 2f) }
    }
    // Fireflies
    each(5) { one ->
        val x = (one - 2f) * right * 0.38f + 26f * sin(time * 0.5f + one * 2f)
        val y = low * 0.44f + 13f * sin(time * 0.8f + one * 1.7f)
        val glow = max(0f, sin(time * 1.1f + one * 1.9f))
        disc(x, y, 6f, fill.faded(0.12f * glow))
        disc(x, y, 2.2f, fill.faded(0.45f * glow))
    }
}

/** That of the castaway: his island, and a ship far away. */
private fun Crayon.seaDecor(right: Float, low: Float) {
    val horizon = low * 0.2f
    stars(22, right, -low + 12f, horizon - 30f)
    disc(-right + 92f, horizon, 42f, shade(0.16f))
    disc(-right + 92f, horizon, 32f, shade(0.24f))
    // A ship goes by, as slow as it is far
    val shipX = mod(time * 5f + right * 1.35f, right * 2f + 120f) - right - 60f
    at(shipX, horizon + 1f + sin(time * 1.3f), wide = 0.62f, high = 0.62f) {
        box(-14f, -64f, 2f, -40f, 3f, shade(0.28f))
        box(-38f, -42f, 26f, -20f, 5f, shade(0.22f))
        fill(from(-60f, -25f) { to(70f, -25f); bend(62f, -6f, 48f, 6f); to(-50f, 6f); close() }, shade(0.3f))
        each(4) { window -> disc(-28f + window * 15f, -32f, 3.6f, ground) }
        each(3) { puff ->
            val way = mod(time * 0.3f + puff / 3f, 1f)
            disc(-8f - way * 42f, -72f - way * 20f, 5f + way * 9f, shade(0.2f).faded(1f - way))
        }
    }
    box(-right, horizon, right, low, 0f, shade(0.07f))
    line(-right, horizon, right, horizon, shade(0.17f), 2f)
    // The light of the sun on the water
    each(4) { one ->
        val half = 26f - one * 5f + 4f * sin(time * 1.2f + one)
        line(-right + 92f - half, horizon + 9f + one * 10f, -right + 92f + half, horizon + 9f + one * 10f, shade(0.17f), 2.6f)
    }
    // Waves, the nearer the larger
    each(4) { row ->
        val y = horizon + 24f + row * (low - horizon - 24f) / 4f
        val size = 9f + row * 3.5f
        val drift = 10f * sin(time * 0.7f + row * 1.7f)
        each(9) { one ->
            val x = (one - 4f) * right * 0.27f + mod(row, 2f) * right * 0.13f + drift
            trace(from(x - size, y) { bend(x - size * 0.5f, y + size * 0.5f, x, y); bend(x + size * 0.5f, y + size * 0.5f, x + size, y) }, shade(0.13f + row * 0.015f), 2.6f)
        }
    }
    // The island, in its corner, and its palm tree
    val landX = right - 84f
    oval(landX - 118f, low - 27f, landX + 140f, low + 60f, shade(0.14f))
    oval(landX - 106f, low - 20f, landX + 140f, low + 60f, shade(0.23f))
    val topX = landX - 12f
    val topY = low - 118f
    trace(from(landX + 12f, low - 14f) { bend(landX + 6f, low - 70f, topX, topY) }, shade(0.2f), 10f)
    each(6) { leaf ->
        at(topX, topY, turn = -198f + leaf * 43f + 2.5f * sin(time * 1.1f + leaf)) {
            fill(from(0f, -2f) { bend(26f, -19f, 54f, 9f); bend(26f, -3f, 0f, 5f); close() }, shade(0.2f + 0.06f * mod(leaf, 2f)))
        }
    }
    for (side in floatArrayOf(-1f, 1f)) disc(topX + side * 7f, topY + 8f, 6f, shade(0.32f))
}

/** The roofs around the sign of neon, seen from the pavement. */
private fun Crayon.streetDecor(right: Float, low: Float) {
    stars(26, right, -low + 10f, low * 0.1f)
    disc(-right + 152f, -low + 62f, 42f, shade(0.05f))
    disc(-right + 152f, -low + 62f, 29f, shade(0.3f))
    disc(-right + 142f, -low + 53f, 7f, shade(0.24f))
    disc(-right + 163f, -low + 67f, 5.5f, shade(0.24f))
    disc(-right + 148f, -low + 76f, 4f, shade(0.24f))
    val pavement = low - 40f
    // Far roofs, then near ones, and who is still up
    each(16) { house ->
        val x = (house - 8f) * 60f
        val top = low * 0.16f - mod(house * 17f, 23f) * 1.5f
        box(x, top, x + 61f, pavement, 0f, shade(0.05f))
    }
    each(9) { house ->
        val x = (house - 4.5f) * 106f
        val top = low * 0.42f - mod(house * 29f, 31f) * 1.3f
        box(x, top, x + 96f, pavement, 0f, shade(0.1f))
        box(x - 3f, top - 5f, x + 99f, top + 2f, 2f, shade(0.16f))
        if (mod(house, 3f) == 0f) { box(x + 64f, top - 24f, x + 80f, top - 4f, 0f, shade(0.1f)); box(x + 61f, top - 28f, x + 83f, top - 22f, 2f, shade(0.16f)) }
        if (mod(house, 3f) == 1f) { line(x + 24f, top - 5f, x + 24f, top - 36f, shade(0.16f), 2.4f); each(3) { rod -> line(x + 12f + rod * 3f, top - 34f + rod * 7f, x + 36f - rod * 3f, top - 34f + rod * 7f, shade(0.16f), 2.2f) } }
        each(8) { window ->
            val column = mod(window, 4f)
            val row = (window - column) / 4f
            val lit = mod(house * 5f + window * 7f, 11f)
            val left = x + 10f + column * 21f
            val y = top + 13f + row * 27f
            if (y + 16f < pavement - 4f) box(left, y, left + 12f, y + 16f, 2f, pick(lit < 2f, shade(0.3f), pick(lit == 5f && sin(time * 0.5f + house) > 0f, fill.faded(0.34f), shade(0.05f))))
        }
    }
    box(-right, pavement, right, low, 0f, shade(0.13f))
    line(-right, pavement, right, pavement, shade(0.22f), 3f)
    each(13) { slab -> line((slab - 6f) * 80f, pavement + 2f, (slab - 6f) * 92f, low, ground.faded(0.5f), 2f) }
    // Two lamps, at the edges
    for (side in floatArrayOf(-1f, 1f)) {
        val x = side * (right - 46f)
        val top = pavement - 126f
        fill(through(x - side * 26f - 9f, top + 9f, x - side * 26f + 9f, top + 9f, x - side * 26f + 42f, pavement, x - side * 26f - 42f, pavement), fill.faded(0.06f))
        line(x, pavement, x, top + 12f, shade(0.25f), 5f)
        trace(from(x, top + 14f) { bend(x, top - 3f, x - side * 20f, top) }, shade(0.25f), 5f)
        box(x - 7f, pavement - 12f, x + 7f, pavement + 2f, 2f, shade(0.25f))
        fill(from(x - side * 26f - 12f, top + 8f) { bend(x - side * 26f, top - 14f, x - side * 26f + 12f, top + 8f); close() }, shade(0.3f))
        oval(x - side * 26f - 7f, top + 5f, x - side * 26f + 7f, top + 12f, fill.faded(0.35f))
    }
}

/** Under the tent, seen from the ring. */
private fun Crayon.circusDecor(right: Float, low: Float) {
    // The canvas comes together at the top of its pole
    each(7) { fold ->
        val left = (fold * 2f - 6.5f) / 7f
        val next = left + 1f / 7f
        fill(through(left * 46f, -low, next * 46f, -low, next * right * 1.9f, low, left * right * 1.9f, low), shade(0.04f))
    }
    // Spotlights that look for somebody
    for (side in floatArrayOf(-1f, 1f)) {
        val lean = 60f * sin(time * 0.5f + side)
        val x = side * right * 0.72f
        fill(through(x - 7f, -low, x + 7f, -low, -side * right * 0.16f + lean + 74f, low - 34f, -side * right * 0.16f + lean - 74f, low - 34f), ink.faded(0.035f))
    }
    // Its edge, and a string of lamps
    val fringe = right / 9f
    each(18) { one ->
        val x = (one - 9f) * fringe
        fill(from(x, -low) { to(x + fringe, -low); to(x + fringe, -low + 20f); bend(x + fringe / 2f, -low + 42f, x, -low + 20f); close() }, shade(pick(mod(one, 2f) == 0f, 0.2f, 0.11f)))
    }
    val lit = time * 1.6f - mod(time * 1.6f, 1f)
    each(9) { one ->
        val along = (one - 4f) / 4f
        val x = along * right * 0.94f
        val y = -low + 74f - 18f * along * along
        if (one < 8f) {
            val nextX = x + right * 0.235f
            val next = (one - 3f) / 4f
            trace(from(x, y) { bend((x + nextX) / 2f, y + 12f, nextX, -low + 74f - 18f * next * next) }, shade(0.14f), 2f)
        }
        disc(x, y + 4f, 4.5f, pick(mod(one + lit, 3f) == 0f, fill.faded(0.4f), shade(0.2f)))
    }
    // The public, in the dark
    val ring = low - 36f
    each(2) { row ->
        each(23) { seat ->
            val x = (seat - 11f) * 44f + row * 22f
            val y = ring - 42f + row * 19f + 1.6f * sin(time * 1.5f + seat * 1.9f + row)
            val colour = shade(0.085f + row * 0.055f)
            disc(x, y, 12.5f, colour)
            box(x - 18f, y + 11f, x + 18f, ring + 20f, 13f, colour)
        }
    }
    // The ring and its sand
    box(-right, ring + 8f, right, low, 0f, shade(0.07f))
    box(-right, ring - 4f, right, ring + 15f, 0f, shade(0.2f))
    each(23) { one ->
        val x = (one - 11f) * 44f
        fill(through(x - 9f, ring + 5.5f, x, ring - 1f, x + 9f, ring + 5.5f, x, ring + 12f), shade(0.32f))
    }
}

/** The land of the penguins: their mountains, and the igloo they come from. */
private fun Crayon.iceDecor(right: Float, low: Float) {
    stars(24, right, -low + 10f, low * 0.05f)
    // A light of the north
    each(3) { veil ->
        val y = -low + 46f + veil * 13f
        val sway = 9f * sin(time * 0.4f + veil)
        val end = right * (0.9f - veil * 0.14f)
        fill(from(-end, y) {
            curve(-end * 0.4f, y - 34f + sway, end * 0.2f, y + 44f - sway, end, y - 8f)
            curve(end * 0.3f, y + 6f - sway, -end * 0.3f, y - 84f + sway, -end, y)
            close()
        }, fill.faded(0.07f))
    }
    val shore = low * 0.5f
    each(6) { one ->
        val x = (one - 2.5f) * right * 0.37f + 20f * sin(one * 4f)
        val tall = 62f + mod(one * 23f, 37f)
        val half = 74f + mod(one * 13f, 29f)
        fill(through(x - half, shore, x - half * 0.16f, shore - tall, x + half * 0.14f, shore - tall * 0.84f, x + half, shore), shade(0.09f))
        fill(through(x - half * 0.16f, shore - tall, x + half * 0.14f, shore - tall * 0.84f, x + half * 0.42f, shore - tall * 0.56f, x + half * 0.12f, shore - tall * 0.5f, x - half * 0.08f, shore - tall * 0.62f, x - half * 0.48f, shore - tall * 0.58f), shade(0.19f))
    }
    box(-right, shore, right, low, 0f, shade(0.12f))
    // The igloo
    at(right * 0.66f, shore + 5f, wide = 1.2f, high = 1.2f) {
        fill(from(-46f, 0f) { curve(-46f, -58f, 46f, -58f, 46f, 0f); close() }, shade(0.25f))
        line(-42f, -15f, 42f, -15f, shade(0.12f), 2.4f)
        line(-31f, -29f, 31f, -29f, shade(0.12f), 2.4f)
        for ((x, y) in listOf(-22f to -42f, 6f to -42f, -30f to -29f, -8f to -29f, 16f to -29f, -34f to -15f, 30f to -15f)) line(x, y, x, y + 13f, shade(0.12f), 2.4f)
        fill(from(-19f, 0f) { curve(-19f, -31f, 19f, -31f, 19f, 0f); close() }, shade(0.31f))
        fill(from(-11f, 0f) { curve(-11f, -21f, 11f, -21f, 11f, 0f); close() }, ground)
    }
    // Snow heaps up, and what skates left
    each(9) { one -> oval((one - 4f) * right * 0.26f - 52f, low - 15f - 5f * mod(one, 3f), (one - 4f) * right * 0.26f + 52f, low + 20f, shade(0.2f)) }
    each(7) { one ->
        val x = (one - 3f) * right * 0.3f + 15f * sin(one * 5f)
        val y = shore + 20f + mod(one * 0.618f, 1f) * (low - shore - 48f)
        line(x, y, x + 24f, y - 5f, shade(0.2f), 2.6f)
    }
    // A fishing hole
    oval(-right * 0.56f - 34f, shore + 20f, -right * 0.56f + 34f, shore + 42f, shade(0.26f))
    oval(-right * 0.56f - 27f, shore + 24f, -right * 0.56f + 27f, shore + 39f, ground)
    each(20) { flake ->
        val y = -low + mod(flake * 0.7549f * low * 2f + time * (9f + mod(flake, 3f) * 4f), low * 2f)
        val x = (mod(flake * 0.5698f, 1f) * 2f - 1f) * right + 9f * sin(time * 0.7f + flake)
        disc(x, y, 1.5f + mod(flake, 3f) * 0.5f, shade(0.27f))
    }
}

/** Where the game sleeps: its lamp, its bed, and the night at the window. */
private fun Crayon.bedroomDecor(right: Float, low: Float) {
    val floor = low - 46f
    each(23) { stripe -> box((stripe - 11f) * 44f - 9f, -low, (stripe - 11f) * 44f + 9f, floor, 0f, shade(0.028f)) }
    // The window, its curtains, and a moon
    val paneX = -right * 0.56f
    val paneY = -low + 84f
    box(paneX - 56f, paneY - 52f, paneX + 56f, paneY + 50f, 4f, shade(0.2f))
    box(paneX - 49f, paneY - 45f, paneX + 49f, paneY + 43f, 2f, ground)
    disc(paneX + 22f, paneY - 18f, 15f, shade(0.34f))
    disc(paneX + 29f, paneY - 23f, 12.5f, ground)
    each(7) { star -> disc(paneX - 42f + mod(star * 0.5698f + 0.1f, 1f) * 56f, paneY - 38f + mod(star * 0.7549f, 1f) * 72f, 1.5f, shade(0.32f + 0.12f * sin(time * 1.4f + star * 2f))) }
    line(paneX, paneY - 45f, paneX, paneY + 43f, shade(0.2f), 4f)
    line(paneX - 49f, paneY, paneX + 49f, paneY, shade(0.2f), 4f)
    for (side in floatArrayOf(-1f, 1f)) {
        fill(from(paneX + side * 76f, paneY - 58f) { to(paneX + side * 20f, paneY - 58f); bend(paneX + side * 34f, paneY - 8f, paneX + side * 62f, paneY + 14f); bend(paneX + side * 52f, paneY + 36f, paneX + side * 56f, paneY + 60f); to(paneX + side * 80f, paneY + 60f); close() }, shade(0.13f))
    }
    line(paneX - 84f, paneY - 59f, paneX + 84f, paneY - 59f, shade(0.25f), 4f)
    // A picture of a bar, on the other side
    val frameX = right * 0.6f
    frame(frameX - 42f, -low + 44f, frameX + 42f, -low + 96f, 4f, shade(0.2f), 5f)
    box(frameX - 27f, -low + 65f, frameX + 27f, -low + 75f, 5f, shade(0.11f))
    box(frameX - 27f, -low + 65f, frameX + 9f, -low + 75f, 5f, shade(0.28f))
    // The floor, its skirting, and a rug
    box(-right, floor, right, low, 0f, shade(0.07f))
    box(-right, floor - 9f, right, floor, 0f, shade(0.13f))
    each(12) { board -> line((board - 5.5f) * 78f, floor + 2f, (board - 5.5f) * 92f, low, shade(0.12f), 2f) }
    oval(-right * 0.42f, floor + 11f, right * 0.14f, low - 6f, shade(0.17f))
    oval(-right * 0.37f, floor + 15f, right * 0.09f, low - 10f, shade(0.11f))
    // The night table, and its lamp
    val tableX = -right + 62f
    fill(through(tableX - 20f, floor - 92f, tableX + 20f, floor - 92f, tableX + 44f, floor - 146f, tableX - 44f, floor - 146f), fill.faded(0.06f))
    fill(through(tableX - 30f, floor - 66f, tableX + 30f, floor - 66f, tableX + 62f, floor + 4f, tableX - 62f, floor + 4f), fill.faded(0.07f))
    line(tableX, floor - 66f, tableX, floor - 48f, shade(0.3f), 4f)
    line(tableX - 11f, floor - 46f, tableX + 11f, floor - 46f, shade(0.3f), 5f)
    fill(through(tableX - 18f, floor - 94f, tableX + 18f, floor - 94f, tableX + 28f, floor - 64f, tableX - 28f, floor - 64f), fill.faded(0.3f))
    box(tableX - 36f, floor - 43f, tableX + 36f, floor - 36f, 3f, shade(0.24f))
    box(tableX - 30f, floor - 35f, tableX + 30f, floor - 10f, 3f, shade(0.17f))
    disc(tableX, floor - 23f, 3f, shade(0.3f))
    for (side in floatArrayOf(-1f, 1f)) line(tableX + side * 25f, floor - 10f, tableX + side * 25f, floor + 4f, shade(0.17f), 5f)
    // The bed, made for the night
    val head = right - 20f
    val foot = right - 232f
    box(head - 11f, floor - 92f, head + 3f, floor + 10f, 6f, shade(0.24f))
    box(foot, floor - 50f, foot + 12f, floor + 10f, 6f, shade(0.24f))
    box(foot + 6f, floor - 18f, head - 4f, floor - 4f, 0f, shade(0.18f))
    box(head - 66f, floor - 52f, head - 10f, floor - 28f, 12f, shade(0.32f))
    val quilt = from(foot + 10f, floor - 12f) {
        to(foot + 10f, floor - 34f)
        curve(foot + 40f, floor - 47f, foot + 100f, floor - 36f, head - 72f, floor - 40f)
        bend(head - 56f, floor - 39f, head - 56f, floor - 12f)
        close()
    }
    fill(quilt, shade(0.15f))
    each(4) { seam -> line(foot + 38f + seam * 30f, floor - 37f, foot + 36f + seam * 30f, floor - 14f, ground.faded(0.4f), 2f) }
    line(head - 68f, floor - 38f, head - 64f, floor - 14f, shade(0.28f), 9f)
}
