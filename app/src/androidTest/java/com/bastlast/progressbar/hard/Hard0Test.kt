package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.View
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.PiggyBank
import com.bastlast.progressbar.levels.UnlockedPadlock
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The first five, one of each kind: a small rule, numbers, a trap for the memory, a long rule with objects, nothing. */
@RunWith(AndroidJUnit4::class)
class Hard0Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        3 to {
            val button = at(R.id.button)
            repeat(5) {
                waitFor { findViewById<View>(R.id.button).alpha == 1f }
                tapHard(button)
                rest(60)
            }
        },
        5 to {
            val button = at(R.id.button)
            while (!isOver) {
                tapHard(button)
                rest(dice.nextLong(60, 100))
            }
        },
        76 to {
            val lock = this as UnlockedPadlock
            waitFor { !lock.isLoose }
            // Which reacts already
            waitFor { lock.isLoose }
            if (!isOver) glide(0f to 60f, 0f to -30f, during = 120)
            rest(1_000)
        },
        86 to {
            breakThePig()
            // The button over the side, then all the rest at once
            react()
            (this as PiggyBank).run {
                val (x, y) = onScreen { buttonOnTheFloor }!!
                val side = if (x < 0) -1 else 1
                glide(x to y, x to y - 30, side * (reach + 30) to y - 30, during = 250)
                waitFor(4) { buttonOnTheFloor == null }
            }
            held(3_000, 0f, -9.5f, 2f)
        },
        36 to { fallFreely() }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        3 to { repeat(7) { if (!isOver) tap(at(R.id.button)); rest(1_100) } },
        // As fast as it takes in the game, and no faster
        // 3.4 times a second by the clock, whatever the phone: the game is won so, and twice the leak is not
        5 to {
            val button = at(R.id.button)
            val start = SystemClock.uptimeMillis()
            // Fast enough there, and far from it here: what leaks does so more slowly on a busy machine
            for (turn in 1..40) {
                if (!isOver) tap(button)
                rest((start + turn * 400 - SystemClock.uptimeMillis()).coerceAtLeast(0))
            }
        },
        76 to { glide(0f to 60f, 0f to -20f) },
        86 to { shakeTheCoinsOut() }
    )

    override val oldStillWins = mapOf(36 to "nothing harder there, on purpose: nobody must be invited to throw a phone")

    private fun Activity.breakThePig() {
        rest(300)
        feel(0f, 5f, 8f)
        // A busy machine loses a blow now and then
        repeat(40) { if (onScreen { (this as PiggyBank).coinsOnTheFloor.isEmpty() }) { tapHard(on(0f, 110f)); rest(110) } }
        rest(2_000)
    }

    private fun Activity.fallFreely() {
        val limit = SystemClock.uptimeMillis() + 6_000
        var time = 0
        while (SystemClock.uptimeMillis() < limit && !isOver) {
            time += 15
            if (time % 600 < 150) feel(0.2f, 0.3f, 0.2f) else feel(0f, 5f, 8.4f)
            rest(15)
        }
    }

    /** Upside down, then tapped on the back. */
    private fun Activity.shakeTheCoinsOut() {
        held(1_200, 0f, -9f, 3f)
        repeat(8) {
            if (!isOver) feel(0f, -9f, 9f)
            held(350, 0f, -9f, 3f)
        }
    }

    @Test fun theButtonMustNotGetIntoTheBar() {
        openHard(86).run {
            breakThePig()
            assertEquals(6, onScreen { (this as PiggyBank).coinsOnTheFloor.size })
            held(3_000, 0f, -9.5f, 2f)
        }
        assertEquals("all at once", 1, falls)
        openHard(86).run {
            breakThePig()
            val (x, y) = onScreen { (this as PiggyBank).buttonOnTheFloor }!!
            glide(x to y, x to 0f)
        }
        assertEquals("carried", 1, falls)
    }

    @Test fun thePadlockIsLocked() {
        openHard(76).run {
            val lock = this as UnlockedPadlock
            waitFor { lock.isLoose }
            waitFor { !lock.isLoose }
            rest(100)
            glide(0f to 60f, 0f to -20f)
        }
        assertEquals("whoever pulls falls", 1, falls)
        openHard(76).run {
            pastTheGrace()
            // No code opens it
            for ((digit, presses) in listOf(2 to 9, 3 to 1)) repeat(presses) { press(on((digit - 1.5f) * 76, 186f)) }
            rest(1_000)
        }
        assertEquals(0, falls)
        assertTrue(!hasWonHard(76))
    }
}
