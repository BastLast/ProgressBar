package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.BehindTheWall
import com.bastlast.progressbar.levels.MouseArrow
import com.bastlast.progressbar.levels.TwoZeros
import com.bastlast.progressbar.levels.VideoBar
import kotlin.math.hypot
import org.junit.runner.RunWith

/** Lot 5 of the great redraw: 58 40 65 85 92 49 64, and 25 30 32 29 31. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot5Test : HardPlayer() {
    /** How far a hand of flesh is from what it means to do, from -1 to 1; 0 for the sure one. */
    private fun trembles() = (near(0f to 0f).first / (6 * context.resources.displayMetrics.density)).coerceIn(-1f, 1f)

    override val ways = mapOf<Int, Activity.() -> Unit>(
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
                rest(150)
                while (!isOver && isReady()) {
                    tapHard(right)
                    rest(150)
                }
                rest(950)
            }
        },
        // All of it backwards, and no click before the arrow is there
        65 to {
            val mouse = this as MouseArrow
            rest(1_500)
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
        // The sign goes by, on its way
        85 to {
            val sign = this as TwoZeros
            for (index in 0..1) {
                waitFor { sign.oneAt.first in -140f..60f }
                if (isOver) break
                val (from, one) = onScreen { sign.zerosAt[index] to sign.oneAt }
                glide(from, one.first + 90 to one.second)
                rest(400)
            }
        },
        // At the pace seen before the house, whatever it is, and never quite right
        92 to {
            val street = this as BehindTheWall
            val late = trembles() * 0.05f
            while (!isOver && onScreen { street.way } < 0.985f + late) rest(4)
            tapHard(at(R.id.button))
            rest(1_500)
        }
    )

    private fun android.view.View.progress() = (this as android.widget.ProgressBar).progress

    override val old = mapOf<Int, Activity.() -> Unit>(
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
        85 to { for (index in 0..1) { if (!isOver) glide(onScreen { (this as TwoZeros).zerosAt[index] }, 120f to 88f); rest(300) } },
        92 to {
            val street = this as BehindTheWall
            press(at(R.id.button))
            rest(1_500)
            while (!isOver && onScreen { street.way } < 0.96f) rest(8)
            if (!isOver) press(at(R.id.button))
        }
    )
}
