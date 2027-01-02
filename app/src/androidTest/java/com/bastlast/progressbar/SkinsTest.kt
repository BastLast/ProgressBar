package com.bastlast.progressbar

import android.app.Activity
import android.view.View
import com.bastlast.progressbar.levels.Melody
import com.bastlast.progressbar.levels.NumberPadlock
import com.bastlast.progressbar.levels.Rhythm
import com.bastlast.progressbar.levels.Scene
import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.abs

/** Where the finger must go is where the drawing is, and not beside it. */
class SkinsTest : LevelPlayer() {
    @Test fun theSingers() = compare(26) { (this as Melody).scene to places }
    @Test fun theDrums() = compare(15) { (this as Rhythm).scene to places }
    @Test fun theWheels() = compare(52) { (this as NumberPadlock).scene to places }

    private fun compare(id: Int, read: Activity.() -> Pair<Scene, List<Triple<View, Float, Float>>>) = open(id).run {
        live(1_500)
        val off = onScreen {
            val (scene, places) = read()
            fun View.corner() = IntArray(2).also { getLocationOnScreen(it) }
            val (left, _) = scene.corner()
            val bar = findViewById<View>(R.id.bar)
            val line = bar.corner()[1] - bar.translationY + bar.height / 2f
            places.map { (view, x, y) ->
                val (atX, atY) = view.corner()
                val aside = atX + view.width / 2f - left - scene.width / 2f - x * scene.unit
                val above = atY + view.height / 2f - line - y * scene.unit
                (aside / scene.unit).toInt() to (above / scene.unit).toInt()
            }
        }
        assertEquals("off by $off", 0, off.count { (x, y) -> abs(x) > 4 || abs(y) > 4 })
    }
}
