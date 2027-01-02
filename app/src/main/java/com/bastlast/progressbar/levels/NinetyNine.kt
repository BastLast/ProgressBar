package com.bastlast.progressbar.levels

import android.content.Context
import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.content.edit
import androidx.core.view.isInvisible
import com.bastlast.progressbar.Hardcore
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.paint
import java.text.NumberFormat
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** Where the last percent of NinetyNine is: in its bar, behind the door of the first level, or on its way back. */
internal enum class LostPercent {
    HOME, FLED, CAUGHT;

    companion object {
        private const val FILE = "level99"
        private const val KEY = "lost"

        private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

        fun of(context: Context) = kept(context).getString(KEY, null).let { name -> entries.firstOrNull { it.name == name } } ?: HOME

        /** At once: the phone may close the game. */
        fun write(context: Context, where: LostPercent) = kept(context).edit(commit = true) { if (where == HOME) clear() else putString(KEY, where.name) }
    }
}

/**
 * The bar stops at 99 %: its last percent wakes up, hops off and runs away through a small door, that of level 1. It is to
 * be fetched there, by leaving this level for that one: see [OneButton]. Caught, it comes back and lies down in its place.
 *
 * Where the list of levels is out of reach, in a run or in the HARDCORE mode, the door is ajar and opens on level 1.
 * HARDCORE: it is on its guard there. It can only be caught while it has its back turned.
 */
class NinetyNine : Level() {
    internal enum class Phase { FILLING, FLEEING, GONE, ROOM, CAUGHT, RETURNING }

    @VisibleForTesting
    internal var phase = Phase.FILLING
        private set
    private val scene: Scene by lazy { Scene(this, R.string.scene99, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }

    /** What paints the first level, behind the door. */
    private val far by lazy {
        val first = if (isHard) Hardcore.painted(this, 1) else look.inflater(this, 1).context
        LooseEasel(first.paint(R.attr.ground), first.paint(R.attr.ink), first.paint(R.attr.fill), first.paint(R.attr.on_fill), first.paint(R.attr.track_color), number.typeface)
    }
    private val there by lazy { Crayon(far) }
    private val percent = NumberFormat.getPercentInstance()
    override val fuse = 40
    override val hasFuse get() = phase != Phase.CAUGHT && phase != Phase.RETURNING

    /** Whether the way goes by the real level 1, and what happens is written down: only in the game itself. */
    private val isTold get() = !isHard && !inRun

    /** Whether the door can be opened from here. */
    @VisibleForTesting
    internal val isAjar by lazy { !isTold || !Progress.isOpen(this, OneButton::class.java) }

    /** How fast the story goes: nobody wants to hear it at length against the clock. */
    private val haste get() = if (inRun) 1.9f else if (isHard) 1.4f else 1f

    private var reached = 0f
    private val scale = Scale()

    /** Since the phase began, at the pace of the story, and what was heard already in it. */
    private var since = 0f
    private var heard = 0
    private var hole = 0f
    private var wobbled = 9f
    private var door = 0f
    private var rattle = 0f
    private var peek = 0f
    private var laugh = 0f
    private var room = 0f
    private var press = 0f
    private var startled = -1f
    private var turn = 1f

    // Its guard, in the HARDCORE mode

    /** Whether it has its eyes on who plays, until when, and since when. */
    @VisibleForTesting
    internal var isLooking = true
        private set
    private var until = 0f
    private var turnedAt = -1f
    private var hummed = 0f
    private val doubts get() = isHard && phase == Phase.ROOM && !isLooking && until - scene.time < DOUBT_LASTS

    // Where things are

    private val end get() = min(scene.reach, scene.edges.right - max(8f, scene.camera) - 4)
    private val floor get() = min(scene.edges.bottom - 30, 214f)

    /** Where the door, its place in the bar and the lost one in the room are touched, for the tests too. */
    @VisibleForTesting
    internal val doorAt get() = 0f to floor - DOOR_TALL / 2

    @VisibleForTesting
    internal val holeAt get() = end - PercentPose.HOLE / 2 to 0f

    @VisibleForTesting
    internal val isRoomOpen get() = phase == Phase.ROOM && room > 0.9f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        val was = when {
            isTold -> LostPercent.of(this)
            savedInstanceState != null -> LostPercent.entries[savedInstanceState.getInt(WHERE)]
            else -> if (startsOver) LostPercent.FLED else LostPercent.HOME
        }
        if (was != LostPercent.HOME) {
            reached = MISSING
            hole = 1f
            begin(if (was == LostPercent.CAUGHT) Phase.RETURNING else Phase.GONE)
            door = if (phase == Phase.GONE) rest else 0f
            // As it was left: that is no step to be heard
            bar.progress = reached.toInt()
        }
    }

    /** A screen made again goes on where it was, more or less. */
    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        val where = when (phase) {
            Phase.FILLING, Phase.FLEEING -> LostPercent.HOME
            Phase.GONE, Phase.ROOM -> LostPercent.FLED
            Phase.CAUGHT, Phase.RETURNING -> LostPercent.CAUGHT
        }
        outState.putInt(WHERE, where.ordinal)
    }

    /** How wide the door is when nobody is at it. */
    private val rest get() = if (isAjar) 0.24f else 0f

    private fun begin(next: Phase) {
        phase = next
        since = 0f
        heard = 0
    }

    /** In the HARDCORE mode the bar that fills by itself is not yet a try: it is only shown. */
    private fun show() {
        if (!isHard) {
            filled = reached.toInt()
            return
        }
        val before = bar.progress
        bar.progress = reached.toInt()
        scale.climb(before, bar.progress)?.let { play(Sound.STEP, Scale.speed(bar.progress), it) }
    }

    // The story

    private fun step(seconds: Float) {
        since += seconds * haste
        when (phase) {
            Phase.FILLING -> {
                // Fast, then slower and slower, as they all are
                reached = min(MISSING, reached + seconds * haste * max(5f, (104 - reached) * 1.5f))
                show()
                if (reached == MISSING) begin(Phase.FLEEING)
            }
            Phase.FLEEING -> {
                hear(1.95f, 0) { play(Sound.POP, share = 0.5f) }
                for (foot in 0 until 5) hear(2.5f + foot * 0.22f, foot + 1) { play(Sound.CLICK, Scale.higher(foot % 2 * 2), 0.4f) }
                hear(4.05f, 6, ::slam)
                if (since > 4.5f) begin(Phase.GONE)
            }
            Phase.GONE -> Unit
            Phase.ROOM -> if (isHard && room > 0.9f) watch()
            Phase.CAUGHT -> if (since > LostGuest.SURPRISE) {
                begin(Phase.RETURNING)
                room = 1f
            }
            Phase.RETURNING -> {
                for (foot in 0 until 7) hear(0.8f + foot * 0.24f, foot) { play(Sound.CLICK, Scale.higher(foot % 2 * 2), 0.3f) }
                hear(1.25f, 7) { play(Sound.KNOCK, share = 0.5f) }
                hear(2.5f, 8) { play(Sound.POP, share = 0.4f) }
                if (since > 3.85f && filled < FULL) {
                    if (isTold) LostPercent.write(this, LostPercent.HOME)
                    filled = FULL
                }
            }
        }
        live(seconds)
    }

    /** Once in a phase, at its time: what is seen is heard. */
    private fun hear(at: Float, rank: Int, play: () -> Unit) {
        if (heard != rank || since < at) return
        heard++
        play()
    }

    private fun slam() {
        play(Sound.KNOCK)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        rattle = 1f
        if (isTold) LostPercent.write(this, LostPercent.FLED)
    }

    private fun between(least: Float, most: Float) = least + Random.nextFloat() * (most - least)

    /** Its eyes on who plays, then its back, and a doubt just before it turns round. */
    private fun watch() {
        val now = scene.time
        if (turnedAt < 0) {
            turnedAt = now
            until = now + between(1.3f, 2.1f)
        }
        if (now > until) {
            isLooking = !isLooking
            turnedAt = now
            until = now + if (isLooking) between(1.3f, 2.1f) else between(1.3f, 1.9f)
        }
        if (!isLooking && !doubts && now - hummed > 0.26f) {
            hummed = now
            play(Sound.CLICK, Scale.higher(HUM.random()), 0.7f)
        }
    }

    // The finger

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        when (phase) {
            Phase.GONE -> when {
                abs(finger.x) < 62 && finger.y > doorAt.second - 76 && finger.y < doorAt.second + 84 -> if (isAjar) open() else giggle()
                abs(finger.y) < 44 && abs(finger.x) < scene.reach + 20 -> {
                    wobbled = 0f
                    scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                }
            }
            Phase.ROOM -> when {
                room < 0.9f -> Unit
                abs(finger.x - LOST_AT.first) < 52 && abs(finger.y - LOST_AT.second) < 62 -> grab()
                abs(finger.x) < 60 && abs(finger.y - ROOM_KEY) < 40 -> {
                    press = 1f
                    play(Sound.PRESS)
                    scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                }
            }
            else -> Unit
        }
    }

    private fun giggle() {
        rattle = 1f
        laugh = 1.7f
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        play(Sound.CLICK, share = 0.5f)
        GIGGLE.forEachIndexed { index, high -> after(250L + index * 130) { play(Sound.CLICK, Scale.higher(high)) } }
    }

    private fun open() {
        begin(Phase.ROOM)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        play(Sound.PEEL, share = 0.6f)
    }

    private fun grab() {
        startled = scene.time
        play(Sound.POP)
        // A slow phone may tell of the finger later than it came
        val late = scene.time - turnedAt - (SystemClock.uptimeMillis() - scene.touchedAt) / 1_000f
        if (isHard && isLooking && late > ON_ITS_WAY) {
            fall()
            return
        }
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        isLooking = true
        begin(Phase.CAUGHT)
    }

    // Its life

    private fun live(seconds: Float) {
        val quick = seconds * haste
        wobbled += seconds
        rattle = max(0f, rattle - seconds * 2.4f)
        laugh = max(0f, laugh - seconds)
        press = max(0f, press - seconds * 5)
        val isWhole = phase == Phase.FILLING || phase == Phase.FLEEING && since < 1.9f || phase == Phase.RETURNING && since > 3.3f
        hole = hole.towards(if (isWhole) 0f else 1f, 12f, quick)
        // From time to time, it comes to see whether somebody is there
        val isSpying = laugh > 0 || phase == Phase.GONE && scene.time % 6 > 4.2f
        peek = peek.towards(if (isSpying) 1f else 0f, 9f, seconds)
        val isPassing = phase == Phase.FLEEING && since > 2.9f && since < 3.95f || phase == Phase.RETURNING && since < 1.15f
        // It swings open slowly, and shuts at once
        door = door.towards(if (isPassing) 1f else if (phase == Phase.GONE || phase == Phase.FLEEING) rest else 0f, if (isPassing) 14f else 30f, quick)
        room = if (phase == Phase.ROOM || phase == Phase.CAUGHT) min(1f, room + quick * 3) else max(0f, room - quick * 3.4f)
        turn = turn.towards(if (isLooking) 1f else -1f, 26f, seconds)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        there.canvas = this@paint
        far.time = scene.time
        val edge = scene.edges.right + 4
        val floor = floor
        val isWon = filled == FULL
        val pose = if (phase == Phase.FLEEING) fleeing() else if (phase == Phase.RETURNING && !isWon) returning() else null
        // On the sill: between the door and what is behind it
        val isInside = phase == Phase.FLEEING && since > 3.5f || phase == Phase.RETURNING && since < 0.75f
        hallway(edge, scene.edges.bottom, floor)
        shortBar(end, if (isWon) 2f else reached / MISSING, if (isWon) 0f else hole, if (wobbled < 1) sin(wobbled * 26) * (1 - wobbled) else 0f)
        write(percent.format((if (isWon) FULL else reached.toInt()) / 100.0), 0f, 32f, 26f, ink)
        val sways = if (phase == Phase.GONE && isAjar) door + 0.05f * sin(time * 2.6f) else door
        doorway(floor, sways, there.ground, there.fill)
        if (pose != null && isInside) percent(pose, fill, onFill)
        door(floor, sways, rattle, peek, there.ground, there.fill)
        giggle(floor, min(1f, laugh))
        if (pose != null && !isInside) percent(pose, fill, onFill)
        if (room > 0) {
            val seen = room * room * (3 - 2 * room)
            box(-edge, scene.edges.top - 4, edge, scene.edges.bottom + 4, 0f, ground.faded(0.86f * seen))
            levelOne(there, floor, seen, press) { hidden() }
        }
    }

    /** It sits on the bar of the first level. */
    private fun Crayon.hidden() {
        val lost = PercentPose()
        lost.x = ROOM_END - 36
        lost.y = ROOM_BAR - 8
        lost.isSeated = true
        lost.turn = turn
        if (startled >= 0) {
            lost.fright = LostGuest.fright(time - startled)
            lost.turn = 1f
            if (!isFallen) lost.sad = LostGuest.regret(time - startled)
        } else if (isHard) {
            // Left, right, then straight at whoever is there
            val looked = time - turnedAt
            lost.gazeX = if (looked < 0.3f) -1f else if (looked < 0.6f) 1f else 0f
        } else {
            lost.gazeX = sin(time * 1.1f)
        }
        percent(lost, fill, onFill)
        if (isHard && startled < 0 && room > 0.9f) humming(lost.x, lost.y, if (isLooking || doubts) 0f else 1f, if (doubts) 1f else 0f)
    }

    /** How far something has gone from one instant to another, slowly at both ends. */
    private fun share(from: Float, to: Float) = straight(from, to).let { it * it * (3 - 2 * it) }

    private fun straight(from: Float, to: Float) = ((since - from) / (to - from)).coerceIn(0f, 1f)

    /** It wakes up in the bar, looks around, hops off and runs to the door. */
    private fun fleeing() = PercentPose().apply {
        val hop = straight(1.95f, 2.45f)
        val run = straight(2.45f, 3.55f)
        sleep = if (since < 0.25f) 1f else 0f
        lay(share(0.45f, 0.85f))
        gazeX = if (since < 0.9f) 0f else if (since < 1.25f) -1f else if (since < 1.6f) 1f else if (since < 1.95f) 0f else -1f
        if (hop > 0) {
            x += (end - 84 - x) * hop
            y = -8 + (floor + 8) * hop - 190 * hop * (1 - hop)
            way = -1f
        }
        if (run > 0) {
            x = (end - 84) * (1 - run) + 6 * run
            y = floor
            stride = since * 21
            pace = if (run < 1) 1f else 0.5f
        }
        enter(share(3.5f, 3.9f))
    }

    /** Out of the door, its head down, to its place. */
    private fun returning() = PercentPose().apply {
        val walk = straight(0.7f, 2.45f)
        val hop = straight(2.45f, 2.9f)
        lay(if (hop >= 1) 1 - share(3.05f, 3.45f) else 1f)
        sleep = if (since > 3.5f) 1f else 0f
        sad = 1 - share(3.5f, 3.6f)
        if (hop < 1) {
            val edge = end - 84
            x = if (hop > 0) edge + (end - 13 - edge) * hop else 6 + (edge - 6) * walk
            y = if (hop > 0) floor - (floor + 8) * hop - 190 * hop * (1 - hop) else floor
            way = if (walk > 0) 1f else 0f
            stride = since * 13
            pace = if (walk > 0 && hop == 0f) 0.65f else 0f
        }
        enter(1 - share(0.25f, 0.7f))
    }

    /** From its place in the bar to its feet, over it. */
    private fun PercentPose.lay(up: Float) {
        lie = 1 - up
        size = PercentPose.ASLEEP + (PercentPose.GROWN - PercentPose.ASLEEP) * up
        x = end - PercentPose.HOLE + (PercentPose.HOLE - 13) * up
        y = -8 * up
    }

    /** Through the door: a step further away. */
    private fun PercentPose.enter(into: Float) {
        size *= 1 - 0.3f * into
        y -= 5 * into
        x -= 6 * into
    }

    internal companion object {
        /** Where the lost one is touched, in the room. */
        @VisibleForTesting
        val LOST_AT = ROOM_END - 36 to ROOM_BAR - 34

        /** A finger already on its way when it turns round is no mistake. */
        const val ON_ITS_WAY = 0.15f
        private const val DOUBT_LASTS = 0.4f
        private const val MISSING = 99f
        private const val WHERE = "where"

        /** In semitones. */
        private val HUM = listOf(7, 4, 9, 5)
        private val GIGGLE = listOf(9, 11, 7, 11, 9)
    }
}
