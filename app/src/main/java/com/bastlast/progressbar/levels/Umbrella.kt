package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sign
import kotlin.math.sin
import kotlin.random.Random

/**
 * It rains, and somebody small and grumpy keeps the bar dry under an umbrella, which the wind nearly turns over. Pulled
 * up, it does turn over: a bowl, which fills with what falls in it, and runs down its handle into the bar.
 *
 * HARDCORE: the wind turns it back, unless it is leaned into it; but a bowl that leans too far spills.
 */
class Umbrella : Level() {
    internal class Drop(var x: Float, var y: Float, val speed: Float) {
        /** Where it is on the cloth while it runs off, from -1 to 1. */
        var along: Float? = null

        /** Fallen from its edge, as a curtain that the wind leaves alone. */
        var hasRunOff = false
    }

    /** What splashes, and the height it falls back to. */
    internal class Speck(var x: Float, var y: Float, var speedX: Float, var speedY: Float, val size: Float, val floor: Float)

    internal val scene: Scene by lazy { Scene(this, R.string.scene53, step = ::step, draw = { umbrellaScene(this@Umbrella) }, touch = ::touch) }
    internal val drops = mutableListOf<Drop>()
    internal val specks = mutableListOf<Speck>()

    /** How far each side of the cloth is turned over, from 0, a dome, to 1, a bowl; and how fast it goes. */
    internal val turned = floatArrayOf(0f, 0f)
    private val pace = floatArrayOf(0f, 0f)

    @VisibleForTesting
    internal var isBowl = false
        private set

    /** In degrees, how far it leans, and seconds since it was pulled aside. */
    internal var lean = 0f
    private var aside = 0f

    /** Beyond what the bowl spills. */
    private val spills get() = hard(7f, 14f)

    /** From 0 to 1, how far the finger stretches the cloth. */
    internal var stretch = 0f
    private var grip: PointF? = null
    internal var finger: PointF? = null

    /** The water in the bowl, that on its way down the handle, and that in the bar: every drop goes from one to the next. */
    internal var bowl = 0f
    internal var running = 0f
    internal var water = 0f

    /** From which side the wind blows, -1 or 1, how hard, from 0 to 1, and when it changes. */
    @VisibleForTesting
    internal var wind = 1f
        private set
    internal var blow = 0f
    private var sky = 0f

    /** Whether the pennant tells of the wind, in the hard version, before it is there. */
    @VisibleForTesting
    internal var isWarned = false
        private set
    internal var pennant = 0f
    private var hasHit = false

    /** How wet they are, from 0 to 1, and seconds since the bar brims over. */
    internal var soaked = 0f
    internal var brimming = 0f

    override val stepSound = Sound.DROP
    override val fuse = 30

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = ConstraintLayout.LayoutParams.UNSET
            verticalBias = 0.08f
        }
        bar.isInvisible = true
        scene.doOnLayout { bar.translationY = LINE * scene.unit }
    }

    private fun touch(action: Int, place: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                finger = PointF(place.x, place.y)
                if (abs(place.x) < WIDE + 30 && place.y < LINE - 20) grip = PointF(place.x, place.y)
            }
            MotionEvent.ACTION_MOVE -> finger?.set(place.x, place.y)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                grip = null
                finger = null
            }
        }
    }

    /** The surface of the cloth, seen from the hand that holds it: from -1 to 1 across. */
    internal fun cloth(along: Float) = -LONG - stretch * 12 + DEEP * (1 - 2 * turned[if (along < 0) 0 else 1]) * along * along

    /** A point of the umbrella on the stage, as it leans. */
    internal fun onStage(x: Float, y: Float): Pair<Float, Float> {
        val turn = lean * PI.toFloat() / 180
        return x * cos(turn) - y * sin(turn) to HAND + x * sin(turn) + y * cos(turn)
    }

    private fun step(seconds: Float) {
        gusts(seconds)
        pull(seconds)
        for (side in 0..1) {
            val windward = if ((side == 1) == (wind > 0)) blow else blow * 0.25f
            val goal = if (isBowl) 1 - 0.5f * stretch - 0.3f * windward else 0.5f * stretch + windward * (0.4f + 0.05f * sin(scene.time * 31))
            pace[side] += ((goal - turned[side]) * 300 - pace[side] * 17) * seconds
            turned[side] += pace[side] * seconds
        }
        rain(seconds)
        flow(seconds)
        specks.forEach {
            it.speedY += 900 * seconds
            it.x += it.speedX * seconds
            it.y += it.speedY * seconds
        }
        specks.removeAll { it.y > it.floor && it.speedY > 0 }
        soaked = max(0f, soaked - 0.12f * seconds)
    }

    /** By the finger: upwards it stretches, then turns over at once; sideways it leans, and they want it back. */
    private fun pull(seconds: Float) {
        val from = grip
        val to = finger
        if (from == null || to == null) {
            stretch = stretch.towards(0f, 14f, seconds)
            lean = lean.towards(0f, 8f, seconds)
            aside = 0f
            return
        }
        val up = (from.y - to.y) * if (isBowl) -1 else 1
        stretch = stretch.towards((up / PULL).coerceIn(0f, 1.5f), 12f, seconds)
        val most = if (isBowl) FARTHEST else HELD_BACK
        val goal = ((to.x - from.x) * 0.2f).coerceIn(-most, most)
        lean = lean.towards(goal, 9f, seconds)
        aside = if (!isBowl && abs(goal) > 6) aside + seconds else 0f
        if (aside > 0.8f) {
            grip = null
            shrug()
        } else if (stretch >= 1) {
            turnOver()
            grip = null
        }
    }

    private fun shrug() {
        play(Sound.PRESS, 0.7f, 0.6f)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    private fun turnOver() {
        isBowl = !isBowl
        play(Sound.NET, if (isBowl) 0.8f else 0.6f)
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        val speed = if (isBowl) 9f else -9f
        pace[0] = speed
        pace[1] = speed
        stretch = 0f
        hasHit = false
        sky = 0f
        if (!isBowl) spill(bowl, 0f)
        // What was on the cloth flies off
        repeat(14) { splash((it - 6.5f) * 28, HAND - LONG - 10, 1, 190f, GROUND) }
    }

    /** In the game, now and then, it nearly turns over by itself. In the hard version, it is turned back. */
    private fun gusts(seconds: Float) {
        sky += seconds
        val every = if (isHard && isBowl) 3.2f else 4.6f
        val start = if (isHard && isBowl) 2f else 1.4f
        val now = sky - start
        isWarned = isHard && isBowl && now > -WARNING && now < 0
        pennant = pennant.towards(if (isWarned || now in 0f..BLOWS) 1f else 0f, 7f, seconds)
        val isBlowing = now in 0f..BLOWS && (isHard || !isBowl)
        blow = blow.towards(if (isBlowing) 1f else 0f, 9f, seconds)
        if (isHard && isBowl && now >= 0 && !hasHit) {
            hasHit = true
            // Leaned into the wind, it holds
            if (lean * wind < HOLDS) turnOver()
        }
        if (now > BLOWS + 0.5f) {
            sky = start - every + BLOWS + 0.5f
            wind = if (isHard) (if (Random.nextBoolean()) 1f else -1f) else -wind
            hasHit = false
        }
    }

    private fun splash(x: Float, y: Float, count: Int, strength: Float = 120f, floor: Float = y + 2) = repeat(count) {
        specks += Speck(x, y, (Random.nextFloat() - 0.5f) * strength * 1.4f, -strength * (0.5f + Random.nextFloat() * 0.7f), 2f + Random.nextFloat() * 1.6f, floor)
    }

    private fun rain(seconds: Float) {
        val edges = scene.edges
        val high = GROUND - edges.top + 40
        if (drops.isEmpty()) repeat((edges.width() * high * DENSITY).toInt()) {
            val x = edges.left + Random.nextFloat() * edges.width()
            // It has been raining for a while, but not under the umbrella
            val low = if (abs(x) < WIDE + 4) HAND + cloth(0f) else GROUND
            drops += Drop(x, edges.top + Random.nextFloat() * (low - edges.top), 430f + Random.nextInt(130))
        }
        val turn = -lean * PI.toFloat() / 180
        for (drop in drops) {
            val along = drop.along
            if (along != null) {
                // Down the cloth, which is not the same way once it leans
                val slope = along * 2 * DEEP / WIDE - turn
                val next = along + (if (slope < 0) -1 else 1) * seconds * (0.5f + abs(along)) * 1.5f
                drop.along = next.takeIf { abs(it) < 1 }
                drop.hasRunOff = drop.along == null
                val (x, y) = onStage(next * WIDE, cloth(next.coerceIn(-1f, 1f)))
                drop.x = x
                drop.y = y
                continue
            }
            val slant = if (drop.hasRunOff) 0f else -wind * blow * 62
            val beforeY = drop.y
            drop.y += drop.speed * seconds
            drop.x += slant * seconds
            // As the umbrella sees it
            val localX = drop.x * cos(turn) - (drop.y - HAND) * sin(turn)
            val localY = drop.x * sin(turn) + (drop.y - HAND) * cos(turn)
            val at = localX / WIDE
            val step = drop.y - beforeY + 6
            if (abs(at) < 1 && localY >= cloth(at) && localY - step < cloth(at)) land(drop, at) else if (drop.y > GROUND || drop.y > LINE - THICK / 2 && abs(drop.x) < HALF) reach(drop)
        }
    }

    private fun land(drop: Drop, at: Float) {
        if (isBowl) {
            bowl += hard(PER_DROP, PER_HARD_DROP)
            if (Random.nextInt(3) == 0) splash(drop.x, drop.y - 4, 1, 90f)
            renew(drop)
        } else {
            splash(drop.x, drop.y - 3, 1, 90f)
            drop.along = at
        }
    }

    private fun reach(drop: Drop) {
        if (abs(drop.x) < HALF) {
            // A few drops, when it is pulled aside
            water += PER_DROP
            soaked = min(1f, soaked + 0.12f)
            splash(drop.x, LINE - THICK / 2, 2)
        } else if (Random.nextInt(2) == 0) {
            splash(drop.x, GROUND - 2, 1, 90f)
        }
        renew(drop)
    }

    private fun renew(drop: Drop) {
        val edges = scene.edges
        drop.x = edges.left + Random.nextFloat() * edges.width() + wind * blow * 40
        drop.y = edges.top - Random.nextFloat() * 40
        drop.along = null
        drop.hasRunOff = false
    }

    /** Over the lower edge, for nobody. */
    private fun spill(amount: Float, side: Float) {
        bowl = max(0f, bowl - amount)
        if (side == 0f) soaked = min(1f, soaked + amount / FULL_BOWL)
        val (x, y) = onStage(side * WIDE, cloth(side))
        if (amount > 0.5f || Random.nextFloat() < amount * 4) splash(x, y + 6, if (amount > 0.5f) 12 else 1, 70f, GROUND)
    }

    private fun flow(seconds: Float) {
        if (isBowl && abs(lean) > spills) spill(bowl * (abs(lean) - spills) * 0.06f * seconds, sign(lean))
        val down = if (isBowl) min(bowl, bowl * 1.4f * seconds) else 0f
        bowl -= down
        running += down
        val into = running * min(1f, 5 * seconds)
        running -= into
        water += into
        filled = water.toInt()
        if (filled == FULL) {
            if (brimming == 0f) {
                soaked = 1f
                for (end in listOf(-HALF, 0f, HALF)) splash(end, LINE - THICK / 2, 12, 260f, GROUND)
            }
            brimming += seconds
        }
    }

    internal companion object {
        /** From the place of a bar, down to the one that is kept dry, the ground, and the hand that holds the umbrella. */
        const val LINE = 180f
        const val GROUND = 197f
        const val HAND = 120f
        const val THICK = 24f

        /** Half of the bar, and of the umbrella: wider, so that nothing falls in between. */
        const val HALF = 165f
        const val WIDE = 200f

        /** From the hand to the top of the cloth, and how deep it is. */
        const val LONG = 212f
        const val DEEP = 62f

        /** How far to pull, and how far it leans, in degrees, or less when it is to stay dry; what holds against the wind. */
        const val PULL = 105f
        const val FARTHEST = 28f
        const val HELD_BACK = 18f
        const val HOLDS = 9f

        /** Of the bar, for each drop: the same one that is seen to fall. */
        const val PER_DROP = 0.5f
        const val PER_HARD_DROP = 0.3f
        const val FULL_BOWL = 21f

        /** Drops for each square of the stage. */
        const val DENSITY = 0.000235f
        const val BLOWS = 1.1f
        const val WARNING = 1.3f
    }
}
