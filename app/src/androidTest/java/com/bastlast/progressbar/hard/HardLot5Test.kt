package com.bastlast.progressbar.hard

import android.app.Activity
import android.hardware.Sensor
import android.os.SystemClock
import android.provider.Settings
import android.view.MotionEvent
import android.widget.EditText
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.BehindTheWall
import com.bastlast.progressbar.levels.MouseArrow
import com.bastlast.progressbar.levels.OtherQueue
import com.bastlast.progressbar.levels.SpinPhone
import com.bastlast.progressbar.levels.MissingZero
import com.bastlast.progressbar.levels.VideoBar
import com.bastlast.progressbar.levels.WrongClock
import java.util.Calendar
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** Lot 5 of the great redraw: 58 40 65 85 92 49 64, and 25 30 32 29 31. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot5Test : HardPlayer() {
    /** How far a hand of flesh is from what it means to do, from -1 to 1; 0 for the sure one. */
    private fun trembles() = (near(0f to 0f).first / (6 * context.resources.displayMetrics.density)).coerceIn(-1f, 1f)

    override val ways = mapOf<Int, Activity.() -> Unit>(
        // One turn, then back as soon as the arrow says so; gently, for what a slow emulator sees late not to count
        25 to {
            val table = this as SpinPhone
            pastTheGrace()
            while (!isOver && !onScreen { table.isComingBack }) spin(-1.5f)
            val seen = SystemClock.uptimeMillis() + if (trembles() == 0f) 0 else 250
            while (!isOver && SystemClock.uptimeMillis() < seen) spin(-1.5f)
            while (!isOver) spin(1.5f)
        },
        // Ten seconds, more or less
        29 to {
            sleep(9_200 + (trembles() * 800).toLong())
            rest(1_500)
        },
        // Counted from the last second that was seen
        32 to {
            fun second() = System.currentTimeMillis() % 20_000
            // The next bell is the one to ring, however soon: one that nobody rings is a fall
            waitFor(25) { second() > 1_000 }
            // The finger is on the button before, and leaves it as it strikes: what a slow emulator hears late would be a fall
            val left = 20_000 - second() - 50 + (trembles() * 120).toLong()
            val strikes = SystemClock.uptimeMillis() + left
            val button = near(at(R.id.button))
            rest(strikes - 300 - SystemClock.uptimeMillis())
            val down = SystemClock.uptimeMillis()
            send(MotionEvent.ACTION_DOWN, down, button)
            rest((strikes - SystemClock.uptimeMillis()).coerceAtLeast(0))
            send(MotionEvent.ACTION_UP, down, button)
            rest(1_000)
        },
        // Up, then down again, or the reverse, and the phone is as it was
        30 to {
            turnAirplaneMode(true)
            waitFor(30) { bar.progress() >= 50 }
            rest(800)
            turnAirplaneMode(false)
            waitFor(30) { false }
        },
        31 to { copyThePiece() },
        // Round and round, the wrong way
        58 to {
            val clock = this as WrongClock
            while (!isOver) {
                react()
                val now = Calendar.getInstance().let { it[Calendar.HOUR] * 60 + it[Calendar.MINUTE] + 0.5f }
                val from = onScreen { clock.shown }
                val away = (now - from + 1080) % 720 - 360
                if (abs(away) < 3) rest(1_300) else turnHand(from, away, clock.way)
            }
        },
        // The other till each time, once they have made up their mind
        40 to {
            val shop = this as OtherQueue
            while (!isOver) {
                waitFor { !shop.isChanging }
                tapHard(on(reach - 46, if (onScreen { shop.row } == 0) 156f else 44f))
                if (!isOver) live(350)
            }
        },
        // Each sign once
        49 to {
            for (sign in "maison-1984!b") {
                if (isOver) break
                onScreen { findViewById<EditText>(R.id.secret).append(sign.toString()) }
                rest(150)
            }
            // Won, the next level opens by itself: not over the next try
            waitUntil(6) { falls > 0 || shown().let { it != null && it !== this } }
        },
        // Two touches to skip, then one each time enough has come
        64 to {
            val video = this as VideoBar
            val right = on(250f, 60f)
            fun isReady() = onScreen { video.loaded - bar.progress() >= 11 || video.loaded == 100f }
            while (!isOver) {
                waitFor { video.loaded - bar.progress() >= 11 || video.loaded == 100f }
                tapHard(right)
                rest(60)
                tapHard(right)
                // Until what was skipped is drawn on the bar: it is there that one sees how much is left
                live(110)
                while (!isOver && isReady()) {
                    tapHard(right)
                    live(110)
                }
                live(950)
            }
        },
        // All of it backwards, and no click before the arrow is there
        65 to {
            val mouse = this as MouseArrow
            while (!isOver) {
                react()
                for (attempt in 0 until 6) {
                    val (x, y) = onScreen { (mouse.key.first - mouse.arrow.x) / mouse.faster to (mouse.key.second - mouse.arrow.y) / mouse.faster }
                    if (isOver || hypot(x, y) < 14) break
                    glide(-x / 2 to 70 - y / 2, x / 2 to 70 + y / 2)
                    rest(350)
                }
                tapHard(on(0f, -90f))
                rest(450)
            }
        },
        // The sign goes by: the moon is let go where it turns back
        85 to {
            val sign = this as MissingZero
            waitFor { sign.socketAt.first < -135 }
            val (moon, socket) = onScreen { sign.moonAt to sign.socketAt }
            glide(moon, socket)
            rest(800)
        },
        // At the pace seen before the house, whatever it is, and never quite right
        92 to {
            val street = this as BehindTheWall
            // In seconds, and a quarter of the way goes by in each
            val late = trembles() * 0.2f
            while (!isOver && onScreen { street.way } < 0.985f + late.coerceAtMost(0f) / 4) rest(4)
            if (late > 0) rest((late * 1_000).toLong())
            tapHard(at(R.id.button))
            rest(1_500)
        }
    )

    @Test fun aSignThatComesTwice() {
        openHard(49).run {
            live(1_700)
            onScreen { findViewById<EditText>(R.id.secret).append("abca") }
            assertEquals("shown first", 0, falls)
            rest(1_500)
        }
        assertEquals(1, falls)
    }

    override val oldStillWins = mapOf(31 to "nothing harder there: the menu of the phone cannot be made harder, only longer", 85 to "the same gesture, which only asks to wait for the sign: it may just be going by")

    @After fun land() = turnAirplaneMode(false)

    private fun turnAirplaneMode(on: Boolean) {
        shell("cmd connectivity airplane-mode ${if (on) "enable" else "disable"}")
        waitUntil { Settings.Global.getInt(context.contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) == if (on) 1 else 0 }
    }

    /** What the gyroscope says for an instant, in radians a second, anticlockwise. */
    private fun Activity.spin(pace: Float) {
        feel(0f, 0f, pace, Sensor.TYPE_GYROSCOPE)
        rest(15)
    }

    private fun Activity.copyThePiece() {
        tap(at(R.id.piece), heldFor = 900)
        rest(500)
        onScreen { findViewById<TextView>(R.id.piece).onTextContextMenuItem(android.R.id.copy) }
        tap(at(R.id.frame))
        repeat(20) { if (!isOver) { onScreen { findViewById<TextView>(R.id.frame).onTextContextMenuItem(android.R.id.paste) }; rest(150) } }
    }

    /** Turns the long hand from there, that many minutes further, in the eyes of who holds it. */
    private fun Activity.turnHand(from: Float, away: Float, way: Int) {
        val middle = onScreen { (this as WrongClock).middle }
        fun around(minutes: Float) = (minutes / 60 * 2 * PI).let { near(on(middle.x + 72 * sin(it).toFloat() * way, middle.y - 72 * cos(it).toFloat())) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, around(from))
        val steps = maxOf(2, (abs(away) / 60 * 12).toInt())
        for (step in 1..steps) {
            send(MotionEvent.ACTION_MOVE, down, around(from + away * step / steps))
            rest(12)
        }
        send(MotionEvent.ACTION_UP, down, around(from + away))
    }

    private fun android.view.View.progress() = (this as android.widget.ProgressBar).progress

    override val old = mapOf<Int, Activity.() -> Unit>(
        25 to { val end = SystemClock.uptimeMillis() + 5_000; while (!isOver && SystemClock.uptimeMillis() < end) spin(-3f) },
        29 to { sleep(5_500) },
        30 to { turnAirplaneMode(true); rest(9_000) },
        // When the minute strikes, or when the hand of the clock was last seen
        32 to { rest(1_600); waitFor(25) { System.currentTimeMillis() % 20_000 in 10_000L..11_000L }; press(at(R.id.button)) },
        58 to { onScreen { (this as WrongClock).shown }.let { from -> turnHand(from, (Calendar.getInstance().let { it[Calendar.HOUR] * 60 + it[Calendar.MINUTE] } - from + 1080) % 720 - 360, 1) }; rest(1_300) },
        40 to {
            repeat(3) { if (!isOver) press(on(reach - 46, 156f)) }
            rest(1_200)
            repeat(3) { if (!isOver) press(on(reach - 46, 44f)) }
        },
        49 to { rest(800); onScreen { findViewById<EditText>(R.id.secret).append("tigre-1984-bleu") } },
        64 to { repeat(13) { if (!isOver) press(on(250f, 60f)) } },
        65 to {
            val mouse = this as MouseArrow
            repeat(3) {
                val (x, y) = onScreen { (mouse.key.first - mouse.arrow.x) / 1.25f to (mouse.key.second - mouse.arrow.y) / 1.25f }
                if (!isOver) glide(-x / 2 to 70 - y / 2, x / 2 to 70 + y / 2)
                if (!isOver) press(on(0f, -90f))
                rest(400)
            }
        },
        92 to {
            val street = this as BehindTheWall
            press(at(R.id.button))
            rest(1_500)
            while (!isOver && onScreen { street.way } < 0.96f) rest(8)
            if (!isOver) press(at(R.id.button))
        }
    )
}
