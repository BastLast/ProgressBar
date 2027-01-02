package com.bastlast.progressbar.hard

import android.app.Activity
import android.hardware.Sensor
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.Compass
import com.bastlast.progressbar.levels.Hourglass
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.LyingBar
import com.bastlast.progressbar.levels.MarbleHerding
import com.bastlast.progressbar.levels.PondReflection
import com.bastlast.progressbar.levels.RubberBand
import com.bastlast.progressbar.levels.Seesaw
import com.bastlast.progressbar.levels.Sticker
import com.bastlast.progressbar.levels.SpiritLevel
import com.bastlast.progressbar.levels.Trapezes
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** The third lot of the great redraw: 79 62 63 44 81 50 59, and 23 34 28 22 14. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot3Test : HardPlayer() {
    /** On a busy machine the drawings live several times more slowly than the clock the fuse goes by: it waits for them. */
    override val ways = mapOf<Int, Activity.() -> Unit>(
        79 to {
            live(800)
            while (!isOver) {
                react()
                pull(140f) { abs(it.beside(Trapezes.FLIGHT_S + 0.03f)) < 14 }
                live(1_800)
            }
        },
        62 to {
            live(600)
            while (!isOver) {
                // Where it was when the hand made up its mind
                val (x, y) = onScreen { (this as PondReflection).ghost().let { it.x to it.y } }
                react()
                tapHard(on(x, y))
                live(1_000)
            }
        },
        63 to {
            live(600)
            for (corner in 0..2) {
                react()
                peel { loose[corner] }
                live(900)
            }
        },
        44 to {
            live(600)
            var at = -1f
            while (!isOver) {
                react()
                val even = onScreen { (this as Seesaw).even }
                if (at != even) carry(at * span, even * span)
                at = even
                live(1_600)
            }
        },
        81 to {
            live(600)
            repeat(5) {
                react()
                if (!isOver) plug()
                live(600)
                tapHard(on(-250f, 45f))
                live(400)
            }
        },
        50 to {
            held(400, 0f, 5f, 8.4f)
            while (!isOver) {
                heldWhile(0f, -9f, 3f) { !(this as Hourglass).plug.isStuck }
                react()
                heldWhile(0f, 7f, 7f) { (this as Hourglass).plug.isStuck }
                react()
            }
        },
        59 to {
            live(500)
            herd { room ->
                // The one that is not white is sent away first
                val gate = -reach + MarbleHerding.PEN_WIDTH
                val dyed = room.marbles.first { it.isDyed }
                if (dyed.x < gate + 190 && abs(dyed.y - 23) < 110) Triple(dyed.x, dyed.y, reach) else room.marbles.filter { !it.isHome && !it.isDyed }.minByOrNull { it.x }?.let { Triple(it.x, it.y, null) }
            }
        },
        22 to {
            live(500)
            pinch { move ->
                repeat(5) { times ->
                    react()
                    for (step in 1..20) {
                        if (isOver) return@pinch
                        val share = step / 20f
                        move(if (times % 2 == 0) 150 + 350 * share else 500 - 350 * share)
                        rest(15)
                    }
                    live(200)
                }
            }
        },
        23 to {
            val compass = this as Compass
            var heading = 20f
            val limit = SystemClock.uptimeMillis() + 90_000
            while (!isOver && SystemClock.uptimeMillis() < limit) {
                point(heading)
                val course = onScreen { compass.course }?.toFloat()
                if (course != null) {
                    val away = (course - heading + 540) % 360 - 180
                    heading = (heading + away.coerceIn(-4f, 4f) + 360) % 360
                }
                rest(15)
            }
        },
        28 to {
            val level = this as SpiritLevel
            val limit = SystemClock.uptimeMillis() + 90_000
            while (!isOver && SystemClock.uptimeMillis() < limit) {
                val (x, y) = onScreen { level.aim().let { it.x to it.y } }
                feel(x * 9.81f, y * 9.81f, 9.8f)
                rest(15)
            }
        },
        34 to {
            val level = this as LyingBar
            var x = reach - 4
            rest(500)
            val down = SystemClock.uptimeMillis()
            fun move() {
                send(MotionEvent.ACTION_MOVE, down, near(on(x, 0f)))
                rest(15)
            }
            send(MotionEvent.ACTION_DOWN, down, near(on(x, 0f)))
            while (!isOver && !level.isHonest) {
                while (!isOver && !level.isHonest && !level.isBreathing) {
                    x -= 4
                    move()
                }
                react()
                while (!isOver && (level.isBreathing || level.isSpeaking)) move()
                react()
            }
            rest(900)
        }
    ).mapValues<Int, Activity.() -> Unit, Activity.() -> Unit> { (_, way) ->
        {
            Level.haste = 0.2f
            way()
        }
    }

    override val old = mapOf<Int, Activity.() -> Unit>(
        79 to { drag(40f to 0f, 60f to bottom * 0.75f) },
        62 to { PondReflection.SPOTS.forEach { (x, y) -> if (!isOver) press(on(x, y)); rest(700) } },
        63 to { peel { 1f to 1f } },
        44 to { carry(-span, span); live(3_000) },
        81 to { repeat(3) { plug(); live(600); tapHard(on(-250f, 45f)); live(300) } },
        50 to { held(7_000, 0f, -9f, 3f) },
        // All of them, as in the game, the one that is not white too
        59 to { herd { room -> room.marbles.filter { !it.isHome }.minByOrNull { it.x }?.let { Triple(it.x, it.y, null) } } },
        22 to { pinch { move -> for (step in 1..30) { move(150f + step * 9); rest(15) } } },
        23 to { repeat(60) { point((it * 6f) % 360); rest(20) } },
        28 to { held(4_000, 0f, 0f, 9.8f) },
        34 to { glide(reach to 0f, -reach to 0f, during = 400) }
    )

    /** Draws the band down under the trapeze, and lets go. */
    /** Pulled that far, in dp, and let go as soon as the trapeze is where it should. */
    private fun Activity.pull(depth: Float, isThere: (Trapezes) -> Boolean) {
        val start = near(on(RubberBand.PERCH, 0f))
        val far = depth * resources.displayMetrics.density
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, start)
        for (step in 1..12) {
            send(MotionEvent.ACTION_MOVE, down, start.first to start.second + far * step / 12)
            rest(15)
        }
        val limit = SystemClock.uptimeMillis() + 10_000
        while (!isOver && SystemClock.uptimeMillis() < limit && !onScreen { isThere((this as RubberBand).trapezes) }) rest(5)
        send(MotionEvent.ACTION_UP, down, start.first to start.second + far)
    }

    /** One corner of the poster, as far as the middle. */
    private fun Activity.peel(which: Sticker.() -> Pair<Float, Float>) {
        if (isOver) return
        val (x, y) = onScreen { (this as Sticker).which() }
        val low = (resources.displayMetrics.heightPixels - on(0f, 0f).second) / unit - 62 * dp / unit
        val high = -on(0f, 0f).second / unit + 32
        glide(x * (reach - 20) to if (y > 0) low else high, x * -120 to 20f, x * -260 to (if (y > 0) -60f else 90f), during = 250)
    }

    private val Activity.span get() = reach - 52 - onScreen { findViewById<View>(R.id.number).width } / 2f / unit

    /** The number of the seesaw, from one place of the bar to another. */
    private fun Activity.carry(from: Float, to: Float) {
        if (isOver) return
        val (_, y) = at(R.id.number)
        val high = (y - on(0f, 0f).second) / unit
        val (x, _) = near(on(to, 0f))
        glide(from to high, (x - on(0f, 0f).first) / unit to high, during = 400)
    }

    /** A finger always behind the one that is told, on its way to the machine, or to the place along the floor it is sent to. */
    private fun Activity.herd(which: (MarbleHerding) -> Triple<Float, Float, Float?>?) {
        val gate = -reach + MarbleHerding.PEN_WIDTH
        val down = SystemClock.uptimeMillis()
        var place = on(reach, 130f)
        send(MotionEvent.ACTION_DOWN, down, place)
        while (!isOver) {
            val (x, y, sentTo) = onScreen { which(this as MarbleHerding) } ?: break
            val isBeside = sentTo == null && x < gate + 110 && abs(y - 23) > 40
            val goalX = sentTo ?: if (isBeside) gate + 160 else gate - 40
            val far = hypot(goalX - x, 23 - y).coerceAtLeast(1f)
            place = near(on(x - (goalX - x) / far * 85, y - (23 - y) / far * 85))
            send(MotionEvent.ACTION_MOVE, down, place)
            rest(20)
        }
        send(MotionEvent.ACTION_UP, down, place)
    }

    /** Two fingers that do not leave the screen: [moves] tells how far each is from the middle of it. */
    private fun Activity.pinch(moves: Activity.(move: (Float) -> Unit) -> Unit) {
        val y = resources.displayMetrics.heightPixels * 0.75f
        val middle = resources.displayMetrics.widthPixels / 2f
        val scale = resources.displayMetrics.widthPixels / 1_205f
        var gap = 150f
        fun fingers() = arrayOf(middle - gap * scale to y, middle + gap * scale to y)
        val down = SystemClock.uptimeMillis()
        val second = 1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT
        send(MotionEvent.ACTION_DOWN, down, fingers()[0])
        send(MotionEvent.ACTION_POINTER_DOWN or second, down, *fingers())
        moves { far ->
            gap = far
            send(MotionEvent.ACTION_MOVE, down, *fingers())
        }
        send(MotionEvent.ACTION_POINTER_UP or second, down, *fingers())
        send(MotionEvent.ACTION_UP, down, fingers()[0])
    }

    /** The top of the screen towards there, in degrees from the north. */
    private fun Activity.point(heading: Float) {
        val turn = heading * PI.toFloat() / 180
        feel(0f, 0f, 9.8f)
        feel(-30 * sin(turn), 30 * cos(turn), -40f, Sensor.TYPE_MAGNETIC_FIELD)
    }

    /** Held so as long as that lasts. */
    private fun Activity.heldWhile(x: Float, y: Float, z: Float, isSo: () -> Boolean) {
        val limit = SystemClock.uptimeMillis() + 15_000
        while (!isOver && onScreen(isSo) && SystemClock.uptimeMillis() < limit) {
            feel(x, y, z)
            rest(15)
        }
    }

    private fun Activity.plug() = drag(-250f to 45f, 0f to 45f, 140f to 45f)

    @Test fun theRobotIsNotPushedTwice() {
        openHard(81).run {
            pastTheGrace()
            plug()
            live(700)
            assertEquals(0, falls)
            plug()
        }
        assertEquals(1, falls)
    }

    @Test fun aPinnedCornerIsTorn() {
        openHard(63).run {
            pastTheGrace()
            peel { -loose[0].first to -loose[0].second }
            rest(200)
        }
        assertEquals(1, falls)
    }

    @Test fun theTrapezeIsMissed() {
        for ((depth, falling) in listOf(60f to 0, 140f to 1)) {
            openHard(79).run {
                pastTheGrace()
                pull(depth) { abs(it.beside(Trapezes.FLIGHT_S)) > 90 }
                live(800)
            }
            assertEquals(if (falling == 0) "a hop is nothing" else "nothing to catch", falling, falls)
        }
    }

    /** Levels of the game itself that only a phone can win, told by the sensors rather than held. */
    @Test fun faceDownThenUpsideDown() {
        for ((id, x, y, z) in listOf(listOf(27f, 0f, 0f, -9.8f), listOf(50f, 0f, -9f, 3f))) {
            open(id.toInt()).run {
                val limit = SystemClock.uptimeMillis() + 30_000
                while (!hasWon(id.toInt()) && SystemClock.uptimeMillis() < limit) {
                    feel(x, y, z)
                    rest(15)
                }
            }
            assertWon(id.toInt())
        }
    }
}
