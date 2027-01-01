package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// What GrandFinale remembers of the levels, small and around the middle of each. Drawn the same on iPhone, in MemoriesDrawing.swift.

/** The button of the first levels. */
internal fun Crayon.plainKey(x: Float, y: Float, sign: String, colour: Int, size: Float) {
    at(x, y, wide = size, high = size) {
        box(-52f, -32f, 52f, 32f, 20f, colour)
        write(sign, 0f, 0f, 26f, onFill)
    }
}

/** 4: the ball at one end of its lane, and a skittle at the other; [way] tells where the ball is, from its end. */
internal fun Crayon.smallLane(x: Float, y: Float, side: Float, way: Float, hit: Float) {
    at(x, y) {
        box(-170f, 30f, 170f, 44f, 7f, shade(0.3f))
        each(3) { mark ->
            val arrow = (mark - 1) * 24
            trace(through(arrow + side * 5, 51f, arrow - side * 4, 57f, arrow + side * 5, 63f, isClosed = false), shade(0.6f), 3f)
        }
        val stands = -side * 142
        if (hit <= 0) {
            skittle(stands, 30f, 1f, sin(time * 2) * 2, side, way, 1f)
        } else if (hit < 0.6f) {
            skittle(stands - side * hit * 170, 30 - hit * 300 + hit * hit * 560, 1f, -side * hit * 620, 0f, 1f, 1 - hit * 1.6f)
        }
        val ball = side * (142 - way * 252)
        bowl(ball, 9f, 21f, ball * 2.6f)
    }
}

/** 17: the button in the snow, under which it melts as it is held. */
internal fun Crayon.coldButton(x: Float, y: Float, warm: Float, held: Float) {
    fill(from(-190f, y + 52) {
        bend(-90f, y + 30, 0f, y + 42)
        bend(90f, y + 30, 190f, y + 52)
        bend(0f, y + 68, -190f, y + 52)
        close()
    }, shade(0.82f))
    if (warm > 0.03f) oval(x - 90 * warm, y + 40, x + 90 * warm, y + 40 + 16 * warm, shade(0.24f))
    coldOrWarm(x, y, warm, held)
    buddy(x, y, 1f, 0f, either(held > 0.5f, 0f, 0.5f), held, 0f, 0f, 0f)
    each(12) { flake ->
        val fall = mod(time * 0.3f + flake * 0.37f, 1f)
        disc(-180 + mod(flake * 97, 360f) + 8 * sin(time + flake), y - 62 + fall * 110, 2.4f, ink.faded(0.7f * (1 - warm)))
    }
}

/** 27: the accordion, pulled open. */
internal fun Crayon.smallAccordion(x: Float, y: Float, half: Float) {
    at(x, y) {
        each(8) { fold ->
            val left = -half + fold * half / 4
            fill(through(left, -34f, left + half / 8, -42f, left + half / 8, 42f, left, 34f), fill)
            fill(through(left + half / 8, -42f, left + half / 4, -34f, left + half / 4, 34f, left + half / 8, 42f), fill.faded(0.6f))
        }
        for (side in floatArrayOf(-1f, 1f)) {
            val middle = side * (half + 22)
            box(middle - 25, -49f, middle + 25, 49f, 12f, ground)
            box(middle - 22, -46f, middle + 22, 46f, 10f, ink)
            each(5) { row ->
                if (side < 0) {
                    disc(middle - 8, -32 + row * 16, 3.6f, ground)
                    disc(middle + 7, -32 + row * 16, 3.6f, ground)
                } else {
                    line(middle + 2, -32 + row * 16, middle + 18, -32 + row * 16, ground, 5f)
                }
            }
        }
    }
}

/** 14: the radio, whose knob turns and whose loudspeakers beat as it gets louder. */
internal fun Crayon.smallRadio(x: Float, y: Float, loud: Float, press: Float) {
    at(x, y) {
        trace(from(-44f, -36f) {
            to(-44f, -56f)
            to(44f, -56f)
            to(44f, -36f)
        }, shade(0.3f), 7f)
        line(92f, -38f, 116f, -66f, shade(0.5f), 3f)
        disc(117f, -67f, 4f, fill)
        box(-118f, -40f, 118f, 52f, 14f, shade(0.26f))
        for (side in floatArrayOf(-1f, 1f)) {
            val beat = abs(sin(time * 8)) * loud * 4
            disc(side * 74, 8f, 35f, shade(0.45f))
            disc(side * 74, 8f, 31 + beat, fill)
            disc(side * 74, 8f, 12 + beat, ground)
        }
        box(-26f, -28f, 26f, -4f, 4f, ground)
        disc(-11f, -16f, 6f, shade(0.7f))
        disc(11f, -16f, 6f, shade(0.7f))
        at(0f, 27f, turn = -130 + 250 * loud + press * 12) {
            disc(0f, 0f, 17f, shade(0.82f))
            line(0f, -5f, 0f, -12f, ground, 4f)
        }
        each(3) { note ->
            val way = mod(time * 0.8f + note / 3, 1f)
            val seen = loud * (1 - way)
            oval(-130 - way * 30 - 5, -24 - note * 14 - way * 26, -130 - way * 30 + 5, -16 - note * 14 - way * 26, ink.faded(seen))
            line(-126 - way * 30, -20 - note * 14 - way * 26, -126 - way * 30, -40 - note * 14 - way * 26, ink.faded(seen), 2.5f)
        }
    }
}

/** 15: the rocket, which lies until the phone stands up. */
internal fun Crayon.smallRocket(x: Float, y: Float, stands: Float) {
    line(x - 74, y + 46, x + 74, y + 46, shade(0.34f), 6f)
    at(x, y + 40 - 62 * stands, turn = -90 * (1 - stands)) {
        if (stands > 0.5f) {
            val flame = (stands - 0.5f) * (46 + 12 * sin(time * 50))
            fill(from(-13f, 52f) {
                bend(-13f, 52 + flame, 0f, 56 + flame * 1.6f)
                bend(13f, 52 + flame, 13f, 52f)
                close()
            }, fill)
        }
        for (side in floatArrayOf(-1f, 1f)) { fill(through(side * 15, 12f, side * 34, 50f, side * 15, 44f), fill) }
        fill(from(-17f, 48f) {
            curve(-28f, 10f, -20f, -30f, 0f, -60f)
            curve(20f, -30f, 28f, 10f, 17f, 48f)
            close()
        }, ink)
        fill(from(-15f, -28f) {
            bend(-9f, -46f, 0f, -60f)
            bend(9f, -46f, 15f, -28f)
            close()
        }, fill)
        disc(0f, -6f, 11f, shade(0.45f))
        disc(0f, -6f, 7.5f, ground)
    }
}

/** 40: the crack in the pipe and what comes out of it, over the duck. */
internal fun Crayon.smallLeak(x: Float, low: Float, held: Float, patched: Float) {
    fill(from(x - 120, low) {
        bend(x - 60, low - 8 + 3 * sin(time * 3), x, low)
        bend(x + 60, low + 8 + 3 * sin(time * 3), x + 120, low)
        bend(x, low + 30, x - 120, low)
        close()
    }, fill)
    if (held < 0.5f) {
        each(9) { drop ->
            val way = mod(time * 1.7f + drop / 9, 1f)
            disc(x + sin(drop * 2.1f) * 3, 12 + way * way * (low - 14), 4.5f, fill)
        }
    } else {
        each(6) { spray ->
            val way = mod(time * 3 + spray / 6, 1f)
            disc(x + (spray - 2.5f) * 15 * way, 14 - 18 * way + 40 * way * way, 2.6f, fill.faded(1 - way))
        }
    }
    // The duck looks up
    at(x + 58, low - 3 + 2 * sin(time * 2.6f), turn = 4 * sin(time * 2.6f + 1)) {
        fill(from(-24f, -14f) {
            curve(-16f, -9f, -8f, -12f, 0f, -11f)
            to(17f, -11f)
            curve(20f, 2f, 10f, 9f, -3f, 9f)
            curve(-16f, 9f, -23f, 0f, -24f, -14f)
            close()
        }, ink)
        disc(-10f, -23f, 10.5f, ink)
        fill(through(-19f, -25f, -31f, -23f, -19f, -19f), fill)
        disc(-13f, -25f, 2.2f, ground)
    }
    line(x - 8, -7f, x + 3, 0f, ground, 4f)
    line(x + 3, 0f, x - 4, 8f, ground, 4f)
    if (patched > 0) arc(x, 0f, 30f, -90f, 360 * min(1f, patched), ink, 5f)
}

// Those of the HARDCORE mode

/** 5: three numbers side by side. */
internal fun Crayon.threeNumbers(y: Float, first: String, second: String, third: String, beat: Float) {
    val size = 62 * (1 + 0.1f * beat)
    write(first, -190f, y, size, ink)
    write(second, 0f, y, size, ink)
    write(third, 190f, y, size, ink)
}

/** 48: the dial of the tower, until the fog hides it, and its bell. */
internal fun Crayon.smallTower(x: Float, y: Float, turn: Float, hidden: Float, ring: Float) {
    at(x, y) {
        fill(through(-46f, -44f, 0f, -72f, 46f, -44f), fill)
        box(-40f, -44f, 40f, 62f, 5f, shade(0.3f))
        disc(0f, 0f, 31f, ink)
        each(8) { mark ->
            val way = mark * PI.toFloat() / 4
            line(24 * sin(way), -24 * cos(way), 28 * sin(way), -28 * cos(way), ground, 3f)
        }
        at(0f, 0f, turn = turn * 360) { line(0f, 0f, 0f, -23f, pick(ring > 0, fill, ground), 4f) }
        disc(0f, 0f, 3.5f, ground)
        at(-66f, 10f, turn = 18 * ring * sin(time * 40)) {
            line(0f, -20f, 24f, -20f, shade(0.3f), 5f)
            fill(from(-18f, 20f) {
                bend(-11f, 14f, -11f, 0f)
                curve(-10f, -18f, 10f, -18f, 11f, 0f)
                bend(11f, 14f, 18f, 20f)
                close()
            }, fill)
        }
        if (hidden > 0.02f) {
            each(9) { puff -> disc(-44 + mod(puff, 3f) * 44 + (1 - hidden) * 190 + 4 * sin(time + puff), -52 + (puff - mod(puff, 3f)) / 3 * 46, 36f, shade(0.26f)) }
            write("?", (1 - hidden) * 190, 0f, 44f, shade(0.6f))
        }
    }
}

/** 7: a lace with two knots; the end that was pulled is used up. */
internal fun Crayon.smallLace(x: Float, y: Float, knots: Float, used: Float, pullSide: Float, pull: Float) {
    at(x, y) {
        for (side in floatArrayOf(-1f, 1f)) {
            val far = 128 + either(pullSide == side, pull, 0f)
            trace(from(0f, 0f) { curve(side * 20, 34f, side * 76, 60f, side * far, 44f) }, pick(used == side, shade(0.45f), fill), 12f)
            disc(side * far, 44f, 4f, onFill)
            trace(from(0f, 0f) {
                curve(side * 46, -66f, side * 132, -62f, side * 116, -14f)
                curve(side * 104, 22f, side * 46, 14f, 0f, 0f)
            }, ground, 19f)
            trace(from(0f, 0f) {
                curve(side * 46, -66f, side * 132, -62f, side * 116, -14f)
                curve(side * 104, 22f, side * 46, 14f, 0f, 0f)
            }, fill, 12f)
        }
        each(2) { one ->
            if (one < knots) {
                box(-18f, -18 - one * 24, 18f, 16 - one * 24, 10f, ground)
                box(-15f, -15 - one * 24, 15f, 13 - one * 24, 8f, fill)
                line(-5f, -7 - one * 24, -3f, 5 - one * 24, onFill, 2.5f)
                line(4f, -7 - one * 24, 6f, 5 - one * 24, onFill, 2.5f)
            }
        }
    }
}

/** 19: a button that begs to be pressed, more and more. */
internal fun Crayon.begging(x: Float, y: Float, more: Float) {
    val hop = abs(sin(time * 7)) * more * 14
    buddy(x, y - hop, 1f, sin(time * 3), -0.3f, 0f, 0f, 0f, 0f)
    each(3) { ray ->
        val way = (ray - 1) * 0.5f
        line(x + 92 * sin(way), y - hop - 6 - 64 * cos(way), x + 104 * sin(way), y - hop - 6 - (72 + 10 * more) * cos(way), ink.faded(max(0f, sin(time * 7)) * more), 4f)
    }
}
