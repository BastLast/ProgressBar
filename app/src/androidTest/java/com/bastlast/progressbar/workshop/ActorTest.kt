package com.bastlast.progressbar.workshop

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.levels.Crayon
import com.bastlast.progressbar.levels.LooseEasel
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The characters and the places that players put in their levels. */
class ActorTest {
    private val names = listOf("cat", "mouse", "snail", "penguin", "crab", "mole", "fox", "mule", "bear", "puppet")
    private val moods = listOf("calm", "happy", "surprised", "asleep")
    private val decors = listOf("meadow", "sea", "street", "circus", "ice", "bedroom")
    private val coral = Color.rgb(255, 107, 94)
    private val night = Color.rgb(11, 11, 12)

    /** In the colour of a level, then in plain white, then all in colour. */
    private val looks = listOf(
        LooseEasel(Color.BLACK, Color.WHITE, coral, Color.BLACK, Color.DKGRAY),
        LooseEasel(Color.BLACK, Color.WHITE, Color.WHITE, Color.BLACK, Color.DKGRAY),
        LooseEasel(coral, night, night, Color.WHITE, Color.GRAY)
    )

    /** What is drawn around the middle, over the ground of the look. */
    private fun points(easel: LooseEasel, wide: Int, high: Int, time: Float = 1.3f, draw: Crayon.() -> Unit): IntArray {
        val bitmap: Bitmap = createBitmap(wide, high)
        easel.time = time
        val canvas = Canvas(bitmap).apply { drawColor(easel.ground) }
        canvas.withTranslation(wide / 2f, high / 2f) { Crayon(easel).also { it.canvas = this }.draw() }
        return IntArray(wide * high).also { bitmap.getPixels(it, 0, wide, 0, 0, wide, high) }
    }

    private fun apart(one: Int, other: Int) = maxOf(abs(Color.red(one) - Color.red(other)), abs(Color.green(one) - Color.green(other)), abs(Color.blue(one) - Color.blue(other)))

    /** Each of them is itself in each mood. */
    @Test fun eachActorIsDrawnInEachMood() {
        for (look in looks) {
            val seen = mutableSetOf<List<Int>>()
            for (name in names) for (mood in moods) {
                val drawn = points(look, 100, 100) { actor(name, mood, 2f, 0f, 0f, 0f) }
                assertTrue("$name $mood", drawn.count { apart(it, look.ground) > 40 } > 900)
                seen += drawn.toList()
            }
            assertEquals(names.size * moods.size, seen.size)
        }
    }

    @Test fun noneLeavesItsSquare() {
        val look = looks.first()
        for (name in names) for (mood in moods) for (instant in 0 until 24) {
            val drawn = points(look, 104, 104, instant * 0.37f) { actor(name, mood, instant * 0.06f, instant * 5f, 1f, -1f) }
            assertTrue("$name $mood at $instant", (0 until 104).all { place ->
                listOf(place, 103 * 104 + place, place * 104, place * 104 + 103).all { apart(drawn[it], look.ground) < 24 }
            })
        }
    }

    @Test fun whoIsUnknownIsTheCalmCat() {
        fun drawn(name: String, mood: String) = points(looks.first(), 100, 100) { actor(name, mood, 2f, 0f, 0f, 0f) }.toList()
        assertEquals(drawn("cat", "calm"), drawn("dragon", "calm"))
        assertEquals(drawn("cat", "calm"), drawn("cat", "angry"))
    }

    /** There, and never as light as what is laid on it. */
    @Test fun eachDecorIsDrawnAndQuiet() {
        for (look in looks) for (name in decors) {
            val far = points(look, 760, 400) { decor(name, 760f, 400f) }.map { apart(it, look.ground) }
            assertTrue(name, far.count { it > 3 } > far.size / 10)
            assertTrue(name, far.count { it > 64 } < far.size / 20)
        }
        assertTrue(points(looks.first(), 760, 400) { decor("nowhere", 760f, 400f) }.all { it == Color.BLACK })
    }
}
