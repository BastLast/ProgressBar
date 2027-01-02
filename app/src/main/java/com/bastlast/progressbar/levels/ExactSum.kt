package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.provider.Settings
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat.AccessibilityActionCompat
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** Who may take the lift, and how wide they stand. Each walks in that many seconds. */
internal enum class Kind(val wide: Float, val seconds: Float, val sign: String) {
    HIPPO(98f, 0.6f, "🦛"), GIRAFFE(58f, 0.5f, "🦒"), TURTLE(90f, 0.65f, "🐢"), PENGUIN(50f, 0.45f, "🐧"), NUMBER(64f, 0.85f, "")
}

/** One of them, on their way from the landing, 0, to the lift, 1. */
internal class Rider(val kind: Kind, val weight: Int) {
    var isIn = false
    var way = 0f
    val isAboard get() = way == 1f

    /** Where it waits, and where it stands in the lift, which depends on who else is there. */
    var home = 0f
    var slot = Float.NaN

    /** Thrown out: in the air, then sorry for a while. */
    var isThrown = false
    var sorry = 0f

    /** From 0 to 1, how flat it has just landed. */
    var squash = 0f

    /** Where its feet are. */
    var x = 0f
    var y = 0f
}

/** What everybody weighs. The best two of the game itself miss 100 by exactly the number of the level, which has to get in too. */
internal object Load {
    fun inTheGame(place: Int) = mapOf(Kind.HIPPO to 58, Kind.GIRAFFE to 42 - place, Kind.PENGUIN to 37 - place)

    /** Dealt again each time in the HARDCORE mode, for one set only to make 100: two or three of the four, and the number. */
    fun dealt(place: Int, dice: Random = Random.Default): Map<Kind, Int> {
        while (true) {
            val weights = List(4) { dice.nextInt(11, 62) }.sortedDescending()
            val right = exact(weights, place)
            // Never the two it takes in the game itself, for it to be worked out again
            if (weights.distinct().size == 4 && right.size == 1 && place in right[0] && right[0] != listOf(weights[0], weights[1], place)) return listOf(Kind.HIPPO, Kind.GIRAFFE, Kind.TURTLE, Kind.PENGUIN).zip(weights).toMap()
        }
    }

    /** The sets that weigh exactly 100. */
    fun exact(weights: List<Int>, place: Int): List<List<Int>> {
        val all = weights + place
        return (1 until (1 shl all.size)).map { set -> all.filterIndexed { index, _ -> set shr index and 1 == 1 } }.filter { it.sum() == Level.FULL }
    }
}

/**
 * A lift that only leaves with exactly 100, its load being the bar. Those who wait for it walk in and out as they are
 * tapped. No set of them makes 100: the best two miss it by the number of the level, which has to come down and get in.
 *
 * HARDCORE: four of them, who never weigh the same twice, and the first one in starts a countdown, a lamp after the
 * other: once they are all out the doors shut, on exactly 100 or on a fall. An overload is one too.
 */
class ExactSum : Level() {
    internal val scene: Scene by lazy { Scene(this, R.string.scene7, step = ::step, draw = { lift.paint(this) }, touch = ::touch) }
    private val lift by lazy { LiftDrawing(this) }
    private val place by lazy { number.text.toString().toInt() }
    internal val riders by lazy { (if (isHard) Load.dealt(place) else Load.inTheGame(place)).map { (kind, weight) -> Rider(kind, weight) } + Rider(Kind.NUMBER, place) }
    override val fuse = 45

    /** What is in the lift, and how low it hangs. */
    internal val load get() = riders.filter { it.isAboard }.sumOf { it.weight }
    internal var sink = 0f
        private set
    private var sinking = 0f

    /** Seconds since too many got in, and since everybody is right; less than 0 when it is not so. */
    internal var alarm = -1f
        private set
    internal var leaving = -1f
        private set

    /** Seconds since the first one got in, for the lamps of the HARDCORE mode. */
    internal var waited = 0f
        private set

    /** How much the doors are being asked to shut for nothing. */
    internal var poked = 0f
        private set

    /** How long the right two have been waiting for the last one. */
    internal var hoping = 0f
        private set

    /** Who asked the phone for fewer animations sees nobody jump nor shake. */
    internal val isCalm by lazy { Settings.Global.getFloat(contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f }

    internal val floor get() = scene.edges.bottom - 26
    internal val doorRight get() = scene.reach - 10
    internal val doorLeft get() = doorRight - 280

    private val handles = mutableListOf<View>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
        riders.forEach(::addHandle)
    }

    /** What a screen reader finds and presses; the finger goes through, to the drawing. */
    private fun addHandle(rider: Rider) {
        val handle = View(this).apply { contentDescription = "${rider.kind.sign} ${rider.weight}".trim() }
        ViewCompat.setAccessibilityDelegate(handle, object : androidx.core.view.AccessibilityDelegateCompat() {
            override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfoCompat) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = Button::class.java.name
                info.isClickable = true
                info.isFocusable = true
                info.isSelected = rider.isIn
                info.addAction(AccessibilityActionCompat.ACTION_CLICK)
            }

            override fun performAccessibilityAction(host: View, action: Int, args: Bundle?) =
                if (action == AccessibilityNodeInfoCompat.ACTION_CLICK) true.also { call(rider) } else super.performAccessibilityAction(host, action, args)
        })
        findViewById<ViewGroup>(R.id.level).addView(handle, ViewGroup.LayoutParams(1, 1))
        handles += handle
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        val near = riders.filter { box(it).contains(finger.x, finger.y) }.minByOrNull { abs(it.x - finger.x) }
        if (near != null) call(near) else if (finger.x in doorLeft..doorRight && finger.y > 12 && alarm < 0 && leaving < 0) poke()
    }

    /** Where a finger finds it, which is never small. */
    @VisibleForTesting
    internal fun box(rider: Rider): RectF {
        val half = rider.kind.wide / 2 + 6
        return RectF(rider.x - half, rider.y - if (rider.kind == Kind.GIRAFFE) 142 else 100, rider.x + half, rider.y + 14)
    }

    /** The doors only mean to shut: there is not 100 in there. */
    private fun poke() {
        poked = 1f
        play(Sound.CLICK)
    }

    private fun call(rider: Rider) {
        if (alarm >= 0 || leaving >= 0 || rider.isThrown) return
        rider.isIn = !rider.isIn
        rider.sorry = 0f
        play(Sound.PRESS)
    }

    private fun step(seconds: Float) {
        place()
        for (rider in riders) walk(rider, seconds)
        val weighs = load
        if (leaving < 0 && alarm < 0) weigh(weighs, seconds)
        sinking += ((weighs / 100f * 11 + if (alarm >= 0) 9 else 0) - sink) * 190 * seconds
        sinking *= exp(-9 * seconds)
        sink += sinking * seconds
        poked = max(0f, poked - seconds * 1.7f)
        val isHoping = !isHard && weighs == FULL - place && riders.last().way == 0f && riders.none { it.isIn && !it.isAboard }
        hoping = if (isHoping) hoping + seconds else 0f
        if (alarm >= 0) {
            alarm += seconds
            if (alarm > ALARM_SECONDS) throwOut()
        }
        if (leaving >= 0) {
            leaving += seconds
            // Said again until it is heard: the bar holds its breath while the player is being asked something
            if (leaving > LEAVING_SECONDS && filled < FULL) filled = FULL
        }
        show()
    }

    /** From the widest at the back to whoever is the last to fit, closer to one another when there are many. */
    private fun place() {
        val land = doorLeft - 12 + scene.reach
        riders.forEach {
            it.home = when (it.kind) {
                Kind.HIPPO -> land * hard(0.68f, 0.73f)
                Kind.GIRAFFE -> land * hard(0.37f, 0.47f)
                Kind.TURTLE -> land * 0.28f
                Kind.PENGUIN -> land * hard(0.12f, 0.08f)
                Kind.NUMBER -> land * 0.91f
            } - scene.reach
        }
        val going = riders.filter { it.isIn }
        val close = min(1f, 262 / max(1f, going.sumOf { it.kind.wide.toDouble() }.toFloat()))
        // The snout of the giraffe goes further than its feet
        var right = doorRight - if (going.firstOrNull()?.kind == Kind.GIRAFFE) 24 else 13
        for (rider in going) {
            val goal = right - rider.kind.wide * close / 2
            rider.slot = if (rider.slot.isNaN() || rider.way == 0f) goal else rider.slot + (goal - rider.slot) * 0.16f
            right -= rider.kind.wide * close
        }
    }

    private fun walk(rider: Rider, seconds: Float) = rider.run {
        val before = way
        way = (way + seconds / (if (isThrown) THROW_SECONDS else kind.seconds) * if (isIn) 1 else -1).coerceIn(0f, 1f)
        squash *= exp(-9 * seconds)
        sorry = max(0f, sorry - seconds / 1.8f)
        if (slot.isNaN()) slot = doorLeft + 40
        val along = way * way * (3 - 2 * way)
        y = floor
        if (kind == Kind.NUMBER) {
            val top = scene.digit(0).bottom - 2
            when {
                isThrown -> {
                    x = scene.numberX + (slot - scene.numberX) * way
                    y = top + (floor - top) * way - if (isCalm) 0f else sin(way * PI.toFloat()) * 50
                }
                // Down from its place first, then on its feet
                way < HOP -> {
                    val gone = way / HOP
                    x = scene.numberX + (home - scene.numberX) * gone
                    y = top + (floor - top) * gone * gone - if (isCalm) 0f else sin(gone * PI.toFloat()) * 34
                }
                else -> x = home + (slot - home) * (way - HOP) / (1 - HOP)
            }
            if (before < HOP && way >= HOP) squash = 1f
        } else {
            x = home + (slot - home) * along
            if (isThrown && !isCalm) y -= sin(way * PI.toFloat()) * 84
        }
        if (before < 1 && way == 1f) squash = 0.7f
        if (isThrown && way == 0f) {
            isThrown = false
            squash = 1f
            sorry = 1f
        }
    }

    private fun weigh(weighs: Int, seconds: Float) {
        when {
            weighs > FULL -> {
                alarm = 0f
                // Nobody else gets in, and whoever was on the way stays out
                riders.forEach { if (!it.isAboard) it.isIn = false }
                fail()
                return
            }
            weighs == FULL -> {
                leaving = 0f
                riders.forEach { if (!it.isAboard) it.isIn = false }
                scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            }
        }
        filled = min(weighs, FULL - 1)
        if (isHard && (waited > 0 || weighs > 0)) {
            waited += seconds
            if (waited > COUNTDOWN && weighs != FULL) fall()
        }
    }

    private fun throwOut() {
        alarm = -1f
        riders.filter { it.way > 0 }.forEach {
            it.isIn = false
            it.isThrown = true
        }
        // Whoever was left outside is glad of it
        play(Sound.KNOCK, 1.3f, 0.5f)
    }

    /** The handles of the screen reader follow. */
    private fun show() = riders.zip(handles) { rider, handle ->
        val area = box(rider)
        val (left, top) = scene.toX(0f) to scene.toY(0f)
        handle.layout(((area.left - left) * scene.unit).toInt(), ((area.top - top) * scene.unit).toInt(), ((area.right - left) * scene.unit).toInt(), ((area.bottom - top) * scene.unit).toInt())
    }

    internal companion object {
        /** The part of its way the number spends in the air. */
        const val HOP = 0.55f
        const val THROW_SECONDS = 0.55f
        const val ALARM_SECONDS = 0.8f

        /** The doors take the first part of it. */
        const val DOORS_SECONDS = 0.3f
        const val LEAVING_SECONDS = 0.95f

        /** In the HARDCORE mode, from the first one in to the doors. */
        const val COUNTDOWN = 6f
        const val LAMPS = 4
    }
}
