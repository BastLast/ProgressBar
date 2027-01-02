package com.bastlast.progressbar.levels

import android.graphics.PointF
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The liar of LyingBar, whose nose is the bar. Drawn the same on iPhone, in PuppetDrawing.swift.

/**
 * The workbench he was made on, and three more to come, who follow the end of the nose with their eyes: [lie] is how much
 * of it is left, [boast] how much they have to listen to.
 */
internal fun Crayon.workbench(right: Float, low: Float, tip: Float, lie: Float, boast: Float, glee: Float) {
    box(-right - 8, 204f, right + 8, low + 4, 0f, shade(0.09f))
    // Shavings
    each(7) { curl ->
        val x = -150 + curl * 83 + 12 * sin(curl * 5)
        val y = 211 + 6 * sin(curl * 3)
        arc(x, y, 7f, curl * 50, 230f, shade(0.3f), 2.5f)
        arc(x, y, 3f, curl * 50 + 150, 200f, shade(0.3f), 2.5f)
    }
    for (leg in floatArrayOf(-96f, 292f)) box(leg - 8, 140f, leg + 8, 206f, 3f, shade(0.2f))
    box(-122f, 168f, 318f, 176f, 0f, shade(0.16f))
    box(-134f, 130f, 330f, 144f, 5f, shade(0.32f))
    // A saw, just in case
    at(262f, 128f, turn = -7f) {
        fill(through(-52f, -5f, 26f, -25f, 26f, 0f, -52f, 0f), shade(0.5f))
        each(13) { tooth -> fill(through(26 - tooth * 6, -0.5f, 20 - tooth * 6, -0.5f, 20 - tooth * 6, 4f), shade(0.5f)) }
        frame(27f, -28f, 52f, 1f, 9f, shade(0.72f), 7f)
    }
    each(3) { one ->
        val x = -74 + one * 92
        val shakes = sin(time * 9 + one) * boast * 3.5f
        val hop = glee * abs(sin(time * 7 + one * 1.1f)) * 7
        unfinished(x, 110 - hop, shakes, min(1f, max(-1f, (tip - x) / 130f)), lie, glee, one)
    }
}

/** A head without a hat yet, on a peg: its nose is a button, as it has not lied so far. */
private fun Crayon.unfinished(x: Float, y: Float, shakes: Float, gaze: Float, lie: Float, glee: Float, one: Float) {
    box(x - 4, y + 10, x + 4, 130f, 0f, shade(0.45f))
    box(x - 11, 123f, x + 11, 131f, 3f, shade(0.45f))
    disc(x, y, 22f, ground)
    disc(x, y, 19f, shade(0.55f))
    val middle = x + shakes + gaze * 3
    val blinks = mod(time + one * 1.3f, 3.7f) < 0.12f
    for (side in floatArrayOf(-1f, 1f)) {
        if (blinks) {
            line(middle + side * 7 - 3, y - 4, middle + side * 7 + 3, y - 4, ground, 2f)
        } else {
            disc(middle + side * 7, y - 4, 4.6f, ink)
            disc(middle + side * 7 + gaze * 2, y - 5.5f, 2.3f, ground)
        }
    }
    disc(middle, y + 3, 2.8f, fill)
    // They frown at a lie, and smile at the truth
    smile(middle, y + 10, 5f, glee * 2 - lie, ground, 2f)
}

/** Bent up for a smile, down for a pout. */
private fun Crayon.smile(x: Float, y: Float, wide: Float, joy: Float, colour: Int, width: Float) {
    trace(from(x - wide, y - joy * wide * 0.3f) { bend(x, y + joy * wide * 0.9f, x + wide, y - joy * wide * 0.3f) }, colour, width)
}

/** The nose, as long as the lie, over the groove of a bar that is not that full. Its rings go in with it. */
internal fun Crayon.nose(face: Float, long: Float, end: Float, seen: Float) {
    if (seen > 0f) box(face - 10, -7f, end, 7f, 7f, track.faded(seen))
    val tip = face + long
    box(face - 20, -14f, tip + 3, 14f, 14f, ground)
    box(face - 20, -10.5f, tip, 10.5f, 10.5f, fill)
    each(12) { ring ->
        val x = tip - 30 - ring * 54
        if (x > face + 8) arc(x - 14, 0f, 16f, -32f, 64f, onFill.faded(0.3f), 2.5f)
    }
    if (long > 30f) line(face + 12, -5.5f, tip - 16, -5.5f, ink.faded(0.3f), 2.5f)
}

/** A twig has had the time to grow there. */
internal fun Crayon.twig(x: Float, grown: Float) {
    if (grown < 0.05f) return
    at(x, 9f, turn = 4 * sin(time * 1.7f), wide = grown, high = grown) {
        trace(from(0f, 0f) { bend(2f, 12f, 11f, 20f) }, fill, 4f)
        for (side in floatArrayOf(0f, 1f)) {
            at(5 + side * 6, 10 + side * 10, turn = 70 - side * 75) {
                fill(from(0f, 0f) {
                    bend(9f, -9f, 20f, 0f)
                    bend(9f, 9f, 0f, 0f)
                    close()
                }, shade(0.6f))
            }
        }
    }
}

/** Somebody who took the nose for a branch. */
internal fun Crayon.bird(x: Float, y: Float, side: Float, flap: Float) {
    at(x, y, wide = side) {
        if (flap < 0.1f) {
            line(-2f, -6f, -2f, 0f, shade(0.5f), 2f)
            line(3f, -6f, 3f, 0f, shade(0.5f), 2f)
        }
        fill(from(-7f, -12f) {
            to(-22f, -17f)
            to(-19f, -9f)
            close()
        }, shade(0.6f))
        oval(-12f, -21f, 10f, -4f, ink)
        disc(7f, -20f, 7.5f, ink)
        fill(through(13f, -23f, 21f, -19f, 13f, -16f), fill)
        disc(9f, -21.5f, 1.6f, ground)
        at(-3f, -14f, turn = flap * 50 * sin(time * 38)) { oval(-11f, -5f, 5f, 4 - flap * 3, shade(0.6f)) }
    }
}

/** Sitting on the log he comes from, a hand on his heart; and with that hand held out, once he has nothing to hide. */
internal fun Crayon.puppet(face: Float, breath: Float, glee: Float) {
    val x = face - 42
    box(x - 44, 136f, x + 34, 206f, 6f, shade(0.24f))
    oval(x - 44, 127f, x + 34, 145f, shade(0.38f))
    oval(x - 26, 131f, x + 16, 141f, shade(0.24f))
    line(x - 30, 156f, x - 30, 184f, shade(0.14f), 3f)
    line(x - 8, 162f, x - 8, 196f, shade(0.14f), 3f)
    // Legs, which never stop swinging
    each(2) { leg ->
        val knee = x + 36 + leg * 10
        val swing = 7 * sin(time * 2.1f + leg * 2.4f) + leg * 9
        limb(x + 4, 128f, knee, 134f, 9f, shade(pick(leg == 0f, 0.42f, 0.55f)))
        limb(knee, 134f, knee + swing, 176f, 9f, shade(pick(leg == 0f, 0.42f, 0.55f)))
        box(knee + swing - 7, 172f, knee + swing + 15, 184f, 6f, fill)
    }
    // A jacket with two buttons, and a collar
    val swell = breath * 4
    val coat = from(x - 15, 46f) {
        to(x + 13, 46f)
        curve(x + 24 + swell, 62f, x + 24 + swell, 100f, x + 23, 134f)
        to(x - 25, 134f)
        curve(x - 27 - swell, 100f, x - 27 - swell, 62f, x - 15, 46f)
        close()
    }
    trace(coat, ground, 7f)
    fill(coat, shade(0.42f))
    disc(x + 15, 92f, 3.2f, ground)
    disc(x + 16, 110f, 3.2f, ground)
    // The arm
    val elbowX = x + 26 + glee * 10
    val elbowY = 92 - glee * 18
    val handX = x + 4 + glee * 74
    val handY = 70 - glee * (30 + 3 * sin(time * 6))
    for (more in floatArrayOf(6f, 0f)) {
        line(x - 9, 64f, elbowX, elbowY, pick(more > 0f, ground, shade(0.62f)), 10 + more)
        line(elbowX, elbowY, handX, handY, pick(more > 0f, ground, shade(0.62f)), 10 + more)
        disc(handX, handY, 8 + more / 2, pick(more > 0f, ground, shade(0.8f)))
    }
    disc(elbowX, elbowY, 3f, ground)
    disc(x - 9, 64f, 3f, ground)
    each(4) { ruff -> disc(x - 16 + ruff * 10, 45f, 8.5f, ground) }
    each(4) { ruff -> disc(x - 16 + ruff * 10, 45f, 6.5f, ink) }
}

private fun Crayon.limb(x: Float, y: Float, toX: Float, toY: Float, wide: Float, colour: Int) {
    line(x, y, toX, toY, ground, wide + 6)
    line(x, y, toX, toY, colour, wide)
    disc(toX, toY, 2.6f, ground)
}

/** His head, in profile, [back] where the nose pushes it: where he looks, how wide his mouth is open, and how proud he is. */
internal fun Crayon.liar(face: Float, back: Float, lie: Float, look: PointF, open: Float, glee: Float) {
    val x = face - 42
    box(x - 6, 26f, x + 6, 44f, 0f, shade(0.5f))
    at(x, 36f, turn = -back) {
        at(-x, -36f) {
            disc(x, 0f, 45f, ground)
            // Hair, then the face, whose chin is a part of its own
            disc(x - 7, 2f, 39f, shade(0.3f))
            val skin = shade(0.68f)
            fill(from(x - 20, -30f) {
                curve(x + 14, -44f, x + 43, -28f, x + 42, 2f)
                curve(x + 42, 20f, x + 34, 38f, x + 8, 39f)
                curve(x - 18, 38f, x - 26, 10f, x - 20, -30f)
                close()
            }, skin)
            // An ear, a cheek
            disc(x - 17, 4f, 11f, ground)
            disc(x - 17, 4f, 8.5f, skin)
            disc(x - 17, 4f, 3.5f, shade(0.4f))
            disc(x + 8, 15f, 7 + glee * 2, fill.faded(0.35f + 0.4f * lie + 0.3f * glee))
            mouth(x + 26, 25f, lie, open, glee)
            eye(x + 19, -7f, look, lie, glee)
            hat(x, glee)
        }
    }
}

private fun Crayon.mouth(x: Float, y: Float, lie: Float, open: Float, glee: Float) {
    if (open > 0.05f) {
        // The jaw of a puppet: a piece of wood that drops
        oval(x - 11, y - 3 - open * 3, x + 11, y + 1 + open * 12, ground)
        oval(x - 6, y + open * 5, x + 8, y + open * 12, fill)
    } else if (lie > 0.5f) {
        // All teeth, and not at ease
        trace(from(x - 10, y + 1) {
            bend(x - 6, y - 4, x - 2, y)
            bend(x + 3, y + 5, x + 10, y - 3)
        }, ground, 3.5f)
    } else {
        smile(x, y, 10f, 1 - lie * 2 + glee * 0.6f, ground, 3.5f)
    }
}

private fun Crayon.eye(x: Float, y: Float, look: PointF, lie: Float, glee: Float) {
    if (glee > 0.5f) {
        arc(x, y + 3, 8f, 200f, 140f, ground, 4f)
    } else if (mod(time, 3.1f) < 0.12f) {
        line(x - 8, y, x + 8, y, ground, 4f)
    } else {
        oval(x - 10.5f, y - 12.5f, x + 10.5f, y + 12.5f, ground)
        oval(x - 8, y - 10, x + 8, y + 10, ink)
        disc(x + look.x * 4, y + look.y * 5.5f, 4f, ground)
    }
    // Raised in the middle as long as he lies
    line(x - 9, y - 17 + lie * 2, x + 9, y - 17 - lie * 5, shade(0.3f), 4.5f)
}

private fun Crayon.hat(x: Float, glee: Float) {
    val sway = 3 * sin(time * 1.9f) + glee * 5 * sin(time * 8)
    val cone = from(x - 41, -20f) {
        curve(x - 44, -52f, x - 40, -74f, x - 30 + sway, -98f)
        curve(x - 8, -78f, x + 18, -58f, x + 31, -33f)
        curve(x + 8, -42f, x - 18, -38f, x - 41, -20f)
        close()
    }
    trace(cone, ground, 8f)
    fill(cone, fill)
    trace(from(x - 42, -19f) { curve(x - 18, -38f, x + 8, -42f, x + 33, -32f) }, ground, 15f)
    trace(from(x - 42, -19f) { curve(x - 18, -38f, x + 8, -42f, x + 33, -32f) }, shade(0.85f), 9f)
    // A feather
    at(x - 22, -38f, turn = -58 + sway) {
        fill(from(0f, 0f) {
            bend(14f, -13f, 36f, -3f)
            bend(16f, 8f, 0f, 0f)
            close()
        }, ink)
        line(2f, 0f, 26f, -2f, shade(0.45f), 1.5f)
    }
}

/** It is hard work to look innocent. */
internal fun Crayon.sweat(face: Float, much: Float) {
    if (much < 0.05f) return
    each(3) { drop ->
        val way = mod(time * 1.1f + drop * 0.33f, 1f)
        disc(face - 78 - way * 16, -22 - 22 * sin(way * 3) + drop * 5 + way * 22, 3.2f * (1 - way * 0.5f), ink.faded(much * (1 - way)))
    }
}

/** What he says: always the same thing. [seen] is how much of it is there, [says] whether he is saying it or about to. */
internal fun Crayon.boast(left: Float, right: Float, seen: Float, says: Boolean) {
    if (seen < 0.02f) return
    val middle = (left + right) / 2
    val half = (right - left) / 2
    at(left, -50f, turn = pick(says, 1.6f * sin(time * 21), 0f), wide = seen, high = seen) {
        at(-left, 50f) {
            fill(through(left - 22, -34f, left + 8, -70f, left + 34, -60f), ink)
            box(left, -112f, right, -52f, 22f, ink)
            if (says) {
                write("100 %", middle, -94f, 20f, ground)
                box(middle - half + 16, -76f, middle + half - 16, -64f, 6f, fill)
                frame(middle - half + 16, -76f, middle + half - 16, -64f, 6f, ground, 2.5f)
            } else {
                each(3) { dot -> disc(middle - 20 + dot * 20, -82 - 5 * max(0f, sin(time * 14 - dot)), 5f, ground) }
            }
        }
    }
}
