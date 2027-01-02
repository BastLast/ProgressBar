package com.bastlast.progressbar.workshop

import android.graphics.Path
import com.bastlast.progressbar.levels.Crayon
import com.bastlast.progressbar.levels.bend
import com.bastlast.progressbar.levels.curve
import com.bastlast.progressbar.levels.faded
import com.bastlast.progressbar.levels.from
import com.bastlast.progressbar.levels.through
import com.bastlast.progressbar.levels.to
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The characters of the game, for the levels of its players. Drawn the same on iPhone, in ActorDrawing.swift.

/** What an actor is doing at this instant. */
private class Acting(
    val isHappy: Boolean,
    val isSurprised: Boolean,
    val isAsleep: Boolean,
    /** From 0 to 1: how far it has fallen asleep, and what is left of its start. */
    val doze: Float,
    val start: Float,
    /** How high it is off the ground, and how flat it is. */
    val hop: Float,
    val squash: Float,
    /** Where its legs are in their stride, and how wide that is. */
    val step: Float,
    val stride: Float,
    val isBlinking: Boolean,
    val lookX: Float,
    val lookY: Float
)

/**
 * One of them in the square from -50 to 50, its feet at 46, looking to the right: [since] is how long it has been in this mood, in
 * seconds, [walk] how far it has gone on foot, and [gazeX] and [gazeY] where it looks, from -1 to 1.
 */
internal fun Crayon.actor(name: String, mood: String, since: Float, walk: Float, gazeX: Float, gazeY: Float) {
    val isHappy = mood == "happy"
    val isSurprised = mood == "surprised"
    val isAsleep = mood == "asleep"
    val falls = min(1f, max(0f, since / 0.8f))
    val leaps = min(1f, max(0f, since / 0.34f))
    val jig = abs(sin(time * 5.5f))
    val breath = sin(time * either(isAsleep, 1.7f, 2.2f))
    val a = Acting(
        isHappy, isSurprised, isAsleep,
        doze = either(isAsleep, falls * falls * (3f - 2f * falls), 0f),
        start = either(isSurprised, max(0f, 1f - since / 0.9f), 0f),
        hop = either(isSurprised, 6f * sin(leaps * 3.1416f), either(isHappy, 5f * jig, 0f)),
        squash = either(isSurprised, -0.03f * sin(leaps * 3.1416f), either(isHappy, 0.05f * (1f - jig), either(isAsleep, 0.016f, 0.01f) * (1f + breath))),
        step = walk * 0.15f,
        stride = min(1f, abs(walk) / 12f),
        isBlinking = mod(time, 3.7f) < 0.13f,
        lookX = min(1f, max(-1f, gazeX)),
        lookY = min(1f, max(-1f, gazeY))
    )
    // Smaller than the square, which a hop must not leave
    at(0f, 46f - a.hop, wide = 0.92f * (1f + a.squash * 0.6f), high = 0.92f * (1f - a.squash)) {
        at(0f, -46f) {
            when (name) {
                "mouse" -> mouseActor(a)
                "snail" -> snailActor(a, walk)
                "penguin" -> penguinActor(a)
                "crab" -> crabActor(a)
                "mole" -> moleActor(a)
                "fox" -> foxActor(a)
                "mule" -> muleActor(a)
                "bear" -> bearActor(a)
                "puppet" -> puppetActor(a)
                else -> catActor(a)
            }
        }
    }
    if (isAsleep) snores(a)
}

// What they share

private fun slide(from: Float, to: Float, share: Float) = from + (to - from) * share

/** A flat part, cut out from what is behind it. */
private fun Crayon.part(path: Path, colour: Int, edge: Float = 5f) {
    trace(path, ground, edge)
    fill(path, colour)
}

private fun Crayon.limb(path: Path, colour: Int, width: Float) {
    trace(path, ground, width + 5f)
    trace(path, colour, width)
}

/** From a hip to the ground, a foot at its end. */
private fun Crayon.leg(a: Acting, hip: Float, top: Float, phase: Float, width: Float, colour: Int, shoe: Int) {
    val low = 45f - width / 2f
    val swing = sin(a.step + phase) * 7f * a.stride
    val lift = max(0f, cos(a.step + phase)) * 5f * a.stride
    val high = min(top, low - 1f)
    limb(from(hip, high) { bend(hip + swing * 0.2f, (high + low - lift) / 2f, hip + swing, low - lift) }, colour, width)
    line(hip + swing, low - lift, hip + swing + 3f, low - lift, shoe, width)
}

/** Round while it is open, a line bent up for joy or down for sleep otherwise. */
private fun Crayon.eye(a: Acting, x: Float, y: Float, size: Float, white: Int, dark: Int, edge: Float = 1.6f) {
    if (a.isHappy) {
        arc(x, y + size * 0.45f, size * 0.9f, 198f, 144f, dark, size * 0.45f)
    } else if (a.doze > 0.5f || a.isBlinking && !a.isSurprised) {
        arc(x, y - size * 0.4f, size * 0.9f, 25f, 130f, dark, size * 0.4f)
    } else {
        val round = size * either(a.isSurprised, 1.2f, 1f)
        val lid = 1f - a.doze
        val pupil = size * either(a.isSurprised, 0.34f, 0.55f)
        at(x, y, high = lid) {
            disc(0f, 0f, round + edge, dark)
            disc(0f, 0f, round, white)
            val eyeX = a.lookX * (round - pupil) * 0.8f
            val eyeY = a.lookY * (round - pupil) * 0.7f
            oval(eyeX - pupil, eyeY - pupil * 1.15f, eyeX + pupil, eyeY + pupil * 1.15f, dark)
        }
    }
}

/** A smile, which opens for joy; an "o" for a surprise, or for a deep sleep. */
private fun Crayon.mouth(a: Acting, x: Float, y: Float, wide: Float, dark: Int) {
    if (a.isHappy) {
        fill(from(x - wide, y - 1f) { bend(x, y + 1f, x + wide, y - 1f); curve(x + wide * 0.8f, y + wide * 1.3f, x - wide * 0.8f, y + wide * 1.3f, x - wide, y - 1f); close() }, dark)
    } else if (a.isSurprised) {
        oval(x - wide * 0.45f, y - wide * 0.3f, x + wide * 0.45f, y + wide * 0.9f, dark)
    } else if (a.isAsleep) {
        val open = wide * (0.3f + 0.1f * sin(time * 1.7f))
        oval(x - open, y - open * 0.5f, x + open, y + open * 1.2f, dark)
    } else {
        trace(from(x - wide * 0.8f, y) { bend(x, y + wide * 0.9f, x + wide * 0.8f, y) }, dark, 2.4f)
    }
}

/** What a start draws in the air, over a head. */
private fun Crayon.rays(a: Acting, x: Float, y: Float, turn: Float) {
    if (!a.isSurprised) return
    val far = 2.5f * (1f - a.start)
    at(x, y, turn = turn) {
        for (way in floatArrayOf(-32f, 0f, 32f)) at(0f, 0f, turn = way) { line(0f, -5f - far, 0f, -12f - far, fill, 3.4f) }
    }
}

/** Two z go up, one after the other. */
private fun Crayon.snores(a: Acting) {
    each(2) { letter ->
        val way = mod(time * 0.36f + letter * 0.5f, 1f)
        val size = 3.2f + way * 3f
        val x = 32f + way * 7f + 2f * sin(way * 7f)
        val y = -10f - way * 30f
        val seen = a.doze * min(1f, way * 6f) * min(1f, (1f - way) * 3f)
        val z = through(x - size, y - size, x + size, y - size, x - size, y + size, x + size, y + size, isClosed = false)
        trace(z, ground.faded(seen), 7f)
        trace(z, fill.faded(seen), 3.2f)
    }
}

// Each of them

/** That of the bar it sleeps on, on its feet. */
private fun Crayon.catActor(a: Acting) {
    val down = 13f * a.doze
    val arch = either(a.isSurprised, 3f, 0f)
    val wag = sin(time * either(a.isHappy, 7f, 1.9f)) * either(a.isHappy, 6f, 3f) * (1f - a.doze)
    val far = shade(0.62f)
    leg(a, -20f, 26f + down, 3.1f, 8f, far, far)
    leg(a, 13f, 26f + down, 0f, 8f, far, far)
    if (!a.isAsleep) {
        limb(from(-28f, 18f) { curve(-46f, 20f, -46f, 0f, -38f + wag * 0.5f, -10f); bend(-33f + wag, -18f, -39f + wag * 1.6f, -26f) }, ink, either(a.isSurprised, 12f, 7.5f))
    }
    leg(a, -26f, 26f + down, 0f, 8f, ink, ink)
    leg(a, 19f, 26f + down, 3.1f, 8f, ink, ink)
    part(from(-34f, 22f + down) {
        curve(-36f, 4f + down - arch, -20f, 4f + down - arch * 2f, -4f, 5f + down - arch * 2f)
        curve(12f, 7f + down - arch, 26f, 2f + down, 27f, 18f + down)
        curve(27f, 33f + down, 12f, 33f + down, 0f, 33f + down)
        curve(-20f, 33f + down, -33f, 37f + down * 0.7f, -34f, 22f + down)
        close()
    }, ink)
    each(3) { one -> line(-26f + one * 7f, 7f + down - arch * 1.4f, -24f + one * 7f, 16f + down - arch, ground, 3f) }
    if (a.isAsleep) limb(from(-31f, 38f) { curve(-34f, 46f, -16f, 43f, -2f + 2f * sin(time * 1.1f), 41f) }, ink, 7.5f)
    at(14f, -7f + 24f * a.doze + sin(time * 2.2f) * 0.6f, turn = 3f * sin(time * 1.3f) * (1f - a.doze) + 7f * a.doze, wide = 0.8f, high = 0.8f) { catHead(a) }
    rays(a, -14f, -30f, -32f)
}

private fun Crayon.catHead(a: Acting) {
    part(from(-29f, 2f) {
        curve(-31f, -8f, -31f, -30f, -27f, -42f)
        bend(-25f, -46f, -21f, -42f)
        to(-9f, -26f)
        bend(0f, -28f, 9f, -26f)
        to(21f, -42f)
        bend(25f, -46f, 27f, -42f)
        curve(31f, -30f, 31f, -8f, 29f, 2f)
        curve(28f, 18f, 13f, 23f, 0f, 23f)
        curve(-13f, 23f, -28f, 18f, -29f, 2f)
        close()
    }, ink, 6f)
    for (side in floatArrayOf(-1f, 1f)) {
        line(side * 21f, -33f, side * 18f, -26f, ground, 4f)
        for (whisker in floatArrayOf(-1f, 1f)) {
            line(side * 20f, 9f + whisker * 2f, side * 39f, 8f + whisker * 6f, ground, 5f)
            line(side * 29f, 8.6f + whisker * 4f, side * 40f, 8f + whisker * 6f, ink, 2f)
        }
        eye(a, side * 12.5f, -2f, 8.5f, fill, ground, 2f)
    }
    for (mark in floatArrayOf(-1f, 0f, 1f)) line(mark * 7f, -21f, mark * 6f, -14f + 3f * (1f - abs(mark)), ground, 3.2f)
    fill(from(-4f, 7.5f) { bend(0f, 6f, 4f, 7.5f); to(0f, 11.5f); close() }, ground)
    mouth(a, 0f, 14f, 6.5f, ground)
}

/** The thief of the cheese. */
private fun Crayon.mouseActor(a: Acting) {
    val grey = shade(0.65f)
    val down = 4f * a.doze
    val sniff = sin(time * 9f) * max(0f, sin(time * 1.3f)) * (1f - a.doze)
    val perk = either(a.isSurprised, 3f, 0f)
    limb(from(-27f, 38f) {
        curve(-42f, 44f - 2f * a.doze, -47f, 30f + 10f * a.doze, -40f, slide(14f, 40f, a.doze) - 8f * a.start)
        bend(-36f, slide(2f, 41f, a.doze) + 3f * sin(time * 3f), -44f + 14f * a.doze, slide(-6f, 43f, a.doze))
    }, grey, 4f)
    disc(21f, -7f + down - perk, 12.5f, ground)
    disc(21f, -7f + down - perk, 10f, shade(0.6f))
    each(4) { foot -> leg(a, -20f + foot * 9f + either(foot > 1.5f, 6f, 0f), 36f, foot * 1.7f, 6f, grey, grey) }
    part(from(-31f, 28f + down) {
        curve(-32f, 4f + down, -10f, -4f + down, 8f, 0f + down)
        curve(26f, 2f + down, 33f, 15f, 43f, 25f + down * 0.5f)
        curve(47f, 31f, 34f, 38f + down * 0.8f, 14f, 39f + down * 0.8f)
        curve(-8f, 40f + down * 0.8f, -31f, 41f + down * 0.8f, -31f, 28f + down)
        close()
    }, ink)
    at(1f, -5f + down - perk, turn = -14f * a.doze) {
        disc(0f, 0f, 17.5f, ground)
        disc(0f, 0f, 15f, ink)
        disc(0f, 0f, 10.5f, ground)
        disc(0f, 0f, 8.8f, fill)
    }
    eye(a, 24f, 15f + down * 0.6f, 4.8f, ink, ground, 2f)
    for (whisker in floatArrayOf(-1f, 0f, 1f)) line(33f, 25f + sniff, 22f, 25f + whisker * 4f + sniff, shade(0.5f), 1.6f)
    mouth(a, 30.5f, 31.5f, 4f, ground)
    disc(42.5f, 25f + down * 0.5f + sniff, 6f, ground)
    disc(42.5f, 25f + down * 0.5f + sniff, 4.4f, fill)
    rays(a, 33f, -2f, 38f)
}

/** In its shell at the first fright, where it goes on looking. */
private fun Crayon.snailActor(a: Acting, walk: Float) {
    val crawl = sin(walk * 0.3f) * a.stride
    val out = either(a.isSurprised, max(0f, a.start * 3f - 2f), 1f)
    if (out > 0.05f) {
        at(-4f, 45f, wide = out * (1f + crawl * 0.04f), high = 0.5f + out / 2f) { at(4f, -45f) { snailBody(a, walk, crawl) } }
    }
    at(-11f - crawl, 43f, turn = crawl * 3f + 4f * a.doze + 4f * sin(time * 50f) * a.start) {
        part(from(-31f, -4f) {
            curve(-50f, -34f, -24f, -66f, 4f, -61f)
            curve(34f, -56f, 42f, -20f, 23f, -4f)
            bend(0f, 2f, -31f, -4f)
            close()
        }, fill)
        val spiral = from(22f, -22f) {
            curve(28f, -44f, 8f, -56f, -8f, -53f)
            curve(-28f, -49f, -30f, -22f, -13f, -14f)
            curve(4f, -8f, 16f, -22f, 10f, -33f)
            curve(4f, -43f, -14f, -40f, -13f, -29f)
            curve(-12f, -22f, -3f, -22f, -2f, -28f)
        }
        trace(spiral, onFill, 4f)
        if (a.isSurprised && out < 0.35f) {
            oval(-7f, -33f, 30f, -3f, ground)
            for (side in floatArrayOf(-1f, 1f)) {
                disc(12f + side * 7.5f, -18f, 6.5f, ink)
                disc(13f + side * 7.5f + a.lookX * 2f, -18f + a.lookY * 2f, 2.8f, ground)
            }
        }
    }
    rays(a, 24f, -6f, 34f)
}

private fun Crayon.snailBody(a: Acting, walk: Float, crawl: Float) {
    val nod = sin(time * 1.6f) + crawl * 1.4f + 11f * a.doze
    val high = either(a.isHappy, 1.15f, 1f - 0.75f * a.doze)
    snailHorn(a, 29f, -1f + nod, 1.5f, -18f * high, shade(0.6f))
    part(from(-47f, 45f) {
        curve(-36f, 37f, -20f, 32f, -4f, 32f)
        curve(14f, 32f, 17f, 24f, 20f, 10f + nod)
        curve(22f, -6f + nod, 46f, -7f + nod, 47f, 10f + nod)
        curve(47f, 24f + nod * 0.5f, 41f, 36f, 38f, 45f)
        close()
    }, ink)
    snailHorn(a, 37f, -1f + nod, 5f, -17f * high, ink)
    mouth(a, 39f, 14f + nod, 4.6f, ground)
    disc(28.5f, 13f + nod, 3f, shade(0.6f))
    // The folds of its foot run backwards
    each(5) { fold ->
        val x = -32f + mod(fold * 13f - walk, 65f)
        if (x < 30f) line(x, 41.5f, x + 3f, 38f, shade(0.55f), 2f)
    }
}

private fun Crayon.snailHorn(a: Acting, x: Float, y: Float, across: Float, up: Float, colour: Int) {
    val tipX = x + across + sin(time * 2.1f + across) * 1.6f * (1f - a.doze)
    val tipY = y + up
    trace(from(x, y + 5f) { bend(x + across * 0.2f, y + up * 0.5f, tipX, tipY) }, colour, 3.6f)
    disc(tipX, tipY, 8f, ground)
    disc(tipX, tipY, 6.3f, colour)
    if (a.isHappy) {
        arc(tipX, tipY + 1.6f, 3.2f, 200f, 140f, ground, 2f)
    } else if (a.isBlinking || a.doze > 0.4f) {
        line(tipX - 3f, tipY + 0.5f, tipX + 3f, tipY + 0.5f, ground, 2f)
    } else {
        disc(tipX + 0.6f + a.lookX * 2f, tipY + a.lookY * 2f, 2.8f, ground)
    }
}

/** One of those of the mirror of ice, in its scarf. */
private fun Crayon.penguinActor(a: Acting) {
    val isDark = isInkDark
    val coat = pick(isDark, ink, shade(0.42f))
    val belly = pick(isDark, ground, ink)
    val face = 2.4f + a.lookX * 2.2f
    val flap = either(a.isHappy, 9f + 5f * sin(time * 17f), either(a.isSurprised, 12f, 0f))
    val waddle = sin(a.step) * 7f * a.stride
    for (side in floatArrayOf(-1f, 1f)) {
        val lift = max(0f, side * cos(a.step)) * 5f * a.stride
        oval(side * 12f - 12f + 2f, 38f - lift, side * 12f + 12f + 2f, 46.5f - lift, fill)
    }
    at(0f, 40f, turn = waddle + 5f * a.doze, wide = 1.72f, high = 1.72f - 0.1f * a.doze) {
        for (side in floatArrayOf(-1f, 1f)) {
            part(from(side * 12f, -29f) {
                bend(side * (20f + flap * 0.4f), -26f - flap * 0.6f, side * (20f + flap * 0.35f), -11f - flap * 1.5f)
                bend(side * 15f, -11f, side * 12f, -18f)
                close()
            }, coat, 4f)
        }
        part(from(0f, -47f) {
            curve(15f, -47f, 15f, -34f, 16f, -24f)
            curve(18f, -6f, 11f, -1f, 0f, -1f)
            curve(-11f, -1f, -18f, -6f, -16f, -24f)
            curve(-15f, -34f, -15f, -47f, 0f, -47f)
            close()
        }, coat, 4f)
        fill(from(1.5f, -24f) { curve(12f, -24f, 13f, -4f, 1f, -4f); curve(-11f, -4f, -9f, -24f, 1.5f, -24f); close() }, belly)
        at(face, 1.2f * a.lookY + 2f * a.doze) {
            fill(from(0f, -38f) { curve(3f, -44f, 12f, -43f, 11f, -35f); curve(10f, -28f, 4f, -27f, 0f, -27f); curve(-4f, -27f, -10f, -28f, -11f, -35f); curve(-12f, -43f, -3f, -44f, 0f, -38f); close() }, belly)
            for (side in floatArrayOf(-1f, 1f)) penguinEye(a, side * 5.2f, -36.5f, pick(isDark, ink, ground))
            part(through(-4f, -33.5f, 4f, -33.5f, 1.5f, -28.5f), fill, 1.6f)
            if (a.isHappy || a.isSurprised) { fill(through(-3f, -30.5f, 3.4f, -30.5f, 1f, -26f), ground); line(-2.4f, -29.6f, 1f, -26.6f, fill, 1.4f) }
        }
        // A scarf tells it from the ice
        line(-12.5f, -25f, 12.5f, -25f, ground, 7.5f)
        at(-9f, -24f, turn = 16f + 6f * sin(time * 2.4f) + 20f * a.stride) { box(-3.5f, 0f, 3.5f, 11f, 1.5f, ground); box(-2.3f, 0f, 2.3f, 10f, 1f, fill) }
        line(-12.5f, -25f, 12.5f, -25f, fill, 5f)
    }
    rays(a, 26f, -24f, 46f)
}

/** All in the pupil, as its face is white. */
private fun Crayon.penguinEye(a: Acting, x: Float, y: Float, dark: Int) {
    if (a.isHappy) {
        arc(x, y + 1.2f, 2.6f, 200f, 140f, dark, 1.6f)
    } else if (a.doze > 0.5f || a.isBlinking && !a.isSurprised) {
        arc(x, y - 1.2f, 2.6f, 25f, 130f, dark, 1.5f)
    } else if (a.isSurprised) {
        ring(x, y, 3.1f, dark, 1.3f)
        disc(x + a.lookX, y + a.lookY, 1.1f, dark)
    } else {
        oval(x - 2f, y - 2.6f * (1f - a.doze), x + 2f, y + 2.6f * (1f - a.doze), dark)
    }
}

/** The one that cuts the bar out of the sand. */
private fun Crayon.crabActor(a: Acting) {
    val down = 6f * a.doze
    val skin = shade(0.5f)
    val rock = sin(a.step) * 2f * a.stride
    for (side in floatArrayOf(-1f, 1f)) {
        each(3) { one ->
            val lift = max(0f, sin(a.step * 1.4f + one * 2.1f + side)) * 5f * a.stride
            val foot = side * (25f + one * 8.5f)
            limb(from(side * 15f, 28f + down) { to(side * (25f + one * 6.5f), 22f + one * 4f + down - lift); to(foot + side * 2f, 44f - lift) }, skin, 4f)
        }
        val tipX = side * 9.5f + rock
        val tipY = slide(-13f - either(a.isSurprised, 4f, 0f), 6f, a.doze) + sin(time * 2.2f + side)
        limb(from(side * 8f, 12f + down) { to(tipX, tipY + 4f) }, skin, 4f)
        disc(tipX, tipY, 11f, ground)
        disc(tipX, tipY, 9f, pick(a.isAsleep, skin, ink))
        crabEye(a, tipX, tipY)
    }
    part(from(-28f + rock, 23f + down) {
        curve(-27f + rock, -3f + down, 27f + rock, -3f + down, 28f + rock, 23f + down)
        curve(25f + rock, 37f + down, -25f + rock, 37f + down, -28f + rock, 23f + down)
        close()
    }, fill)
    for (side in floatArrayOf(-1f, 1f)) disc(side * 17f + rock, 14f + down, 2.4f, onFill.faded(0.4f))
    mouth(a, rock + 2f, 20f + down, 7.5f, onFill)
    // The small claw waves, the large one cuts
    val raised = either(a.isHappy, 5f * abs(sin(time * 5.5f)), 0f) + either(a.isSurprised, 3f, 0f)
    val low = 26f * a.doze
    val snip = either(a.isHappy, 24f * abs(sin(time * 11f)), either(a.isSurprised, 22f, either(a.isAsleep, 4f, 6f + 14f * max(0f, sin(time * 2.1f)))))
    limb(from(-25f, 24f + down) { bend(-37f, 20f + down, -38f, 9f + low - raised) }, skin, 5f)
    at(-38f, 5f + low - raised, turn = -10f + 5f * sin(time * 1.6f) - 30f * a.doze) { crabClaw(0.4f, snip) }
    limb(from(25f, 24f + down) { bend(38f, 20f + down, 37f, 6f + low - raised) }, skin, 6f)
    at(37f, 2f + low - raised, turn = 2f + 20f * a.doze) { crabClaw(0.62f, snip) }
    rays(a, 0f, -32f, 0f)
}

private fun Crayon.crabEye(a: Acting, x: Float, y: Float) {
    if (a.isHappy) {
        arc(x, y + 3f, 5.5f, 200f, 140f, ground, 3f)
    } else if (a.isAsleep || a.isBlinking && !a.isSurprised) {
        arc(x, y - 3f, 5.5f, 25f, 130f, ground, 2.8f)
    } else {
        disc(x + a.lookX * 3.6f, y + a.lookY * 3.6f, either(a.isSurprised, 2.4f, 4f), ground)
    }
}

/** Two blades on a round hand, open so many degrees each. */
private fun Crayon.crabClaw(size: Float, open: Float) {
    at(0f, 0f, wide = size, high = size) {
        for (side in floatArrayOf(-1f, 1f)) {
            at(side * 5f, -8f, turn = side * open) {
                part(from(side * 7f, 4f) {
                    curve(side * 15f, -14f, side * 9f, -34f, side * -3f, -44f)
                    curve(side * -3f, -28f, side * -5f, -14f, side * -6f, 4f)
                    close()
                }, ink, 7f)
            }
        }
        disc(0f, 0f, 16.5f, ground)
        disc(0f, 0f, 13f, fill)
    }
}

/** The digger of the golf course, behind its glasses. */
private fun Crayon.moleActor(a: Acting) {
    val coat = shade(0.42f)
    val turned = 3f + a.lookX * 2.5f
    val waddle = sin(a.step) * 4f * a.stride
    val cheer = either(a.isHappy, 1f, 0f)
    for (side in floatArrayOf(-1f, 1f)) {
        val lift = max(0f, side * cos(a.step)) * 5f * a.stride
        oval(side * 13f - 9f, 38f - lift, side * 13f + 13f, 46.5f - lift, ink)
    }
    at(0f, 41f, turn = waddle + 4f * a.doze) {
        at(0f, -44f) {
            part(from(-26f, 36f) {
                curve(-31f, 2f, -25f, -37f, 0f, -37f)
                curve(25f, -37f, 31f, 2f, 26f, 36f)
                curve(22f, 44f, -22f, 44f, -26f, 36f)
                close()
            }, coat)
            oval(-15f + turned, 14f, 17f + turned, 40f, shade(0.56f))
            at(turned, 2f * a.doze + a.lookY) {
                // His teeth, under the snout
                if (a.isHappy || a.isSurprised) oval(-9f, 3f, 9f, 16f, ground)
                box(-6f, 6f, -0.6f, 14f, 1.5f, ink)
                box(0.6f, 6f, 6f, 14f, 1.5f, ink)
                oval(-16f, -13f, 16f, 9f, shade(0.74f))
                oval(-7f, -13f, 7f, -3f, ground)
                oval(-6f, -12f, 6f, -4f, fill)
                line(-6f, -20f, 6f, -20f, ink, 3f)
                for (side in floatArrayOf(-1f, 1f)) moleGlass(a, side * 12f, -20f)
            }
            for (side in floatArrayOf(-1f, 1f)) {
                val hand = slide(24f, -16f - 4f * abs(sin(time * 11f)), cheer) - either(a.isSurprised, 12f, 0f) + 3f * a.doze - side * sin(a.step) * 5f * a.stride
                val handX = side * slide(31f, 36f, cheer)
                limb(from(side * 24f, 12f) { bend(side * 33f, 14f, handX, hand) }, coat, 10f)
                val way = either(hand < 12f, -1f, 1f)
                each(3) { claw -> line(handX - 4f + claw * 4f, hand + way * 2f, handX - 5f + claw * 5f, hand + way * 8.5f, ink, 2.8f) }
            }
        }
    }
    rays(a, -23f, -29f, -40f)
}

private fun Crayon.moleGlass(a: Acting, x: Float, y: Float) {
    disc(x, y, 11.5f, ground)
    disc(x, y, 9.2f, ink)
    if (a.isHappy) {
        arc(x, y + 2.8f, 5.2f, 200f, 140f, ground, 2.8f)
    } else if (a.doze > 0.5f || a.isBlinking && !a.isSurprised) {
        arc(x, y - 2.4f, 5.2f, 25f, 130f, ground, 2.6f)
    } else {
        disc(x + a.lookX * 3.8f, y + a.lookY * 3.4f, either(a.isSurprised, 2.3f, 3.8f), ground)
    }
}

/** The card player, up from his table. */
private fun Crayon.foxActor(a: Acting) {
    val down = 13f * a.doze
    val wag = sin(time * either(a.isHappy, 8f, 1.7f)) * either(a.isHappy, 9f, 4f) * (1f - a.doze)
    // A brush as large as he is, which keeps him warm at night
    if (!a.isAsleep) at(-24f, 22f, turn = wag - 12f * a.start) { foxBrush() }
    leg(a, -17f, 28f + down, 3.1f, 7f, fill, shade(0.6f))
    leg(a, 12f, 28f + down, 0f, 7f, fill, shade(0.6f))
    leg(a, -24f, 28f + down, 0f, 7f, fill, ink)
    leg(a, 18f, 28f + down, 3.1f, 7f, fill, ink)
    part(from(-31f, 22f + down) {
        curve(-31f, 8f + down, -16f, 9f + down, -3f, 9f + down)
        curve(12f, 9f + down, 25f, 4f + down, 25f, 18f + down)
        curve(25f, 32f + down, 12f, 32f + down, 0f, 31f + down)
        curve(-18f, 31f + down, -31f, 35f + down * 0.7f, -31f, 22f + down)
        close()
    }, fill)
    part(from(6f, 9f + down) { bend(4f, 24f + down, 15f, 31f + down); bend(26f, 26f + down, 25f, 12f + down); close() }, ink, 3f)
    at(14f, -7f + 24f * a.doze + sin(time * 2.2f) * 0.6f, turn = 2.5f * sin(time * 1.4f) * (1f - a.doze) + 8f * a.doze, wide = 0.54f, high = 0.54f) { foxHead(a) }
    if (a.isAsleep) at(-33f, 38f, turn = 78f + sin(time * 1.1f), wide = 0.9f, high = 0.9f) { foxBrush() }
    rays(a, -14f, -31f, -34f)
}

private fun Crayon.foxBrush() {
    part(from(2f, 6f) { curve(-22f, 12f, -30f, -12f, -15f, -41f); curve(-4f, -30f, 8f, -14f, 6f, 2f); close() }, fill)
    fill(from(-23.5f, -16f) { bend(-22f, -30f, -15f, -41f); bend(-6f, -31f, -2f, -20f); to(-8f, -23f); to(-12f, -17f); to(-17f, -21f); close() }, ink)
}

private fun Crayon.foxHead(a: Acting) {
    for (side in floatArrayOf(-1f, 1f)) {
        at(side * -28f, -28f, turn = side * (6f * a.start - 14f * a.doze), wide = side) {
            at(28f, 28f) {
                part(from(-46f, -12f) { bend(-52f, -46f, -46f, -64f); bend(-22f, -58f, -6f, -38f); close() }, fill, 8f)
                fill(from(-39f, -32f) { bend(-41f, -46f, -39f, -54f); bend(-29f, -49f, -21f, -41f); close() }, ground)
            }
        }
    }
    part(from(0f, -46f) {
        curve(28f, -46f, 48f, -38f, 50f, -12f)
        to(62f, 10f)
        curve(44f, 18f, 32f, 42f, 0f, 42f)
        curve(-32f, 42f, -44f, 18f, -62f, 10f)
        to(-50f, -12f)
        curve(-48f, -38f, -28f, -46f, 0f, -46f)
        close()
    }, fill, 8f)
    part(from(-60f, 9f) {
        curve(-36f, 2f, -18f, 4f, -10f, 8f)
        bend(0f, 0f, 10f, 8f)
        curve(18f, 4f, 36f, 2f, 60f, 9f)
        curve(44f, 18f, 32f, 42f, 0f, 42f)
        curve(-32f, 42f, -44f, 18f, -60f, 9f)
        close()
    }, ink, 5f)
    oval(-9f, 7f, 9f, 19f, ground)
    if (a.isHappy || a.isSurprised || a.isAsleep) { mouth(a, 2f, 26f, 11f, ground) } else { trace(from(-13f, 26f) { bend(4f, 35f, 16f, 20f) }, ground, 4.5f) }
    for (side in floatArrayOf(-1f, 1f)) {
        eye(a, side * 22f, -13f, 11f, ink, ground, 3f)
        if (!a.isHappy && !a.isAsleep) line(side * 13f, either(a.isSurprised, -36f, -27f), side * 30f, -31f, ground, 4.5f)
    }
}

/** As stubborn as on its road, its blanket on its back. */
private fun Crayon.muleActor(a: Acting) {
    val coat = shade(0.58f)
    val dark = shade(0.3f)
    val swish = 6f * sin(time * 3.1f) * max(0.3f, sin(time * 0.7f)) * (1f - a.doze)
    trace(from(-34f, 6f) { bend(-44f, 6f, -43f - swish * 0.3f, 18f) }, coat, 4.5f)
    oval(-47f - swish * 0.4f, 15f, -38f - swish * 0.4f, 32f, dark)
    leg(a, -21f, 24f, 3.1f, 7f, shade(0.42f), dark)
    leg(a, 9f, 24f, 0f, 7f, shade(0.42f), dark)
    leg(a, -28f, 24f, 0f, 7f, coat, dark)
    leg(a, 15f, 24f, 3.1f, 7f, coat, dark)
    at(20f, 4f, turn = 30f * a.doze) {
        at(-20f, -4f) {
            each(5) { tuft -> disc(3f + tuft * 2.6f, 0f - tuft * 5.5f, 5.5f, dark) }
            part(from(4f, 6f) { curve(8f, -6f, 10f, -12f, 11f, -18f); to(27f, -8f); curve(26f, 2f, 25f, 12f, 19f, 20f); close() }, coat, 3f)
        }
    }
    part(from(-36f, 12f) {
        curve(-36f, -6f, -18f, 0f, -6f, -1f)
        curve(8f, -3f, 23f, -5f, 23f, 11f)
        curve(23f, 28f, 2f, 29f, -8f, 29f)
        curve(-26f, 29f, -36f, 26f, -36f, 12f)
        close()
    }, coat)
    val blanket = from(-21f, -1f) { bend(-9f, 1f, 4f, -2f); to(6f, 18f); bend(-8f, 22f, -23f, 18f); close() }
    fill(blanket, fill)
    line(-21f, 5f, 4.5f, 5f, ground.faded(0.45f), 2.2f)
    line(-21.5f, 12f, 5f, 12f, ground.faded(0.45f), 2.2f)
    each(5) { thread -> line(-21f + thread * 6.4f, 20f, -21f + thread * 6.4f, 23.5f, fill, 2.2f) }
    at(18f + 6f * a.doze, -10f + 17f * a.doze + sin(time * 2f) * 0.6f, turn = either(a.isHappy, -10f + 4f * sin(time * 11f), either(a.isSurprised, -6f, 4f)) + 36f * a.doze, wide = 0.66f, high = 0.66f) { muleFace(a) }
    rays(a, -4f, -30f, -38f)
}

private fun Crayon.muleFace(a: Acting) {
    val twitch = 9f * sin(time * 21f) * max(0f, sin(time * 1.3f) - 0.9f) * 10f
    val dark = shade(0.3f)
    for (side in floatArrayOf(1f, 0f)) {
        at(-5f + side * 11f, -11f, turn = -16f + side * 26f + twitch * side - (34f - side * 16f) * a.doze - 8f * a.start) {
            oval(-10f, -41f, 10f, 6f, ground)
            oval(-7f, -38f, 7f, 4f, pick(side == 1f, shade(0.44f), shade(0.58f)))
            oval(-3.5f, -32f, 3.5f, -6f, pick(side == 1f, dark, fill))
        }
    }
    // Its lower jaw, and its teeth
    val gape = either(a.isHappy, 21f + 6f * sin(time * 11f), either(a.isSurprised, 15f, 0f))
    if (gape > 0f) {
        at(12f, 10f, turn = gape) {
            part(from(-8f, -4f) { curve(0f, 12f, 20f, 16f, 29f, 10f); curve(33f, 4f, 28f, -2f, 20f, -2f); close() }, shade(0.75f), 5f)
            box(12f, -4f, 28f, 2f, 2f, ink)
        }
    }
    val skull = from(-17f, -6f) {
        curve(-12f, -23f, 12f, -22f, 23f, -11f)
        curve(33f, -4f, 44f, -4f, 46f, 6f)
        curve(47f, 17f, 37f, 20f, 27f, 17f)
        curve(12f, 15f, -6f, 21f, -16f, 9f)
        close()
    }
    part(skull, shade(0.58f), 7f)
    clip(25f, -30f, 60f, 30f) { fill(skull, shade(0.9f)) }
    disc(39f, 3f, 2.6f, dark)
    if (gape > 0f) { box(26f, 14f, 42f, 19f, 2f, ink) } else { trace(from(29f, 12.5f) { bend(36f, 15f, 43f, 10.5f) }, dark, 2.8f) }
    eye(a, 9f, -5f, 8.5f, ink, ground, 2f)
    // Heavy under a stubborn brow
    if (!a.isHappy && !a.isSurprised && a.doze < 0.5f && !a.isBlinking) {
        clip(-3f, -16f, 21f, -8f) { disc(9f, -5f, 10.5f, shade(0.44f)) }
        line(0f, -9f, 18f, -7f, ground, 2.8f)
    }
    each(3) { lock -> line(-7f + lock * 4f, -18f, 0f + lock * 5f, -12f + lock, dark, 5f) }
}

/** The teddy bear that has lost its balloon. */
private fun Crayon.bearActor(a: Acting) {
    val fur = shade(0.72f)
    val down = 5f * a.doze
    val waddle = sin(a.step) * 4f * a.stride
    for (side in floatArrayOf(-1f, 1f)) {
        val lift = max(0f, side * cos(a.step)) * 5f * a.stride
        val footX = side * slide(11f, 17f, a.doze) + 2f
        oval(footX - 12.5f, 29.5f - lift, footX + 12.5f, 48f - lift, ground)
        oval(footX - 10f, 32f - lift, footX + 10f, 46f - lift, fur)
        oval(footX - 5f, 36f - lift, footX + 5f, 43.5f - lift, shade(0.5f))
    }
    at(0f, 44f, turn = waddle) {
        at(0f, -44f + down) {
            oval(-21.5f, -0.5f, 21.5f, 39f, ground)
            oval(-19f, 2f, 19f, 36.5f, fur)
            oval(-10f, 12f, 13f, 33f, shade(0.9f))
            for (side in floatArrayOf(-1f, 1f)) {
                val up = either(a.isHappy, 30f + 4f * sin(time * 11f + side), either(a.isSurprised, 15f, 0f))
                val swing = side * sin(a.step) * 4f * a.stride
                limb(from(side * 16f, 10f) { bend(side * 27f, 14f - up * 0.5f, side * (28f + up * 0.14f), 23f - up + swing) }, fur, 11f)
            }
            at(0f, 4f, turn = 4f * sin(time * 1.5f) * (1f - a.doze) + 9f * a.doze) { at(0f, -4f) { bearHead(a, fur) } }
            part(through(0f, 8f, 11f, 2f, 11f, 14f, 0f, 8f, -11f, 2f, -11f, 14f), fill, 4f)
            disc(0f, 8f, 3.4f, ground)
            disc(0f, 8f, 2.2f, fill)
        }
    }
    rays(a, 29f, -27f, 48f)
}

private fun Crayon.bearHead(a: Acting, fur: Int) {
    for (side in floatArrayOf(-1f, 1f)) {
        disc(side * 19f, -31f, 12f, ground)
        disc(side * 19f, -31f, 9.5f, fur)
        disc(side * 19f, -31f, 5f, shade(0.5f))
    }
    oval(-28.5f, -38.5f, 28.5f, 7.5f, ground)
    oval(-26f, -36f, 26f, 5f, fur)
    val x = 3f + a.lookX * 3f
    val y = a.lookY * 2f
    oval(x - 12f, -14f + y, x + 12f, 3f + y, shade(0.95f))
    oval(x - 4.6f, -12.5f + y, x + 4.6f, -6.5f + y, ground)
    mouth(a, x, -3f + y, 4.6f, ground)
    for (side in floatArrayOf(-1f, 1f)) {
        val eyeX = x + side * 11.5f
        val eyeY = -18.5f + y
        if (a.isHappy || a.isSurprised || a.doze > 0.5f || a.isBlinking) {
            eye(a, eyeX, eyeY, 4.6f, ink, ground, 2f)
        } else {
            oval(eyeX - 3.6f, eyeY - 4.2f * (1f - a.doze), eyeX + 3.6f, eyeY + 4.2f * (1f - a.doze), ground)
            disc(eyeX + 1.2f, eyeY - 1.6f, 1.3f * (1f - a.doze), ink)
        }
    }
}

/** The liar, whose nose grows with what he did not expect. */
private fun Crayon.puppetActor(a: Acting) {
    val down = 7f * a.doze
    val wood = shade(0.68f)
    val sleeve = shade(0.55f)
    val sway = 2f * sin(time * 1.9f)
    each(2) { one ->
        val phase = one * 3.1416f
        val swing = sin(a.step + phase) * 8f * a.stride
        val lift = max(0f, cos(a.step + phase)) * 5f * a.stride
        val hip = -9f + one * 9f
        line(hip, 28f + down * 0.6f, hip + swing, 40f - lift, ground, 10f)
        line(hip, 28f + down * 0.6f, hip + swing, 40f - lift, sleeve, 5.5f)
        box(hip + swing - 5.5f, 38f - lift, hip + swing + 11f, 46.5f - lift, 4f, ground)
        box(hip + swing - 4f, 39.5f - lift, hip + swing + 9.5f, 46f - lift, 3.2f, fill)
    }
    part(from(-12f, 9f + down) {
        to(5f, 9f + down)
        curve(12f, 18f + down, 12f, 24f + down * 0.7f, 11f, 30f + down * 0.6f)
        to(-18f, 30f + down * 0.6f)
        curve(-19f, 26f + down * 0.7f, -19f, 18f + down, -12f, 9f + down)
        close()
    }, shade(0.42f))
    disc(5f, 21f + down, 2f, ground)
    disc(5.5f, 27f + down * 0.7f, 2f, ground)
    // A hand on his heart, or in the air
    val up = either(a.isHappy, 1f, either(a.isSurprised, 0.6f, 0f))
    val pace = sin(a.step) * 5f * a.stride
    val elbowX = slide(-1f, 14f, up)
    val elbowY = slide(26f, 20f, up) + down
    val handX = slide(7f, 27f, up) + pace
    val handY = slide(23f, 9f - 3f * sin(time * 11f), up) + down
    limb(from(-10f, 15f + down) { to(elbowX, elbowY); to(handX, handY) }, sleeve, 6f)
    disc(handX, handY, 6f, ground)
    disc(handX, handY, 4.6f, shade(0.8f))
    each(4) { ruff -> disc(-15f + ruff * 7f, 9f + down, 6.6f, ground) }
    each(4) { ruff -> disc(-15f + ruff * 7f, 9f + down, 5f, ink) }
    at(-4f, 6f + down, turn = 2f * sin(time * 1.4f) * (1f - a.doze) + 13f * a.doze) { at(4f, -6f) { puppetHead(a, wood, sway) } }
    rays(a, 16f, -30f, 42f)
}

private fun Crayon.puppetHead(a: Acting, wood: Int, sway: Float) {
    val long = either(a.isSurprised, 31f - 12f * a.start, 22f)
    disc(-6f, -12f, 23.5f, ground)
    disc(-9f, -11f, 20f, shade(0.3f))
    fill(from(-15f, -27f) { curve(2f, -34f, 16f, -27f, 16f, -11f); curve(16f, 0f, 12f, 8f, -1f, 8.5f); curve(-14f, 8f, -19f, -6f, -15f, -27f); close() }, wood)
    disc(-14f, -9f, 6f, ground)
    disc(-14f, -9f, 4.6f, wood)
    disc(-1f, -2f, 4.2f, fill.faded(0.45f))
    // His nose, which is a bar
    box(11f, -15.5f, 15f + long, -4.5f, 5.5f, ground)
    box(9f, -13.5f, 13f + long, -6.5f, 3.5f, fill)
    mouth(a, 8f, 1f, 5f, ground)
    eye(a, 5f, -17f, 5f, ink, ground, 1.8f)
    val cone = from(-26f, -20f) { curve(-30f, -28f, -33f, -36f, -35f + sway, -46f); curve(-18f, -46f, 2f, -42f, 12f, -27f); curve(0f, -32f, -14f, -30f, -26f, -20f); close() }
    part(cone, fill, 5f)
    val brim = from(-26f, -19.5f) { curve(-14f, -30f, 0f, -32f, 13f, -26.5f) }
    trace(brim, ground, 8.5f)
    trace(brim, shade(0.85f), 5f)
    at(-13f, -31f, turn = -30f + sway * 2f) { part(from(0f, 0f) { bend(8f, -8f, 21f, -3f); bend(9f, 4f, 0f, 0f); close() }, ink, 3f) }
}
