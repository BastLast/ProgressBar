package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.ViewCompat
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * A bar of 5 that holds 3, an empty glass of 5 and a full glass of 3. The bar is poured as the glasses are: into the
 * big one, topped up with the small one, then back. The small one into the bar is one part too many: it overflows, and
 * all is as it was. Drag what is to be poured, or touch it, then what it goes into. The barman hates to spill.
 *
 * HARDCORE: glasses of 4 and 3, which hold 1 and 3: two more pours. Overflowing is a fall.
 */
class PouringGlasses : Level() {
    /** What holds water: its [place] is its middle, and a part of water has the same size in all of them. */
    private class Vessel(val size: Int, val start: Int, val wide: Float, val high: Float, val home: PointF) {
        val place = PointF(home.x, home.y)
        val before = PointF(home.x, home.y)
        val rim get() = home.y - high / 2
        var tilt = 0f

        /** What it holds, and what is seen of it, a little late. */
        var held = start
        var shown = start.toFloat()

        /** Its water, stirred when it moves: how it leans, how fast that changes, and how much it ripples. */
        var lean = 0f
        var sway = 0f
        var ripple = 0f
        var speed = 0f

        /** From 0 to 1, whether it is taken or aimed at; and the seconds left to nod. */
        var taken = 0f
        var nod = 0f
    }

    private class Pour(val from: Int, val to: Int, val amount: Int, var age: Float = 0f) {
        /** To the right, or to the left. */
        val way = if (from == BIG || to == SMALL) 1 else -1
        val seconds = 0.25f + 0.11f * amount

        /** What has left, and what has fallen where it goes. */
        val gone get() = ((age - LIFT_SECONDS) / seconds).coerceIn(0f, 1f) * amount
        val arrived get() = ((age - LIFT_SECONDS - FALL_SECONDS) / seconds).coerceIn(0f, 1f) * amount
        val isRunning get() = age > LIFT_SECONDS
        val isOver get() = age > LIFT_SECONDS + seconds + FALL_SECONDS
    }

    private class Drop(val place: PointF, val speed: PointF, val size: Float, val floor: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene96, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    override val fuse = 90
    private val vessels by lazy { listOf(Vessel(5, 3, 5 * WIDE, PART, PointF(0f, 0f)), glass(hard(5, 4), hard(0, 1), -APART), glass(3, 3, APART)) }
    private val tube get() = vessels[BAR]

    private fun glass(size: Int, start: Int, x: Float) = (size * PART + BRIM).let { Vessel(size, start, WIDE, it, PointF(x, FLOOR - it / 2)) }

    /** What the barman feels: how worried he is, then how glad. */
    private var worry = 0f
    private var glad = 0f
    private val eyes = PointF()
    private var chosen: Int? = null
    private var dragged: Int? = null
    private var aimed: Int? = null
    private var moved = false
    private val from = PointF()
    private val finger = PointF()
    private var pour: Pour? = null
    private val drops = mutableListOf<Drop>()
    private var nextDrop = 0f

    /** From 0 to 1, how far the water of the bar has run to its right end. */
    private var slide = 0f

    /** Seconds since the bar began to overflow. */
    private var spilling = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        scene.doOnLayout {
            // The number stands between the glasses, and leaves room above the bar to pour into it
            scene.post {
                val base = ((FLOOR + EDGE - scene.toY(0f)) * scene.unit).toInt()
                number.updateLayoutParams<ConstraintLayout.LayoutParams> {
                    topToTop = ConstraintLayout.LayoutParams.UNSET
                    bottomToTop = ConstraintLayout.LayoutParams.UNSET
                    bottomToBottom = ConstraintLayout.LayoutParams.PARENT_ID
                    bottomMargin = scene.height - base - (number.height - number.baseline)
                }
            }
        }
        tell()
    }

    /** Fills the real bar, and says what each holds for who cannot see it. */
    private fun tell() {
        ViewCompat.setStateDescription(scene, vessels.joinToString { "${it.held}/${it.size}" })
        if (tube.held == tube.size) {
            // What overflows is the bar as it is drawn
            val (left, top) = -(tube.wide / 2 + EDGE) * scene.unit to -(PART / 2 + EDGE) * scene.unit
            val (x, y) = (bar.left + bar.right) / 2 to (bar.top + bar.bottom) / 2
            bar.left = x + left.toInt()
            bar.right = x - left.toInt()
            bar.top = y + top.toInt()
            bar.bottom = y - top.toInt()
        }
        filled = tube.held * FULL / tube.size
    }

    private fun touch(action: Int, at: PointF) {
        if (pour != null || spilling > 0) {
            return
        }
        finger.set(at)
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                dragged = under()
                moved = false
                from.set(at)
            }
            MotionEvent.ACTION_MOVE -> dragged?.let {
                if (!moved && hypot(at.x - from.x, at.y - from.y) > 14 && vessels[it].held > 0) {
                    moved = true
                    chosen = null
                }
                aimed = if (moved) aim(it) else null
            }
            MotionEvent.ACTION_UP -> dragged?.let { source ->
                val to = if (moved) aim(source) else null
                letGo()
                if (to != null) pour(source, to) else if (!moved) choose(source)
            }
            MotionEvent.ACTION_CANCEL -> letGo()
        }
    }

    private fun letGo() {
        dragged = null
        aimed = null
    }

    /** What the finger lands on, with room around. */
    private fun under(): Int? = when {
        finger.y > 34 -> GLASSES.firstOrNull { abs(finger.x - vessels[it].home.x) < WIDE / 2 + 50 }
        finger.y > -60 && abs(finger.x) < tube.wide / 2 + 40 -> BAR
        else -> null
    }

    /** What would be filled if the finger let go there. */
    private fun aim(source: Int): Int? {
        val glass = GLASSES.firstOrNull { it != source && abs(finger.x - vessels[it].home.x) < if (finger.y > 34) 120 else 62 }
        return when {
            glass != null && finger.y > (if (source == BAR) 28 else -25) -> glass
            source != BAR && (finger.y < 40 || vessels[source].run { place.y - high / 2 } < -8) -> BAR
            else -> null
        }
    }

    private fun choose(what: Int) {
        val first = chosen
        chosen = null
        when {
            first == null && vessels[what].held > 0 -> chosen = what
            first == null -> vessels[what].nod = NOD_SECONDS
            first != what -> pour(first, what)
        }
    }

    private fun pour(source: Int, to: Int) {
        val amount = if (to == BAR) vessels[source].held else min(vessels[source].held, vessels[to].size - vessels[to].held)
        if (amount > 0) {
            pour = Pour(source, to, amount)
        } else {
            vessels[to].nod = NOD_SECONDS
        }
    }

    private fun step(seconds: Float) {
        pour?.let { flow(it, seconds) }
        feel(seconds)
        vessels.forEachIndexed { index, vessel ->
            if (pour?.from != index) rest(index, vessel, seconds)
            stir(index, vessel, seconds)
        }
        if (pour?.from != BAR) slide = slide.towards(0f, 9f, seconds)
        if (spilling > 0) {
            spilling += seconds
            if (spilling > SPILL_SECONDS && pour == null) {
                spilling = 0f
                vessels.forEach { it.held = it.start }
                tell()
            }
        } else if (pour == null) {
            vessels.forEach { it.shown = it.shown.towards(it.held.toFloat(), 9f, seconds) }
        }
        drops.removeAll {
            it.speed.y += GRAVITY * seconds
            it.place.offset(it.speed.x * seconds, it.speed.y * seconds)
            it.speed.y > 0 && it.place.y > it.floor
        }
    }

    /** His eyes go with what is carried, and he already fears for it. */
    private fun feel(seconds: Float) {
        val eyed = vessels.getOrNull(pour?.from ?: dragged ?: chosen ?: -1)
        eyes.set(eyes.x.towards(((eyed?.place?.x ?: 0f) / 120).coerceIn(-1f, 1f), 9f, seconds), eyes.y.towards(if (eyed == null) 0.2f else ((eyed.place.y - MAN) / 90).coerceIn(-1f, 1f), 9f, seconds))
        worry = worry.towards(if (spilling > 0) 1f else if (pour?.to == BAR && tube.shown > 4.2f && filled < FULL) 0.5f else 0f, 10f, seconds)
        glad = glad.towards(if (tube.held == tube.size) 1f else 0f, 12f, seconds)
    }

    /** Goes back to its place, or follows the finger. */
    private fun rest(index: Int, vessel: Vessel, seconds: Float) {
        val isTaken = chosen == index || dragged == index
        vessel.taken = vessel.taken.towards(if (isTaken || aimed == index) 1f else 0f, 18f, seconds)
        vessel.nod = max(0f, vessel.nod - seconds)
        var x = vessel.home.x
        var y = vessel.home.y - if (isTaken) 11 else 0
        var tilt = 0f
        if (dragged == index && moved) {
            val far = PointF(finger.x - from.x, finger.y - from.y)
            if (index == BAR) {
                // Too long to be carried about: it comes a little, and leans over the glass it is taken to
                x += (far.x * 0.3f).coerceIn(-26f, 26f)
                y += (far.y * 0.3f).coerceIn(-40f, 0f)
                tilt = aimed?.let { if (vessels[it].home.x < 0) -4f else 4f } ?: (far.x / 90).coerceIn(-2f, 2f)
            } else {
                vessel.place.set(vessel.home.x + far.x, vessel.home.y + far.y)
                vessel.tilt = vessel.tilt.towards(0f, 14f, seconds)
                return
            }
        }
        // From one glass to the other, the bar makes room
        pour?.takeIf { index == BAR && it.to != BAR }?.let { y = min(y, vessels[it.to].rim - LIP - WIDE - 44) }
        vessel.place.set(vessel.place.x.towards(x, 13f, seconds), vessel.place.y.towards(y, 13f, seconds))
        vessel.tilt = vessel.tilt.towards(tilt, 13f, seconds)
    }

    /** Water lags behind what carries it, then swings until it is still. */
    private fun stir(index: Int, vessel: Vessel, seconds: Float) {
        if (seconds <= 0) return
        val speed = (vessel.place.x - vessel.before.x) / seconds
        val push = (speed - vessel.speed).coerceIn(-600f, 600f)
        val lift = abs(vessel.place.y - vessel.before.y)
        vessel.speed = speed
        vessel.before.set(vessel.place)
        vessel.sway += push * 0.006f - (vessel.lean * 170 + vessel.sway * 4.5f) * seconds
        vessel.lean = (vessel.lean + vessel.sway * seconds).coerceIn(-0.3f, 0.3f)
        val isFed = pour?.let { it.to == index && it.isRunning } == true
        vessel.ripple = if (isFed) vessel.ripple.towards(3f, 12f, seconds)
        else min(3.2f, vessel.ripple * exp(-2.2f * seconds) + abs(push) * 0.0012f + lift * 0.03f)
    }

    private fun flow(pour: Pour, seconds: Float) {
        val source = vessels[pour.from]
        val target = vessels[pour.to]
        val way = pour.way
        val half = tube.wide / 2
        source.taken = source.taken.towards(1f, 18f, seconds)
        if (pour.from == BAR) {
            // Its low end comes above the glass
            source.tilt = source.tilt.towards(way * TUBE_TILT, 10f, seconds)
            val low = turned(way * half, 0f, way * TUBE_TILT)
            source.place.set(source.place.x.towards(target.home.x - way * 14 - low.x, 12f, seconds), source.place.y.towards(min(target.rim - 34, 40f) - low.y, 12f, seconds))
            slide = slide.towards(if (way > 0) 1f else 0f, 13f, seconds)
        } else {
            // Its lip comes above what it fills, and it leans more and more as it empties
            val angle = max(80f, lipAngle(source) + 6)
            source.tilt = source.tilt.towards(way * angle, 13f, seconds)
            val lip = turned(way * source.wide / 2, -source.high / 2, source.tilt)
            val above = if (pour.to == BAR) -54f else target.rim - LIP
            // Along the bar, it follows the end of the water
            val along = if (pour.to == BAR) (-half + tube.shown * WIDE - 8).coerceIn(-half + 14, half - 14) else target.home.x
            source.place.set(source.place.x.towards(along - way * 12 - lip.x, 18f, seconds), source.place.y.towards(above - lip.y, 15f, seconds))
        }

        val gone = pour.gone
        val arrived = pour.arrived
        if (pour.age == 0f) play(Sound.DROP)
        pour.age += seconds
        source.shown -= pour.gone - gone
        target.shown += pour.arrived - arrived
        if (pour.arrived > 0 && pour.arrived < pour.amount) splash(pour, seconds)
        if (pour.to == BAR && spilling == 0f && target.shown > tube.size + 0.02f) {
            spilling = 0.001f
            if (isHard) fall() else shake()
        }
        if (pour.isOver) {
            source.held -= pour.amount
            target.held += pour.amount
            this.pour = null
            if (spilling == 0f) tell()
        }
    }

    /** Where the water falls: in the middle of a glass, or just beyond the lip that is above the bar. */
    private fun landing(pour: Pour): Float {
        if (pour.to != BAR) return vessels[pour.to].home.x
        val source = vessels[pour.from]
        val lip = source.place.x + turned(pour.way * source.wide / 2, -source.high / 2, source.tilt).x
        return (lip + pour.way * 12).coerceIn(-tube.wide / 2 + 14, tube.wide / 2 - 14)
    }

    private fun splash(pour: Pour, seconds: Float) {
        nextDrop -= seconds
        if (nextDrop > 0) return
        nextDrop = 0.035f
        val y = if (pour.to == BAR) -PART / 2 - 6 else surface(pour.to)
        drops += Drop(PointF(landing(pour), y - 2), PointF(Random.nextFloat() * 150 - 75, -70 - Random.nextFloat() * 90), 1.8f + Random.nextFloat() * 1.8f, y)
    }

    private fun surface(index: Int) = FLOOR - vessels[index].shown * PART

    /** How far a glass leans for its water to reach its lip. */
    private fun lipAngle(glass: Vessel): Float {
        val water = glass.shown.coerceAtLeast(0.01f) * PART * WIDE
        val all = glass.wide * glass.high
        val slope = if (water > all / 2) 2 * (all - water) / (glass.wide * glass.wide) else glass.high * glass.high / (2 * water)
        return Math.toDegrees(atan(slope).toDouble()).toFloat()
    }

    /** From the middle of a leaning glass down to its water, which keeps its volume. */
    private fun level(glass: Vessel): Float {
        val angle = Math.toRadians(glass.tilt.toDouble()).toFloat()
        val across = glass.wide * abs(sin(angle))
        val along = glass.high * abs(cos(angle))
        val water = glass.shown.coerceIn(0f, glass.size.toFloat()) * PART * WIDE
        val all = glass.wide * glass.high
        val corner = min(across, along)
        val width = all / max(across, along)
        val inCorner = corner * width / 2
        val deep = when {
            water < inCorner -> sqrt(2 * water * corner / width)
            water > all - inCorner -> across + along - sqrt(2 * (all - water) * corner / width)
            else -> corner + (water - inCorner) / width
        }
        return (across + along) / 2 - deep
    }

    private fun turned(x: Float, y: Float, degrees: Float): PointF {
        val angle = Math.toRadians(degrees.toDouble())
        return PointF((x * cos(angle) - y * sin(angle)).toFloat(), (x * sin(angle) + y * cos(angle)).toFloat())
    }

    private fun Canvas.paint() {
        crayon.run {
            canvas = this@paint
            bottles(-scene.reach + 6, scene.reach - 6, -64f)
            barman(scene.numberX, MAN, eyes.x, eyes.y, worry * (1 - glad), glad)
        }
        val shelf = FLOOR + EDGE + 4.5f
        drawLine(-APART - 74, shelf, APART + 74, shelf, scene.line(scene.shade(0.6f), 4f))
        val front = pour?.from ?: dragged
        (vessels.indices.filter { it != front } + listOfNotNull(front)).forEach { if (it == BAR) bar() else glass(it) }
        overflow()
        pour?.takeIf { it.isRunning }?.let { stream(it) }
        drops.forEach { drawCircle(it.place.x, it.place.y, it.size, scene.solid(scene.fill)) }
    }

    /** From the lip of the glass, or out of the end of the bar. */
    private fun Canvas.stream(pour: Pour) {
        val source = vessels[pour.from]
        val way = pour.way
        val lip = if (pour.from == BAR) turned(way * (tube.wide / 2 - 12), 3f, source.tilt) else turned(way * (source.wide / 2 - 5), -source.high / 2 + 2, source.tilt)
        lip.offset(source.place.x, source.place.y)
        val x = landing(pour)
        val end = if (pour.to == BAR) 8f else max(surface(pour.to) + 6, lip.y + 20)
        // Its head falls first, and its tail last
        val fallen = ((pour.age - LIFT_SECONDS) / FALL_SECONDS).coerceIn(0f, 1f)
        val gone = ((pour.age - LIFT_SECONDS - pour.seconds) / FALL_SECONDS).coerceIn(0f, 1f)
        val top = lip.y - 12
        withClip(-1000f, top + (end + 6 - top) * gone * gone, 1000f, top + (end + 6 - top) * fallen * fallen) {
            // It opens the outline where it goes through
            if (pour.from == BAR) {
                val hole = turned(way * (tube.wide / 2 + EDGE), 3f, source.tilt)
                drawCircle(source.place.x + hole.x, source.place.y + hole.y, 9f, scene.solid(scene.ground))
            }
            if (pour.to == BAR) drawRect(x - 9, -PART / 2 - EDGE - 5, x + 9, -PART / 2, scene.solid(scene.ground))
            val path = Path().apply {
                moveTo(lip.x, lip.y)
                quadTo(x, lip.y, x, lip.y + 22)
                lineTo(x, end)
            }
            drawPath(path, scene.line(scene.fill, 9f + sin(scene.time * 34)))
        }
    }

    private fun Canvas.bar() {
        val shaken = if (spilling > 0) sin(spilling * 45) * (0.6f - spilling).coerceAtLeast(0f) * 14 else 0f
        withTranslation(tube.place.x + shaken, tube.place.y - nod(tube)) {
            withRotation(tube.tilt) {
                val half = tube.wide / 2
                val thick = PART / 2
                val outer = thick + EDGE
                drawRoundRect(-half - EDGE, -outer, half + EDGE, outer, outer, outer, scene.solid(scene.ground))
                val inside = Path().apply { addRoundRect(-half, -thick, half, thick, thick, thick, Path.Direction.CW) }
                drawPath(inside, scene.solid(scene.track))
                withClip(inside) { if (tube.shown > 0.02f) drawPath(water(), scene.solid(scene.fill)) }
                for (mark in 1 until tube.size) {
                    val x = -half + mark * WIDE
                    drawLine(x, -outer, x, -thick + 11, scene.line(scene.ground, 9f))
                    drawLine(x, -outer, x, -thick + 11, scene.line(scene.ink, 3.5f))
                }
                drawRoundRect(-half - EDGE, -outer, half + EDGE, outer, outer, outer, scene.line(scene.ink, 5 + 4 * tube.taken))
            }
        }
    }

    /** That of the bar: its end stands straight at rest, and lies down as the bar leans, for the water to stay level. */
    private fun water() = Path().apply {
        val half = tube.wide / 2
        val amount = tube.shown.coerceAtMost(tube.size.toFloat()) * WIDE
        val left = -half + slide * (tube.wide - amount)
        val lying = min(abs(tube.tilt) / TUBE_TILT, 1f) * 5.6f
        val end = end(amount, lying)
        val heights = (0..6).map { PART / 2 * (it / 3f - 1) }
        val right = heights.map { y ->
            val wave = tube.lean * y + tube.ripple * sin(y * 0.3f + scene.time * 11) * 0.8f
            if (amount > tube.wide - 2) half + 1 else max(left - 1, left + wave + if (tube.tilt < 0) end + lying * y else amount)
        }
        val ends = heights.map { y -> if (slide > 0.01f && tube.tilt > 0) min(half + 1, left + amount - end - lying * y) else left - 1 }
        moveTo(right.first(), heights.first())
        heights.zip(right).forEach { (y, x) -> lineTo(x, y) }
        heights.zip(ends).reversed().forEach { (y, x) -> lineTo(x, y) }
        close()
    }

    /** How far the water goes from the low end, half way up the bar: near either end, it only fills a corner. */
    private fun end(amount: Float, lying: Float): Float {
        val corner = lying * PART / 2
        val rest = tube.wide - amount
        return when {
            amount < corner -> sqrt(2 * lying * amount * PART) - corner
            rest < corner -> tube.wide - sqrt(2 * lying * rest * PART) + corner
            else -> amount
        }
    }

    /** What is too much runs over the side of the bar, on both sides of the number. */
    private fun Canvas.overflow() {
        if (spilling <= 0) return
        for (drip in 0 until 2 * SPILLS.size) {
            val x = SPILLS[drip % SPILLS.size] + drip / SPILLS.size * 17
            val age = spilling - (drip * 0.37f) % 0.3f - drip / SPILLS.size * 0.2f
            if (age <= 0) continue
            val head = PART / 2 + 700 * age * age
            val tail = PART / 2 + 700 * max(0f, age - 0.11f - drip % 3 * 0.04f).let { it * it }
            if (tail < PART / 2 + EDGE) drawRect(x - 9, PART / 2, x + 9, min(head, PART / 2 + EDGE + 5), scene.solid(scene.ground))
            if (tail < scene.edges.bottom) drawLine(x, tail, x, head, scene.line(scene.fill, 6f + drip % 3 * 2))
        }
    }

    private fun nod(vessel: Vessel) = abs(sin(vessel.nod / NOD_SECONDS * 6.28f)) * 9 * vessel.nod / NOD_SECONDS

    private fun Canvas.glass(index: Int) {
        val glass = vessels[index]
        val half = WIDE / 2
        val high = glass.high / 2
        withTranslation(glass.place.x, glass.place.y - nod(glass)) {
            withRotation(glass.tilt) {
                val outline = cup(half + EDGE, high, EDGE, 15f)
                drawPath(outline, scene.solid(scene.ground))
                if (glass.shown > 0.02f) {
                    withClip(cup(half, high, 0f, 9f)) {
                        withRotation(-glass.tilt) { drawPath(sea(glass), scene.solid(scene.fill)) }
                    }
                }
                for (mark in 1..glass.size) {
                    val y = high - mark * PART
                    drawLine(-half - EDGE, y, -half + 20, y, scene.line(scene.ground, 9f))
                    drawLine(-half - EDGE, y, -half + 20, y, scene.line(scene.ink, 3.5f))
                }
                drawPath(outline, scene.line(scene.ink, 5 + 4 * glass.taken))
            }
        }
    }

    /** The shape of a glass, open at the top. */
    private fun cup(half: Float, high: Float, under: Float, round: Float) = Path().apply {
        moveTo(-half, -high)
        lineTo(-half, high + under - round)
        quadTo(-half, high + under, -half + round, high + under)
        lineTo(half - round, high + under)
        quadTo(half, high + under, half, high + under - round)
        lineTo(half, -high)
    }

    /** Level whatever the glass does, but for its waves. */
    private fun sea(glass: Vessel) = Path().apply {
        val level = level(glass)
        moveTo(-200f, 200f)
        for (x in -200..200 step 8) {
            lineTo(x.toFloat(), level + glass.lean * x + glass.ripple * sin(x * 0.09f + scene.time * 11))
        }
        lineTo(200f, 200f)
        close()
    }

    private companion object {
        const val BAR = 0
        const val BIG = 1
        const val SMALL = 2
        val GLASSES = listOf(BIG, SMALL)

        /** A part of water, as wide and as high in the glasses as in the bar. */
        const val WIDE = 96f
        const val PART = 30f

        /** What a glass has above its last mark, and from the water to the middle of the outline. */
        const val BRIM = 8f
        const val EDGE = 6.5f

        /** From the middle to each glass, and the bottom of their water. */
        const val APART = 262f
        const val FLOOR = 195f

        /** How high above a glass another one is poured. */
        const val LIP = 16f
        const val TUBE_TILT = 10f
        const val GRAVITY = 760f
        const val LIFT_SECONDS = 0.32f
        const val FALL_SECONDS = 0.13f
        const val SPILL_SECONDS = 1.1f

        /** The middle of the head of the barman, over the number. */
        const val MAN = 62f
        const val NOD_SECONDS = 0.35f
        val SPILLS = floatArrayOf(-184f, -138f, -94f, 77f, 123f, 167f)
    }
}
