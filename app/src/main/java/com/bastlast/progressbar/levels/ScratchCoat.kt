package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withClip
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.ViewCompat
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.random.Random

/**
 * All is under a coat to scratch, and the bar there is an empty trough. What fills it is the coat itself: its crumbs
 * fall for real, so it must be scratched above the bar. What is scratched in front of the bar or under it is lost.
 *
 * Above the bar, there is [PLENTY] times what it takes and none of it can miss: however it is scratched, the level can
 * be won.
 *
 * HARDCORE: there are stones in the coat, which would break the bar: the finger on one is a fall. And hardly more is
 * left around them than it takes.
 */
class ScratchCoat : Level() {
    /** What fell from [worth] cells of the coat: into the bar, or in front of it. */
    private class Crumb(var x: Float, var y: Float, val speedX: Float, var speedY: Float, val size: Int, val isAbove: Boolean, var worth: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene48, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The coat is a picture for the eye, and cells that hold one share of matter each until they are scratched. */
    private var coat: Bitmap? = null
    private var sharpness = 1f
    private var area = RectF()
    private var across = 0
    private var cells = BooleanArray(0)

    private val plenty get() = hard(PLENTY, 1.3f)
    private val brush get() = hard(BRUSH, 26f)
    override val fuse = 45

    /** In the HARDCORE mode, from the middle of the bar. */
    @VisibleForTesting
    internal var stones = emptyList<PointF>()
        private set

    /** How many cells fill the bar. */
    private var needed = 1f

    /** How high the crumbs lie along the bar, from 0 to 1. */
    private val heap = FloatArray(COLUMNS)
    private val crumbs = mutableListOf<Crumb>()
    private var finger: PointF? = null

    /** What remains of the coat goes by itself once the bar is full. */
    private var left = 1f

    /** From the middle of the bar to an end of its inside. */
    private val half get() = scene.reach - EDGE - 2.5f

    private val coatColour by lazy { ColorUtils.blendARGB(scene.ground, scene.fill, 0.7f) }
    private val grainColour by lazy { ColorUtils.blendARGB(scene.ground, scene.fill, 0.62f) }
    private val sandColour by lazy { ColorUtils.blendARGB(scene.ground, scene.fill, 0.86f) }
    private val image = Paint(Paint.FILTER_BITMAP_FLAG)
    private val eraser = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR)
    }

    /** Room for the crumbs of one size, all drawn at once; and the grains seen in what fills the bar. */
    private val points = FloatArray(2 * (MOST_ABOVE + MOST_LOST))
    private val grains by lazy {
        val chance = Random(48)
        FloatArray(320) { (chance.nextFloat() * 2 - 1) * if (it % 2 == 0) half else HIGH / 2 }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
        bar.isInvisible = true
        // What helps is written over the coat
        listOf(R.id.help, R.id.hints).map { findViewById<View>(it) }.forEach {
            it.background = GradientDrawable().apply {
                setColor(scene.ground)
                cornerRadius = 20 * resources.displayMetrics.density
            }
        }
        val room = (12 * resources.displayMetrics.density).toInt()
        findViewById<View>(R.id.hints).setPadding(room, room, room, 0)
        // A finger that scratches from a side does not go back
        scene.doOnLayout { ViewCompat.setSystemGestureExclusionRects(it, listOf(Rect(0, 0, it.width, it.height))) }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                if (hits(finger, finger)) return crash()
                scratch(finger, finger, brush)
                this.finger = PointF(finger.x, finger.y)
            }
            MotionEvent.ACTION_MOVE -> this.finger?.let {
                if (hits(it, finger)) return crash()
                scratch(it, finger, brush)
                it.set(finger)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> this.finger = null
        }
    }

    /** The bar would not survive it. By the middle of the finger alone, which hides what is around it. */
    private fun hits(from: PointF, to: PointF): Boolean = stones.any {
        val wayX = to.x - from.x
        val wayY = to.y - from.y
        val along = (((it.x - from.x) * wayX + (it.y - from.y) * wayY) / max(0.01f, wayX * wayX + wayY * wayY)).coerceIn(0f, 1f)
        hypot(it.x - from.x - wayX * along, it.y - from.y - wayY * along) < STONE
    }

    private fun crash() {
        finger = null
        play(Sound.KNOCK)
        fall()
    }

    /** Whether no stone lies there. */
    private fun isFree(x: Float, y: Float) = stones.all { hypot(it.x - x, it.y - y) > STONE }

    private fun middleX(column: Int) = area.left + (column + 0.5f) * CELL
    private fun middleY(row: Int) = area.top + (row + 0.5f) * CELL

    private fun rows(from: Float, to: Float) = max(0, ((from - area.top) / CELL).toInt())..min(cells.size / across - 1, ((to - area.top) / CELL).toInt())
    private fun columns(from: Float, to: Float) = max(0, ((from - area.left) / CELL).toInt())..min(across - 1, ((to - area.left) / CELL).toInt())

    /** Whether what is there falls into the bar. */
    private fun isAbove(x: Float, y: Float) = y < -HIGH / 2 && abs(x) < half

    /** Takes the coat off along a line: only what was still there falls, or vanishes. */
    private fun scratch(from: PointF, to: PointF, width: Float, falls: Boolean = true) {
        val coat = coat ?: return
        eraser.strokeWidth = width
        Canvas(coat).apply {
            scale(sharpness, sharpness)
            translate(-area.left, -area.top)
            drawLine(from.x, from.y, to.x + 0.1f, to.y, eraser)
        }
        val above = mutableListOf<Int>()
        val lost = mutableListOf<Int>()
        val wayX = to.x - from.x
        val wayY = to.y - from.y
        val square = max(0.01f, wayX * wayX + wayY * wayY)
        for (row in rows(min(from.y, to.y) - width / 2, max(from.y, to.y) + width / 2)) {
            for (column in columns(min(from.x, to.x) - width / 2, max(from.x, to.x) + width / 2)) {
                val cell = row * across + column
                val x = middleX(column)
                val y = middleY(row)
                val along = (((x - from.x) * wayX + (y - from.y) * wayY) / square).coerceIn(0f, 1f)
                if (cells[cell] && hypot(x - from.x - wayX * along, y - from.y - wayY * along) < width / 2) {
                    cells[cell] = false
                    (if (isAbove(x, y)) above else lost) += cell
                }
            }
        }
        if (falls) {
            crumble(above, true)
            crumble(lost, false)
        }
    }

    /** Each cell is a crumb; when too many are falling already, fewer are seen, and each is worth more. */
    private fun crumble(fallen: List<Int>, isAbove: Boolean) {
        if (fallen.isEmpty()) return
        val falling = crumbs.count { it.isAbove == isAbove }
        val seen = min(fallen.size, (if (isAbove) MOST_ABOVE else MOST_LOST) - falling)
        if (seen <= 0) {
            crumbs.last { it.isAbove == isAbove }.worth += fallen.size
        }
        for (index in 0 until seen) {
            val cell = fallen[index * fallen.size / seen]
            crumbs += Crumb(
                middleX(cell % across) + Random.nextFloat() * 6 - 3, middleY(cell / across) + Random.nextFloat() * 6 - 3,
                Random.nextFloat() * 60 - 30, Random.nextFloat() * 70 - 50, Random.nextInt(SIZES.size), isAbove, fallen.size.toFloat() / seen
            )
        }
    }

    private fun step(seconds: Float) {
        if (coat == null) prepare()
        // Too soon: the next time
        if (coat == null) return
        crumbs.forEach {
            it.speedY += GRAVITY * seconds
            it.x += it.speedX * seconds
            it.y += it.speedY * seconds
            if (it.isAbove) it.x = it.x.coerceIn(3 - half, half - 3)
        }
        crumbs.removeAll {
            val isDown = if (it.isAbove) hasLanded(it) else it.y > scene.edges.bottom + 10
            if (isDown && it.isAbove) land(it)
            isDown
        }
        spread(seconds)

        val total = heap.sum() / COLUMNS
        if (total > 0.999f && heap.min() > 0.93f) {
            left = (left - seconds * 3.5f).coerceAtLeast(0f)
        }
        if (left == 0f && filled < FULL) {
            // What overflows is the bar as it is drawn
            val (x, y) = (bar.left + bar.right) / 2 to (bar.top + bar.bottom) / 2
            val (wide, high) = ((half + EDGE) * scene.unit).toInt() to ((HIGH / 2 + EDGE) * scene.unit).toInt()
            bar.left = x - wide
            bar.right = x + wide
            bar.top = y - high
            bar.bottom = y + high
        }
        filled = if (left == 0f) FULL else (total * FULL).toInt().coerceAtMost(FULL - 1)
    }

    private fun column(x: Float) = ((x + half) / (2 * half) * COLUMNS).toInt().coerceIn(0, COLUMNS - 1)

    private fun hasLanded(crumb: Crumb) = crumb.y >= HIGH / 2 - min(heap[column(crumb.x)], 1f) * HIGH

    /** A crumb that reaches the bar takes the coat off in front of it, and lies there, or beside where it is full already. */
    private fun land(crumb: Crumb) {
        val under = column(crumb.x)
        uncover(crumb.x)
        val room = COLUMNS - heap.sum()
        if (room > 0) {
            val column = heap.indices.filter { heap[it] < 1 }.minByOrNull { abs(it - under) } ?: under
            heap[column] += min(room, crumb.worth / needed * COLUMNS)
        }
    }

    /** Without any crumb, which would seem to leak from the bar. */
    private fun uncover(x: Float) {
        val isCovered = rows(-HIGH / 2, HIGH / 2 + 8).any { row -> columns(x - 12, x + 12).any { cells[row * across + it] } }
        // As high as the bar, so that it comes out with straight edges
        if (isCovered) scratch(PointF(x - 20, 7.5f), PointF(x + 20, 7.5f), HIGH + 15, falls = false)
    }

    /** The heaps spread until they are level. */
    private fun spread(seconds: Float) = repeat((seconds * 240).roundToInt()) {
        for (column in 0 until COLUMNS - 1) {
            val moved = (heap[column] - heap[column + 1]) * 0.35f
            heap[column] -= moved
            heap[column + 1] += moved
        }
    }

    private fun prepare() {
        val edges = scene.edges
        area = RectF(edges.left + MARGIN, edges.top + MARGIN, edges.right - MARGIN, edges.bottom - UNDER)
        if (area.width() < CELL || area.height() < CELL) return
        across = (area.width() / CELL).toInt()
        cells = BooleanArray(across * (area.height() / CELL).toInt()) { true }
        if (isHard) stones = STONES.map { (x, y) -> PointF(x * half + Random.nextInt(-20, 21), area.top + (-HIGH / 2 - area.top) * y) }
        needed = cells.indices.count { isAbove(middleX(it % across), middleY(it / across)) && isFree(middleX(it % across), middleY(it / across)) } / plenty
        // Sharp enough, and light to scratch on the largest screens
        sharpness = min(scene.unit, 2f)
        val chance = Random(48)
        coat = createBitmap((area.width() * sharpness).toInt(), (area.height() * sharpness).toInt()).also { coat ->
            Canvas(coat).withScale(sharpness, sharpness) {
                drawRoundRect(0f, 0f, area.width(), area.height(), 18f, 18f, scene.solid(coatColour))
                repeat(420) {
                    val size = 1.5f + chance.nextFloat() * 3
                    val x = size + 4 + chance.nextFloat() * (area.width() - 2 * size - 8)
                    val y = size + 4 + chance.nextFloat() * (area.height() - 2 * size - 8)
                    drawCircle(x, y, size, scene.solid(grainColour))
                }
            }
        }
        // The way back to the menu keeps its corner: in one colour, it would not be seen over the coat
        PointF(edges.left + scene.dp(28), edges.top + scene.dp(28)).let { scratch(it, it, 2 * scene.dp(25), falls = false) }
        // A corner is already scratched, where the bar ends
        scratch(PointF(half - 40, 3f), PointF(half + 2, 3f), HIGH + 24, falls = false)
    }

    private fun Canvas.paint() {
        drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(scene.ink))
        trough()
        coat?.let {
            image.alpha = (left * 255).toInt()
            drawBitmap(it, null, area, image)
        }
        // Darker than the coat, and in relief: they are seen from the start
        for (stone in stones) withTranslation(stone.x, stone.y) {
            drawCircle(0f, 0f, STONE + 3, scene.solid(scene.ground))
            drawPath(through(-STONE, 2f, -STONE * 0.6f, -STONE * 0.8f, STONE * 0.3f, -STONE, STONE, -STONE * 0.2f, STONE * 0.7f, STONE * 0.8f, -STONE * 0.5f, STONE * 0.9f), scene.solid(scene.shade(0.45f)))
            drawLine(-STONE * 0.5f, -STONE * 0.45f, STONE * 0.15f, -STONE * 0.6f, scene.line(scene.shade(0.75f), 3f))
        }
        SIZES.forEachIndexed { size, wide ->
            var count = 0
            for (crumb in crumbs) if (crumb.size == size) {
                points[count++] = crumb.x
                points[count++] = crumb.y
            }
            drawPoints(points, 0, count, scene.line(scene.fill, wide))
        }
    }

    /** The bar, open at the top, and what lies in it. */
    private fun Canvas.trough() {
        val high = HIGH / 2
        val outline = cup(half + EDGE, high + EDGE, 16f)
        drawPath(outline, scene.solid(scene.ground))
        val inside = cup(half, high, 10f)
        drawPath(inside, scene.solid(scene.track))
        withClip(inside) {
            val wide = 2 * half / COLUMNS
            val sand = Path().apply {
                moveTo(-half, high)
                lineTo(-half, high - heap.first() * HIGH)
                heap.forEachIndexed { column, height -> lineTo(-half + (column + 0.5f) * wide, high - height * HIGH) }
                lineTo(half, high - heap.last() * HIGH)
                lineTo(half, high)
                close()
            }
            withClip(sand) {
                drawColor(scene.fill)
                drawPoints(grains, scene.line(sandColour, 4f))
            }
        }
        drawPath(outline, scene.line(scene.ink, 5f))
    }

    private fun cup(half: Float, bottom: Float, round: Float) = Path().apply {
        moveTo(-half, -HIGH / 2)
        lineTo(-half, bottom - round)
        quadTo(-half, bottom, -half + round, bottom)
        lineTo(half - round, bottom)
        quadTo(half, bottom, half, bottom - round)
        lineTo(half, -HIGH / 2)
    }

    private companion object {
        /** In the HARDCORE mode: where the stones are, across then down, and how large. */
        val STONES = listOf(-0.78f to 0.42f, -0.4f to 0.68f, 0.36f to 0.34f, 0.74f to 0.62f)
        const val STONE = 15f

        /** How wide the finger scratches. */
        const val BRUSH = 32f
        const val CELL = 7f
        const val MARGIN = 14f

        /** Lower, a finger that goes sideways leaves the game for another one. */
        const val UNDER = 38f

        /** How much more there is above the bar than it takes to fill it. */
        const val PLENTY = 1.5f

        /** How high the inside of the bar is, and from there to the middle of its outline. */
        const val HIGH = 32f
        const val EDGE = 6.5f
        const val COLUMNS = 48
        const val GRAVITY = 1100f

        /** How many crumbs fall at once, into the bar and beside it, and how wide they are. */
        const val MOST_ABOVE = 260
        const val MOST_LOST = 90
        val SIZES = floatArrayOf(4.5f, 6.5f, 9f)
    }
}
