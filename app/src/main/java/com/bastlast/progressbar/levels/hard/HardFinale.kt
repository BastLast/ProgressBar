package com.bastlast.progressbar.levels

import android.graphics.PointF
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * The HARDCORE version of GrandFinale: ten memories of this mode, each by the rules of its level, one after the other. Its
 * twin on iPhone is Levels/Hard/HardFinale.swift.
 *
 * It knows nothing of the phone: it is told what the finger does, and tells when it is a fall. The last one, which is to
 * pull the bar over the screen, is for the level itself, by [pull].
 */
internal class HardFinale(private val fall: () -> Unit, private val tap: () -> Unit) {
    enum class Memory { SIGNS, NUMBERS, LANE, SNOW, TENNIS, LEDGES, BELL, HANDS, LACE, PULL }

    var index = 0
        private set
    val memory get() = Memory.entries[index]

    /** How much of it is done, and how long it has been there. */
    var done = 0f
        private set
    var waited = 0f
        private set
    private var finger: PointF? = null
    private val from = PointF()
    private var beat = 0f

    // 1: the sign, and how long it lasts
    var isPlus = true
        private set
    private var turns = 1.2f

    // 5: where the real one is
    var place = 1
        private set
    private var others = listOf("99", "101")

    // 4 and 11: the side the ball is on, and its way from there
    var side = -1f
        private set
    var way = 0f
        private set
    private var isRolling = false
    private var hit = 0f
    private var returns = 0
    private var tired = 0f
    private val swing = floatArrayOf(0f, 0f)

    // 17: where the button has slid to
    var x = 0f
        private set
    private var held = 0f

    // 10: the ledge it is on, the one before and the one after
    private var ledge = 1
    private var before = 1
    private var after = 2
    private var stayed = 0f
    private var jump = 1f
    val button: PointF
        get() {
            val eased = jump * jump * (3 - 2 * jump)
            return PointF(LEDGES[before].first + (LEDGES[ledge].first - LEDGES[before].first) * eased, LEDGES[before].second + (LEDGES[ledge].second - LEDGES[before].second) * eased - 39 - 22 * sin(jump * PI.toFloat()))
        }

    // 48: the seconds of the clock
    var second = 0f
        private set

    // 7: the end already used, and how far the other one is pulled
    private var used = 0f
    private var pulled = 0f

    // 98: how far each side of the bar is, above then below
    val sides = floatArrayOf(0f, 0f)

    fun down(at: PointF) {
        finger = PointF(at.x, at.y)
        from.set(at)
        when (memory) {
            Memory.SIGNS -> if (isOn(at, 0f)) press(isPlus, 0.34f) {
                isPlus = false
                turns = 0.6f + Random.nextFloat() * 0.7f
            }
            Memory.NUMBERS -> for (one in 0..2) if (abs(at.x - (one - 1) * 190) < 90 && abs(at.y - Y) < 56) press(one == place, 0.34f, ::deal)
            Memory.LEDGES -> if (hypot(at.x - button.x, at.y - button.y) < 52) press(true, 0.26f, ::leave)
            Memory.BELL -> if (isOn(at, KEY)) press(second in STRIKES - 1..STRIKES + 1, 1f) {}
            // A moment of grace: the finger may still be on its way from the one before
            Memory.HANDS -> if (waited > 0.7f) fall()
            else -> Unit
        }
    }

    fun move(at: PointF) {
        finger?.set(at)
        if (memory == Memory.LACE) pullLace(at)
        if (memory == Memory.PULL) pull(at)
    }

    fun up(at: PointF) {
        val across = at.x - from.x
        val isSwipe = finger != null && abs(across) > 40 && abs(across) > abs(at.y - from.y)
        if (isSwipe && memory == Memory.LANE && !isRolling) roll(across > 0)
        if (isSwipe && memory == Memory.TENNIS) send(across > 0)
        if (memory == Memory.SNOW && finger != null && held > 0) fall()
        finger = null
        pulled = 0f
    }

    private fun isOn(at: PointF, x: Float) = abs(at.x - x) < 70 && abs(at.y - Y) < 50

    private fun press(isRight: Boolean, share: Float, then: () -> Unit) {
        beat = 1f
        if (!isRight) {
            fall()
            return
        }
        tap()
        done += share
        then()
    }

    private fun deal() {
        place = Random.nextInt(3)
        others = listOf("10", "99", "101", "110", "1000", "108").shuffled().take(2)
    }

    private fun roll(toTheRight: Boolean) {
        if (toTheRight != side < 0) {
            fall()
            return
        }
        isRolling = true
        way = 0f
    }

    private fun send(toTheRight: Boolean) {
        if (tired > 0 || toTheRight != side < 0 || (returns > 0 && way < SOON)) {
            tired = 0.4f
            return
        }
        tap()
        swing[if (side < 0) 0 else 1] = 1f
        side = -side
        way = 0f
        returns++
        done = (returns - 1) / 4f
    }

    private fun leave() {
        before = ledge
        ledge = after
        after = (ledge + 1 + Random.nextInt(LEDGES.size - 1)) % LEDGES.size
        jump = 0f
        stayed = 0f
    }

    private fun pullLace(at: PointF) {
        if (finger == null) return
        val end = if (from.x < 0) -1f else 1f
        val isEnd = hypot(from.x - end * 128, from.y - Y - 44) < 62
        val far = hypot(at.x - from.x, at.y - from.y)
        pulled = if (isEnd) max(0f, (at.x - from.x) * end).coerceAtMost(60f) else 0f
        if (far < 50 || (!isEnd && abs(from.y - Y) > 80)) return
        finger = null
        pulled = 0f
        if (!isEnd || end == used) {
            fall()
            return
        }
        tap()
        used = end
        done += 0.5f
    }

    /** One side reaches its edge and lets go; with the other one still far enough, all is done. */
    private fun pull(at: PointF) {
        if (finger == null || abs(from.y) > 80 && sides.max() < 0.1f) return
        val one = if (at.y > from.y) 1 else 0
        sides[one] = max(sides[one], min(1f, abs(at.y - from.y) / PULLED))
        if (sides[one] < 1) return
        finger = null
        tap()
        if (sides[1 - one] > 0.15f) done = 1f
    }

    /** Tells whether a memory has just been done. */
    fun step(seconds: Float): Boolean {
        waited += seconds
        beat = (beat - seconds * 5).coerceAtLeast(0f)
        when (memory) {
            Memory.SIGNS -> {
                turns -= seconds
                if (turns < 0) {
                    isPlus = !isPlus
                    turns = if (isPlus) 0.9f + Random.nextFloat() * 0.7f else 0.6f + Random.nextFloat() * 0.7f
                }
            }
            Memory.LANE -> stepLane(seconds)
            Memory.SNOW -> stepSnow(seconds)
            Memory.TENNIS -> {
                tired -= seconds
                for (one in 0..1) swing[one] = (swing[one] - seconds * 5).coerceAtLeast(0f)
                if (returns > 0) way += seconds / 1.3f
                if (way > LATE) fall()
            }
            Memory.LEDGES -> {
                stayed += seconds
                jump = min(1f, jump + seconds / 0.18f)
                if (stayed > STAYS) leave()
            }
            // Missed, it goes round again
            Memory.BELL -> second = (second + seconds) % (STRIKES + 2)
            Memory.HANDS -> done += seconds / 5
            Memory.PULL -> for (one in 0..1) if (finger == null || (finger!!.y > from.y) != (one == 1)) sides[one] = (sides[one] - seconds / 2.6f).coerceAtLeast(0f)
            else -> Unit
        }
        if (done < 0.999f) return false
        if (memory != Memory.PULL) next()
        return true
    }

    private fun next() {
        index++
        done = 0f
        waited = 0f
        finger = null
        side = -1f
        way = 0f
        if (memory == Memory.NUMBERS) deal()
        if (memory == Memory.TENNIS) way = 1f
    }

    private fun stepLane(seconds: Float) {
        if (hit > 0) hit += seconds
        if (!isRolling) return
        way += seconds / 0.2f
        if (way < 1 || hit > 0 && hit < 0.35f) {
            way = min(1f, way)
            return
        }
        if (hit == 0f) {
            tap()
            hit = 0.001f
            way = 1f
            return
        }
        // Another one, at either end
        isRolling = false
        hit = 0f
        way = 0f
        side = if (Random.nextBoolean()) 1f else -1f
        done += 0.34f
    }

    private fun stepSnow(seconds: Float) {
        val at = finger
        if (at == null || (held == 0f && !isOn(at, 0f))) return
        held += seconds
        x = 110 * sin(held * 0.4f) * min(1f, held)
        if (abs(at.x - x) > 62 || abs(at.y - Y) > 58) fall() else done += seconds / 3.5f
    }

    fun paint(crayon: Crayon) = with(crayon) {
        when (memory) {
            Memory.SIGNS -> plainKey(0f, Y, pick(isPlus, "+", "−"), pick(isPlus, fill, fill.faded(0.45f)), 1 - 0.08f * beat)
            Memory.NUMBERS -> {
                val all = others.toMutableList().apply { add(place, "100") }
                threeNumbers(Y, all[0], all[1], all[2], beat)
            }
            Memory.LANE -> smallLane(0f, Y, side, min(1f, way), hit)
            Memory.SNOW -> {
                petrolButton(x, Y, done, either(held > 0, 1f, 0f))
                plainKey(x, Y, "+", fill, 1f)
            }
            Memory.TENNIS -> tennis(this)
            Memory.LEDGES -> {
                val isOff = stayed > STAYS - 0.35f
                each(LEDGES.size) { one -> ledge(LEDGES[one.toInt()].first, LEDGES[one.toInt()].second, 58f, 0f, either(isOff && one.toInt() == after, 1f, 0f)) }
                val goal = if (jump < 1) LEDGES[ledge].first - LEDGES[before].first else if (isOff) LEDGES[after].first - LEDGES[ledge].first else 0f
                buddy(button.x, button.y, 0.8f, (goal / 90).coerceIn(-1f, 1f), 0.3f, 0f, stayed * 16, either(jump < 1, 1f, 0f), done)
                plainKey(button.x, button.y, "+", fill, 0.8f)
            }
            Memory.BELL -> {
                val hidden = ((second - 4) * 3).coerceIn(0f, 1f) * (1 - ((second - STRIKES - 1) * 4).coerceIn(0f, 1f))
                smallTower(-90f, Y - 4, second / STRIKES, hidden, 0f)
                plainKey(KEY, Y, "+", fill, 1 - 0.08f * beat)
            }
            Memory.HANDS -> {
                begging(0f, Y, min(1f, waited / 2))
                plainKey(0f, Y - abs(sin(time * 7)) * min(1f, waited / 2) * 14, "+", fill, 1f)
            }
            Memory.LACE -> smallLace(0f, Y - 4, either(used == 0f, 2f, 1f), used, either(from.x < 0, -1f, 1f), pulled)
            Memory.PULL -> Unit
        }
    }

    private fun tennis(crayon: Crayon) = with(crayon) {
        tennisTable(160f, 120f, 186f)
        for (one in floatArrayOf(-1f, 1f)) {
            val has = one == side
            player(one, one * 208, 186f, one * 168, 88f, swing[if (one < 0) 0 else 1], -one, either(returns > 0 && has && way >= SOON, 1f, 0f), 0f)
        }
        if (returns == 0) {
            disc(-168f, 64 - 18 * abs(sin(time * 6)), 7.5f, ink)
        } else if (way < 1) {
            tennisBall(-side * 168, side * 168, 72f, 120f, way)
        } else {
            disc(side * (168 + (way - 1) * 336), 72 + (way - 1) * 120, 7.5f, ink)
        }
    }

    companion object {
        /** The middle of the drawings, and where the key of the bell is. */
        const val Y = 118f
        const val KEY = 110f
        val LEDGES = listOf(-180f to 150f, 0f to 176f, 180f to 150f)
        const val STAYS = 0.95f
        const val STRIKES = 8f
        const val SOON = 0.68f
        const val LATE = 1.14f
        const val PULLED = 110f
    }
}
