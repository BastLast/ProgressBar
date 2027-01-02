package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.annotation.SuppressLint
import android.graphics.Rect
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.animation.CycleInterpolator
import android.widget.GridLayout
import android.widget.ProgressBar
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.PARENT_ID
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.view.children
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.Look
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.hypot
import kotlin.random.Random

/**
 * The end screen, with a bar per level: but one of them never fills, and the number of the level is still there.
 *
 * HARDCORE: it is nearly full, another one takes its place every now and then, and a full one touched is a fall. It
 * trembles before it goes, and a finger on its way there is forgiven.
 */
class FakeEnding : Level() {
    private val bars: GridLayout by lazy { findViewById(R.id.level75_bars) }

    /** Away from the edges, and from the clue at the top right. */
    @VisibleForTesting
    internal val short: ProgressBar get() = bars.getChildAt(shortest) as ProgressBar
    private var shortest = Random.nextInt(1, ROWS - 1) * COLUMNS + Random.nextInt(2, COLUMNS / 2)

    /** How many times another one took its place, in the hard version, and whether it was found. */
    private var moves = 0
    private var isFound = false

    /** The one before, and when it filled up. */
    private var before: View? = null
    private var leftAt = 0L
    private val stuckAt get() = hard(STUCK_AT, STUCK_HARD_AT)
    private val hasPoured get() = SystemClock.uptimeMillis() - startedAt > LEVELS.size * CASCADE_MS + FILLING_MS
    override val fuse = 25
    private var startedAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val screen = findViewById<ViewGroup>(R.id.level)
        screen.addView(layoutInflater.inflate(R.layout.level75_credits, screen, false), 0, ConstraintLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        bar.isInvisible = true
        number.textSize = 26f
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            topToTop = UNSET
            bottomToTop = UNSET
            bottomToBottom = PARENT_ID
            endToEnd = UNSET
            startToStart = R.id.bar
            bottomMargin = resources.displayMetrics.density.times(20).toInt()
        }
        // The HARDCORE ground is black whatever the look: the bars of the full one would not be seen on it
        val tints = if (isHard && look == Look.FULL) Look.COLOUR else look
        repeat(LEVELS.size) { tints.inflater(this, it + 1).inflate(R.layout.end_bar, bars) }
        bars.children.forEach {
            it.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
            it.updateLayoutParams<GridLayout.LayoutParams> {
                topMargin *= SPREAD
                bottomMargin *= SPREAD
            }
        }
        listenToBars()
        if (savedInstanceState == null) {
            play(Sound.ACHIEVEMENT)
        }
        every(HICCUP_MS) { if (hasPoured && !isHard) hiccup() }
        if (isHard) every(TREMBLING_MS) { if (!isFound) watch() }
        cascade()
    }

    /** For who hears the screen, the short bar is the only one told, with how full it is. */
    @SuppressLint("ClickableViewAccessibility")
    private fun listenToBars() {
        short.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        short.setOnClickListener { complete() }
        (bars.parent as View).setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) touch(event.rawX, event.rawY)
            false
        }
    }

    override fun onResume() {
        super.onResume()
        // Sooner than elsewhere: a player may believe it, and close the game. The HARDCORE mode gives no clue
        if (!isHard) after(HELP_MS) { findViewById<View>(R.id.help).isVisible = !findViewById<View>(R.id.hints).isVisible }
        every(LOOK_MS, ::makeRoomForTheClue)
    }

    /** Plays the end again: it only shows better that a bar stays behind. */
    override fun press(view: View) = cascade()

    private fun cascade() {
        startedAt = SystemClock.uptimeMillis()
        moves = 0
        bars.children.forEachIndexed { index, view ->
            fill(view as ProgressBar, 0, if (view == short) stuckAt else FULL).apply { startDelay = index * CASCADE_MS }.start()
            view.progress = 0
        }
    }

    private fun fill(bar: ProgressBar, vararg way: Int) = ObjectAnimator.ofInt(bar, "progress", *way).setDuration(FILLING_MS).apply { setAutoCancel(true) }

    /** It trembles for a while, then goes. */
    private fun watch() {
        val left = startedAt + LEVELS.size * CASCADE_MS + (moves + 1) * STAYS_MS - SystemClock.uptimeMillis()
        if (left < 0) return move()
        val aside = if (left / TREMBLING_MS % 2 == 0L) TREMBLING_DP else -TREMBLING_DP
        short.translationX = if (left < TREMBLES_MS) aside * resources.displayMetrics.density else 0f
    }

    /** It fills up, and one of the others comes down. */
    private fun move() {
        moves++
        before = short
        leftAt = SystemClock.uptimeMillis()
        short.translationX = 0f
        fill(short, FULL).start()
        short.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        short.setOnClickListener(null)
        short.isClickable = false
        shortest = LEVELS.indices.filter { it != shortest }.random()
        short.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        short.setOnClickListener { complete() }
        fill(short, stuckAt).start()
    }

    private fun hiccup() = fill(short, STUCK_AT, STUCK_AT + 12, STUCK_AT).start()

    private fun touch(x: Float, y: Float) {
        fun distance(view: View) = place(view).let { hypot(it.exactCenterX() - x, it.exactCenterY() - y) }
        val near = resources.displayMetrics.density * NEAR_DP
        if (distance(short) < near) {
            complete()
            return
        }
        val nearest = bars.children.minBy(::distance)
        if (distance(nearest) < near) {
            nearest.animate().translationX(nearest.width * 0.12f).setInterpolator(CycleInterpolator(3f)).setDuration(FILLING_MS).withEndAction { nearest.translationX = 0f }
            val isLate = SystemClock.uptimeMillis() - leftAt < LATE_MS && before?.let { distance(it) < near } == true
            if (hasPoured && !isLate) fall()
        }
    }

    private fun complete() {
        isFound = true
        short.translationX = 0f
        fill(short, FULL).start()
        // The colour of the win comes out of its row
        val row = IntArray(2).also(short::getLocationInWindow)[1]
        bar.translationY += row - bar.y
        after(FILLING_MS) { filled = FULL }
    }

    /** The bars that the clue, or its sign, is written over step back. */
    private fun makeRoomForTheClue() {
        val written = listOf(R.id.help, R.id.hints).map { findViewById<View>(it) }.filter { it.isVisible }.map(::place)
        for (view in bars.children) {
            view.alpha = if (written.any { Rect.intersects(it, place(view)) }) HIDDEN else 1f
        }
    }

    private fun place(view: View) = Rect().also(view::getGlobalVisibleRect)

    private companion object {
        const val COLUMNS = 20
        val ROWS = LEVELS.size / COLUMNS

        /** The rows are further apart than at the real end, for a finger to choose among them. */
        const val SPREAD = 3
        const val STUCK_AT = 56

        /** In the hard version: how full it is, how long it stays the one and trembles before it goes, how late a finger may be. */
        const val STUCK_HARD_AT = 80
        const val STAYS_MS = 4_000L
        const val TREMBLES_MS = 500L
        const val LATE_MS = 300L
        const val TREMBLING_MS = 50L
        const val TREMBLING_DP = 3
        const val CASCADE_MS = 36L
        const val FILLING_MS = 350L
        const val HICCUP_MS = 1_800L
        const val HELP_MS = 10_000L
        const val LOOK_MS = 300L
        const val NEAR_DP = 28
        const val HIDDEN = 0.12f
    }
}
