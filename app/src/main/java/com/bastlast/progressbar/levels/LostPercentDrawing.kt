package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The last percent of NinetyNine, the door it runs through and what is behind. Drawn the same on iPhone, in LostPercentDrawing.swift.

/** The last percent of the bar of NinetyNine, as it is at an instant. */
internal class PercentPose {
    /** Its feet, or what it sits on; from there, it is so many times as large as it is drawn. */
    var x = 0f
    var y = 0f
    var size = GROWN

    /** Lying in the bar, from 0 to 1, its eyes shut or not. */
    var lie = 0f
    var sleep = 0f

    /** Where its legs are as it runs, in radians, and how wide they go; the side it goes to. */
    var stride = 0f
    var pace = 0f
    var way = 0f

    /** Where it looks. From 1 to -1, it turns its back. */
    var gazeX = 0f
    var gazeY = 0f
    var turn = 1f
    var isSeated = false
    var sad = 0f
    var fright = 0f

    companion object {
        /** Its size once it stands, and that of the place it has left in the bar. */
        const val GROWN = 1.35f
        const val ASLEEP = 0.74f
        const val HOLE = 24f
    }
}

/** Half as wide as the door is, and how high. */
internal const val DOOR_HALF = 38f
internal const val DOOR_TALL = 112f

/** Where things are in the first level, seen through its door. */
internal const val ROOM_HALF = 262f
internal const val ROOM_TOP = -150f
internal const val ROOM_BAR = 12f
internal const val ROOM_END = 200f
internal const val ROOM_KEY = 100f

/** A piece of the bar, its round end up, with eyes and two legs. */
internal fun Crayon.percent(pose: PercentPose, body: Int, face: Int) {
    val up = 1f - pose.lie
    val leg = either(pose.isSeated, 0f, 11f * up)
    val isBack = pose.turn < 0f
    at(pose.x, pose.y - 16f * pose.fright * either(pose.isSeated, 1f, 0.6f), turn = 90f * pose.lie, wide = pose.size, high = pose.size) {
        if (pose.isSeated) {
            // Over the bar it sits on, and on the other side of it once it has turned its back
            if (!isBack) {
                each(2) { one ->
                    val side = one * 2f - 1f
                    val swing = 5f * sin(time * 3.2f + one * 2.2f) * (1f - pose.sad)
                    limb(side * 5f, -2f, side * 5f + swing * 0.4f, 6f, body)
                    limb(side * 5f + swing * 0.4f, 6f, side * 5f + swing, 13f, body)
                    shoe(side * 5f + swing, 16f, side)
                }
            }
        } else if (up > 0.05f) {
            each(2) { one ->
                val phase = pose.stride + one * 3.1416f
                val footX = (one * 2f - 1f) * 5f * (1f - pose.pace * 0.7f) + pose.pace * 10f * cos(phase) * either(pose.way < 0f, -1f, 1f)
                val footY = -max(0f, pose.pace * 7f * sin(phase))
                limb((one * 2f - 1f) * 4.5f, -leg - 1f, footX, footY - 3f, body)
                shoe(footX, footY, either(pose.way == 0f, one * 2f - 1f, pose.way))
            }
        }
        at(0f, -leg, turn = pose.way * pose.pace * 9f * (1f - pose.sad), wide = max(0.18f, abs(pose.turn))) {
            val piece = from(-11f, 0f) {
                to(-11f, -22f)
                curve(-11f, -37f, 11f, -37f, 11f, -22f)
                to(11f, 0f)
                close()
            }
            if (pose.lie < 0.95f) trace(piece, ground, 4f)
            arms(pose, up, body)
            fill(piece, body)
            if (isBack) write("1%", 0f, -17f, 11.5f, face) else look(pose, body, face)
        }
    }
    if (pose.fright > 0.1f) write("!", pose.x + 32f, pose.y - 62f - 16f * pose.fright, 34f * min(1f, pose.fright * 2f), ink)
}

private fun Crayon.limb(x: Float, y: Float, toX: Float, toY: Float, colour: Int) {
    line(x, y, toX, toY, ground, 7.5f)
    line(x, y, toX, toY, colour, 4.2f)
}

private fun Crayon.shoe(x: Float, y: Float, way: Float) {
    oval(x - 5.5f + way * 1.5f, y - 6f, x + 5.5f + way * 1.5f, y + 1f, ground)
    oval(x - 4.2f + way * 1.5f, y - 5f, x + 4.2f + way * 1.5f, y, ink)
}

private fun Crayon.arms(pose: PercentPose, up: Float, body: Int) {
    if (up < 0.3f) return
    for (side in floatArrayOf(-1f, 1f)) {
        val swing = pose.pace * 5f * sin(pose.stride) * side * (1f - pose.sad)
        limb(side * 10f, -13f, side * (15f + 5f * pose.fright), -4f - 25f * pose.fright + swing + either(pose.isSeated, 3f, 0f), body)
    }
}

private fun Crayon.look(pose: PercentPose, body: Int, face: Int) {
    val y = -20.5f + pose.gazeY * 1.5f + pose.sad * 4f
    val isShut = pose.sleep > 0.5f || mod(time, 3.3f) < 0.11f && pose.fright < 0.1f
    for (side in floatArrayOf(-1f, 1f)) {
        val x = side * 5f + pose.gazeX * 0.9f
        if (isShut) {
            line(x - 3f, y, x + 3f, y, face, 2f)
        } else {
            disc(x, y, 4.8f + pose.fright, face)
            disc(x + pose.gazeX * 2.2f, y + pose.gazeY * 2f + pose.sad * 1.6f, 2.1f, body)
            // The lids of who is sorry
            if (pose.sad > 0.3f) {
                fill(through(x + side * 6f, y - 1f, x - side * 5f, y - 5.5f, x - side * 5f, y - 8f, x + side * 6f, y - 8f), body)
            }
        }
    }
    if (pose.sleep > 0.5f) return
    val low = -9.5f + pose.sad * 2f
    val joy = 1f - 2f * pose.sad
    if (pose.fright > 0.3f) {
        oval(pose.gazeX - 2.6f, low - 3f, pose.gazeX + 2.6f, low + 3.6f, face)
    } else {
        trace(from(pose.gazeX - 3.6f, low - joy) { bend(pose.gazeX, low + joy * 3.4f, pose.gazeX + 3.6f, low - joy) }, face, 1.9f)
    }
}

/** The wall, the floor and a souvenir of better days: a bar that had all of itself. */
internal fun Crayon.hallway(edge: Float, low: Float, floor: Float) {
    box(-edge, floor, edge, low + 4f, 0f, shade(0.1f))
    box(-edge, floor - 15f, edge, floor - 4f, 0f, shade(0.1f))
    line(-edge, floor, edge, floor, shade(0.34f), 3f)
    each(9) { one -> line((one - 4f) * 104f - 26f, floor + 10f + mod(one, 2f) * 8f, (one - 4f) * 104f + 26f, floor + 10f + mod(one, 2f) * 8f, shade(0.2f), 2.5f) }
    // A mat in front of the door
    oval(-58f, floor + 5f, 58f, floor + 21f, shade(0.26f))
    at(-206f, 74f, turn = 2.5f * sin(time * 0.9f)) {
        line(0f, -14f, -34f, 8f, shade(0.4f), 2.5f)
        line(0f, -14f, 34f, 8f, shade(0.4f), 2.5f)
        disc(0f, -14f, 3.4f, shade(0.6f))
        box(-62f, 8f, 62f, 62f, 5f, shade(0.42f))
        box(-54f, 16f, 54f, 54f, 2f, ground)
        box(-44f, 29f, 30f, 41f, 0f, fill)
        fill(from(29f, 29f) {
            to(38f, 29f)
            curve(46f, 29f, 46f, 41f, 38f, 41f)
            to(29f, 41f)
            close()
        }, fill)
        line(28.5f, 27f, 28.5f, 43f, ground, 2f)
        for (eye in floatArrayOf(33f, 39f)) { disc(eye, 34f, 2f, onFill) }
    }
}

/** The bar, as full as it can be without its last piece: [full] goes from 0 to 1, more once it has it back; [wobble] shakes the place left at its end. */
internal fun Crayon.shortBar(end: Float, full: Float, hole: Float, wobble: Float) {
    box(-end, -8f, end, 8f, 8f, pick(full > 1f, fill, track))
    if (full > 1f) return
    val edge = -end + (2f * end - PercentPose.HOLE) * full
    if (full > 0.01f) {
        clip(-end, -9f, edge, 9f) { box(-end, -8f, max(edge, -end + 16f) + 10f, 8f, 8f, fill) }
    }
    if (hole > 0f) {
        at(end - PercentPose.HOLE / 2f, 0f, turn = 14f * wobble, wide = 1f + 0.25f * abs(wobble), high = 1f + 0.5f * abs(wobble)) {
            val half = PercentPose.HOLE / 2f
            val gap = from(-half + 3f, -8f) {
                to(half - 8f, -8f)
                curve(half + 2.5f, -8f, half + 2.5f, 8f, half - 8f, 8f)
                to(-half + 3f, 8f)
                close()
            }
            fill(gap, ground.faded(hole))
            trace(gap, ink.faded(0.75f * hole), 2.2f)
        }
    }
}

/** What is around the door and behind it; [there] and [light] are the colours of the level it leads to. */
internal fun Crayon.doorway(floor: Float, open: Float, there: Int, light: Int) {
    val half = DOOR_HALF
    val top = floor - DOOR_TALL
    if (open > 0.02f) {
        fill(through(half - 14f * open - 8f, floor, half, floor, half + 30f, floor + 20f, half - 40f, floor + 20f), light.faded(0.35f))
    }
    box(-half - 12f, top - 12f, half + 12f, floor + 1f, 7f, ground)
    box(-half - 9f, top - 9f, half + 9f, floor + 1f, 6f, shade(0.45f))
    box(-half, top, half, floor, 2f, there)
    if (open > 0.02f) box(half - 8f, top, half, floor, 0f, light)
}

/** The door itself, hinged on its left, with the tile of the first level on it, and two eyes at its keyhole. */
internal fun Crayon.door(floor: Float, open: Float, rattle: Float, peek: Float, there: Int, light: Int) {
    val half = DOOR_HALF
    val top = floor - DOOR_TALL
    at(-half + 3f * rattle * sin(time * 46f), 0f, wide = 1f - 0.84f * open) {
        box(0f, top, 2f * half, floor - 1f, 3f, ground)
        box(0f, top, 2f * half - 1.5f, floor - 1f, 3f, shade(0.25f))
        box(half - 24f, top + 9f, half + 24f, top + 57f, 13f, there)
        frame(half - 24f, top + 9f, half + 24f, top + 57f, 13f, light, 2.6f)
        write("1", half, top + 33f, 32f, light)
        // The handle jumps when somebody tries it
        at(2f * half - 12f, top + 72f, turn = 22f * rattle * sin(time * 31f)) {
            disc(0f, 0f, 5f, ink)
            line(0f, 0f, -11f, 0f, ink, 4.5f)
        }
        val low = top + 84f
        fill(through(half - 11f, low + 2f, half + 5f, low + 2f, half + 8f, low + 23f, half - 14f, low + 23f), ground)
        disc(half - 3f, low, 13f, ground)
        if (peek > 0.03f) {
            clip(half - 16f, low - 12f, half + 10f, low + 11f) {
                for (side in floatArrayOf(-1f, 1f)) {
                    val y = low + 24f * (1f - peek)
                    if (mod(time, 1.7f) < 0.1f) {
                        line(half - 3f + side * 5.5f - 3f, y, half - 3f + side * 5.5f + 3f, y, ink, 2f)
                    } else {
                        disc(half - 3f + side * 5.5f, y, 4.8f, ink)
                        disc(half - 3f + side * 5.5f + 1.8f * sin(time * 2.3f), y, 2.2f, ground)
                    }
                }
            }
        }
    }
}

/** Somebody laughs behind the door. */
internal fun Crayon.giggle(floor: Float, much: Float) {
    if (much < 0.03f) return
    for (side in floatArrayOf(-1f, 1f)) {
        each(3) { one ->
            val near = DOOR_HALF + 18f + 5f * abs(sin(time * 17f + one))
            val y = floor - 52f + (one - 1f) * 17f
            line(side * near, y, side * (near + 13f), y + (one - 1f) * 7f, ink.faded(much), 3.5f)
        }
    }
}

/**
 * The first level, in its own colours: its number, its bar, its button. [there] is the crayon that has them, [seen] how wide
 * its door is open, from 0 to 1, and [press] how far its button is down.
 */
internal fun Crayon.levelOne(there: Crayon, floor: Float, seen: Float, press: Float, inside: () -> Unit) {
    val top = ROOM_TOP
    val half = ROOM_HALF
    val middle = (top + floor) / 2f
    val doorMiddle = floor - DOOR_TALL / 2f
    val wide = DOOR_HALF / half
    val high = DOOR_TALL / (floor - top)
    at(0f, doorMiddle + (middle - doorMiddle) * seen, wide = wide + (1f - wide) * seen, high = high + (1f - high) * seen) {
        at(0f, -middle) {
            box(-half - 14f, top - 14f, half + 14f, floor + 2f, 12f, ground)
            box(-half - 10f, top - 10f, half + 10f, floor + 2f, 10f, shade(0.45f))
            box(-half, top, half, floor, 3f, there.ground)
            there.write("1", 0f, -82f, 84f, there.ink)
            there.box(-ROOM_END, ROOM_BAR - 8f, ROOM_END, ROOM_BAR + 8f, 8f, there.track)
            at(0f, ROOM_KEY, wide = 1f - 0.08f * press, high = 1f - 0.08f * press) {
                there.box(-52f, -32f, 52f, 32f, 20f, there.fill)
                there.write("+", 0f, 0f, 22f, there.onFill)
            }
            inside()
        }
    }
}

/** It hums, as nobody is there; or wonders whether somebody is. */
internal fun Crayon.humming(x: Float, y: Float, much: Float, doubt: Float) {
    each(2) { one ->
        val way = mod(time * 0.8f + one * 0.5f, 1f)
        val seen = much * min(1f, 4f * way * (1f - way))
        val left = x + 24f + way * 26f + 5f * sin(way * 9f)
        val up = y - 40f - way * 30f
        oval(left - 6f, up - 4f, left + 3f, up + 3f, ink.faded(seen))
        line(left + 2f, up, left + 2f, up - 17f, ink.faded(seen), 2.4f)
        line(left + 2f, up - 17f, left + 9f, up - 12f, ink.faded(seen), 2.4f)
    }
    if (doubt > 0.05f) write("?", x + 32f, y - 58f, 30f * doubt, ink)
}

/** The lost percent on the bar of the first level, as long as it is lost: touched, it gives up, and [tells] so. */
@SuppressLint("ViewConstructor")
internal class LostGuest(private val level: Level, private val tells: () -> Unit) : View(level) {
    private val bar: View = level.findViewById(R.id.bar)
    private val easel = LooseEasel(level.paint(R.attr.ground), level.paint(R.attr.ink), level.paint(R.attr.fill), level.paint(R.attr.on_fill), level.paint(R.attr.track_color))
    private val crayon = Crayon(easel)
    private val pose = PercentPose()
    private val bornAt = SystemClock.uptimeMillis()
    private var caughtAt = 0L
    val isCaught get() = caughtAt > 0

    /** When the bar last ran into it, and where it stops it, in percent. */
    private var bumpedAt = 0L
    val stop get() = ((1 - 58 * unit / bar.width.coerceAtLeast(1)) * 100).toInt()

    fun bump() {
        bumpedAt = SystemClock.uptimeMillis()
    }

    /** Pixels in a unit, as in a [Scene]. */
    private val unit get() = (parent as? View)?.let { min(it.width / 840f, it.height / 400f) } ?: 1f

    init {
        contentDescription = "1 %"
        isClickable = true
        val screen = level.findViewById<ViewGroup>(R.id.level)
        screen.addView(this, screen.indexOfChild(level.findViewById(R.id.curtain)), ViewGroup.LayoutParams(1, 1))
        // Once the bar is where it will be: nothing can be measured anew in the middle of that
        bar.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> post(::settle) }
    }

    private fun settle() {
        val wide = (WIDE * unit).toInt()
        val high = ((ABOVE + UNDER) * unit).toInt()
        // Only when it changes: it would have all laid out again, for ever
        if (layoutParams.width != wide || layoutParams.height != high) {
            layoutParams = layoutParams.apply {
                width = wide
                height = high
            }
        }
        x = bar.right - (AWAY + WIDE / 2) * unit
        y = bar.top - ABOVE * unit
        // The clues are about it: they stay beside it, or a finger that goes for it would pass over the level
        level.findViewById<View>(R.id.hints).translationX = -(AWAY + BESIDE) * unit
    }

    /** Well around it: it is much smaller than a finger. */
    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked != MotionEvent.ACTION_DOWN) return isCaught
        return event.y > (ABOVE - 84) * unit && performClick()
    }

    override fun performClick(): Boolean {
        super.performClick()
        if (isCaught) return false
        caughtAt = SystemClock.uptimeMillis()
        tells()
        return true
    }

    override fun onDraw(canvas: Canvas) = canvas.withTranslation(width / 2f, ABOVE * unit) {
        scale(unit, unit)
        val now = SystemClock.uptimeMillis()
        easel.time = (now - bornAt) / 1_000f
        val since = if (isCaught) (now - caughtAt) / 1_000f else 0f
        val bumped = ((now - bumpedAt) / 900f).coerceAtMost(1f)
        val laugh = if (isCaught) 0f else 1 - bumped
        crayon.canvas = this
        crayon.percent(pose.apply {
            isSeated = true
            y = -9 * laugh * abs(sin(bumped * 16))
            fright = if (isCaught) fright(since) else 0f
            sad = regret(since)
            gazeX = if (isCaught) 0f else if (laugh > 0) -0.8f else sin(easel.time * 1.1f)
            gazeY = if (isCaught) 0f else 0.3f * sin(easel.time * 0.7f)
        }, crayon.fill, crayon.onFill)
        postInvalidateOnAnimation()
    }

    companion object {
        /** Seconds from the finger to the way back. */
        const val SURPRISE = 1.1f
        private const val WIDE = 100f
        private const val ABOVE = 125f
        private const val UNDER = 46f

        /** From its middle to the end of the bar. */
        private const val AWAY = 36f

        /** From its middle to the clues. */
        private const val BESIDE = 50f

        /** It jumps, then gives up: how much of each, so many seconds after the finger. */
        fun fright(since: Float) = max(0f, min(1f, since * 12) - max(0f, since - 0.35f) * 5)
        fun regret(since: Float) = ((since - 0.45f) * 5).coerceIn(0f, 1f)
    }
}
