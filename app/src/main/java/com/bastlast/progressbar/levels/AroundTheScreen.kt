package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.random.Random

/**
 * A mouse, a cheese, and a big cat asleep in the way: swiped away from the cat, the mouse leaves the screen by an edge
 * and comes back by the other, up to the cheese. Then the piece has to be brought home, and the cat is still there.
 * Twice. Towards the cat it skids, panics, and bolts so far back that its muzzle shows at the other edge: the clue.
 *
 * Its hard version: the cat opens an eye now and then, once it has stopped snoring for longer than a run lasts. Nobody
 * must run while it looks.
 */
class AroundTheScreen : Level() {
    /** What the mouse is doing, and for how many seconds. */
    private enum class Act(val lasts: Float) {
        REST(1f), ROUND(1.05f), DASH(0.3f), SKID(0.35f), FRIGHT(0.5f), BOLT(0.4f), PEEK(1f), BACK(0.6f), NIBBLE(0.45f), HAND(0.4f), FEAST(0.6f)
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene90, step = ::step, draw = { nap.draw(this) }, touch = ::touch) }
    private val nap by lazy { CatNap(scene) }
    override val fuse = 40
    private var from: PointF? = null
    private var act = Act.REST

    /** How much of it is done, from 0 to 1, where it began, and where it ends. */
    private var done = 0f
    private var start = 0f
    private var goal = 0f

    /** Whether the mouse is beside the cheese, rather than at home. */
    private var isAway = false
    private var moves = 0

    /** Seconds before the cat looks, in the hard version; less than 0, it is looking. */
    private var nextLook = Random.nextFloat() + 2.1f

    /** When not to run: the cat looks, or is about to. */
    @VisibleForTesting
    internal val isWatched get() = nextLook < WARNING

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout {
            bar.translationY = CatNap.FLOOR * scene.unit
            nap.x = nap.home
        }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> from = PointF(finger.x, finger.y)
            MotionEvent.ACTION_UP -> from?.let {
                val way = finger.x - it.x
                if (abs(way) > SWIPED && abs(way) > abs(finger.y - it.y)) run(way > 0) else nap.tease(finger)
            }
            MotionEvent.ACTION_CANCEL -> from = null
        }
    }

    private fun run(toTheRight: Boolean) {
        if (act != Act.REST || filled == FULL) return
        nap.isFacingRight = toTheRight
        // At home the cat is on its right, and beside the cheese on its left
        if (toTheRight == isAway) {
            val far = if (isAway) nap.home + scene.edges.width() else nap.table - scene.edges.width()
            go(Act.ROUND, far)
        } else {
            go(Act.DASH, nap.barrier(isAway) + if (isAway) 30 else -30)
        }
    }

    private fun go(next: Act, to: Float = nap.x) {
        act = next
        done = 0f
        start = nap.x
        goal = to
    }

    private fun step(seconds: Float) {
        if (isHard) watch(seconds)
        if (act != Act.REST) done += seconds / act.lasts
        val way = done.coerceAtMost(1f)
        val before = nap.x
        nap.x = start + (goal - start) * when (act) {
            Act.DASH -> way * way
            Act.SKID, Act.BOLT -> 1 - (1 - way) * (1 - way)
            Act.ROUND -> way * way * (3 - 2 * way) * 0.6f + way * 0.4f
            else -> way * way * (3 - 2 * way)
        }
        if (act == Act.REST) nap.x = if (isAway) nap.table else nap.home
        nap.pace = nap.pace.towards(abs(nap.x - before) / seconds.coerceAtLeast(0.001f), 20f, seconds)
        nap.skid = nap.skid.towards(if (act == Act.SKID) 1f else 0f, 18f, seconds)
        nap.fright = nap.fright.towards(if (act in Act.FRIGHT..Act.PEEK) 1f else 0f, 16f, seconds)
        nap.jump = if (act == Act.FRIGHT) abs(sin(done * 2 * PI.toFloat())) * (1 - done * 0.5f) else 0f
        nap.nibble = if (act == Act.NIBBLE) done else 0f
        if (act != Act.REST && done >= 1) end()
        nap.step(seconds)
    }

    private fun end() {
        when (act) {
            Act.DASH -> {
                go(Act.SKID, nap.barrier(isAway))
                nap.look = CAUGHT_SECONDS
                if (isHard) return fall()
                shake()
            }
            Act.SKID -> go(Act.FRIGHT)
            // Out by the edge, all but its tail: its muzzle is at the other one
            Act.FRIGHT -> {
                nap.isFacingRight = !nap.isFacingRight
                go(Act.BOLT, if (isAway) scene.edges.right + OUT else scene.edges.left - OUT)
            }
            Act.BOLT -> go(Act.PEEK)
            Act.PEEK -> {
                nap.isFacingRight = !nap.isFacingRight
                go(Act.BACK, if (isAway) nap.table else nap.home)
            }
            Act.ROUND -> {
                nap.x = if (isAway) nap.home else nap.table
                isAway = !isAway
                go(if (isAway) Act.NIBBLE else Act.HAND)
            }
            Act.NIBBLE -> {
                nap.taken++
                nap.isCarrying = true
                reward()
            }
            Act.HAND -> {
                nap.isCarrying = false
                nap.stored++
                if (nap.stored == 2) go(Act.FEAST) else reward()
            }
            Act.FEAST -> reward()
            Act.BACK, Act.REST -> go(Act.REST)
        }
    }

    private fun reward() {
        moves++
        filled = moves * FULL / MOVES
        // Ready to go on: the nose towards what is wanted next, which the cat is in front of
        nap.isFacingRight = !isAway
        if (moves < MOVES) go(Act.REST)
    }

    /** Its snore stops, a run already begun has the time to end, then it looks for a second. */
    private fun watch(seconds: Float) {
        nextLook -= seconds
        nap.isSnoring = nextLook > WARNING
        if (nextLook < 0) {
            nap.look = maxOf(nap.look, 0.1f)
            if (act == Act.ROUND || act == Act.DASH) fall()
        }
        if (nextLook < -LOOKING) nextLook = WARNING + NAP + Random.nextFloat() * 1.6f
    }

    private companion object {
        const val MOVES = 4
        const val SWIPED = 40f

        /** How far beyond the edge it bolts, and for how long the cat keeps an eye open. */
        const val OUT = 16f
        const val CAUGHT_SECONDS = 1.3f

        const val NAP = 2.3f
        const val WARNING = 1.4f
        const val LOOKING = 1f
    }
}
