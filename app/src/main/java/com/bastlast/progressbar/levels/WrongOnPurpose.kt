package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.random.Random

/**
 * For once, plus takes away: only the minus, dealt to one side or the other after each press, fills the bar.
 * It is the road of a mule, which does the contrary of what it is told; a farmer shows it what the keys say.
 *
 * HARDCORE: the farmer changes his mind: the signs are dealt again all the time, pressed or not; and a plus is a fall.
 */
class WrongOnPurpose : Level(R.layout.two_buttons) {
    private val scene: Scene by lazy { Scene(this, R.string.scene73, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private val keys by lazy { listOf<Button>(findViewById(R.id.left), findViewById(R.id.right)) }

    /** Which button is the minus, and for how many deals in a row: pressing one side only leads nowhere. */
    private var minus = 1
    private var alike = 1

    /** In the hard version: when they were dealt, and where the minus was just before; the keys rest a little after a press. */
    private var dealtAt = 0L
    private var minusBefore = 1
    private var restsUntil = 0L

    /** Milliseconds, which wait for a phone that lags, as the fuse does. */
    private var clock = 0L
    private var tickedAt = 0L

    /** How full the road is seen to be, how far the mule walked, and how fast, below 0 when it goes back. */
    private var full = 0.5f
    private var walked = 0f
    private var pace = 0f

    /** What is left of a shake of its head, of its temper, of the turn of the signs, of the voice of the farmer and of the jump of his hat. */
    private var no = 0f
    private var cross = 0f
    private var turned = 0f
    private var shout = 0f
    private var hop = 0f

    /** The last order, how far it is on its way, and from which key. */
    private var order = 1f
    private var isOrderMinus = false
    private var orderFrom = 0f

    @VisibleForTesting
    internal val right get() = keys[minus]
    override val fuse = 25

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = UNSET
            verticalBias = 0.08f
        }
        number.textSize = 76f
        scene
        filled = FULL / 2
        // All is in the sign: it is to be read at a glance
        keys.forEach { it.textSize = 34f }
        write()
        if (isHard) every(FRAME_MS) {
            val now = SystemClock.uptimeMillis()
            clock += (now - tickedAt).coerceAtMost(LONGEST_MS)
            tickedAt = now
            if (clock - dealtAt > DEALS_MS) deal()
            keys.forEach { it.alpha = if (clock < restsUntil) 0.35f else 1f }
        }
    }

    override fun press(view: View) {
        if (isHard && clock < restsUntil) return
        val index = keys.indexOf(view)
        orderFrom = (scene.reach - scene.dp(52)) * if (index == 0) -1 else 1
        isOrderMinus = index == minus
        order = 0f
        no = 1f
        shout = 1f
        // Under the finger as it came down, the sign may have only just changed
        if (index == minus || isHard && index == minusBefore && clock - dealtAt < LATE_MS) {
            tremble()
            filled += GAIN
        } else {
            filled -= LOSS
            hop = 1f
            if (!isHard) play(Sound.BRAY)
            fall()
        }
        restsUntil = clock + REST_MS
        deal()
    }

    /** The middle of the keys. */
    private val low get() = scene.edges.bottom / 2 + 4

    /** Its middle: its nose is where it wants to go once the road is full. */
    private val muleAt get() = -scene.reach + 70 + full * (scene.reach * 2 - 180)

    /** He hesitates just before he changes his mind. */
    private val shaky get() = if (isHard) ((clock - dealtAt).toFloat() / DEALS_MS - 0.65f).coerceIn(0f, 0.35f) * 2.8f else 0f

    /** It does not like to be touched; he is surprised. */
    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        if (abs(finger.x - muleAt) < 80 && finger.y > -140 && finger.y < 20) {
            cross = 1f
            play(Sound.BRAY)
        } else if (abs(finger.x) < 110 && finger.y > low - 70) {
            hop = 1f
        }
    }

    private fun step(seconds: Float) {
        val before = muleAt
        full = full.towards(filled / 100f, 5f, seconds)
        val moved = muleAt - before
        walked += moved
        pace = pace.towards((moved / max(seconds, 0.001f) / 90).coerceIn(-1f, 1f), 14f, seconds)
        no = max(0f, no - seconds * 1.6f)
        cross = max(0f, cross - seconds * 1.4f)
        turned = max(0f, turned - seconds * 4.5f)
        shout = max(0f, shout - seconds * 2.2f)
        hop = max(0f, hop - seconds * 1.8f)
        order = min(1f, order + seconds * 4)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val reach = scene.reach
        val head = low - 12
        countryside(scene.edges.right + 4, reach, scene.edges.bottom)
        at(0f, head) { farmer(scene.edges.bottom - head + 4, minus == 0, turned, shaky, shout, hop, isHard) }
        wings(reach * 0.5f)
        muleDust(muleAt, max(0f, -pace))
        mule(muleAt, walked, pace, no, cross, filled == FULL)
        if (order < 1) order(orderFrom + (muleAt + 48 - orderFrom) * order, low - 40 + (-122 - low + 40) * order, isOrderMinus, 1 - 0.5f * order)
    }

    private fun deal() {
        dealtAt = clock
        minusBefore = minus
        val next = if (alike == 2) 1 - minus else Random.nextInt(2)
        alike = if (next == minus) alike + 1 else 1
        minus = next
        turned = 1f
        write()
    }

    private fun write() = keys.forEachIndexed { index, key -> if (index == minus) key.text = MINUS else key.setText(R.string.plus) }

    private companion object {
        const val GAIN = 10
        const val LOSS = 25
        const val DEALS_MS = 1_100L
        const val LATE_MS = 250L
        const val REST_MS = 350L
        const val LONGEST_MS = 50L
        const val MINUS = "\u2212"
    }
}
