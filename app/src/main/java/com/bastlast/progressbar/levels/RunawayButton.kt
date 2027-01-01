package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

/**
 * Catch the button, which runs away at each press while the bar leaks: it has legs, jumps from ledge to ledge, and sweats
 * more and more.
 *
 * HARDCORE: it is smaller, and does not wait to be touched any more. It looks where it goes first.
 */
class RunawayButton : Level(R.layout.one_button) {
    private val scene: Scene by lazy { Scene(this, R.string.scene9, behind = true, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    private val button: View by lazy { findViewById(R.id.button) }
    override val fuse = 25

    /** The ledge it is on, the one before, the one it will go to, and how far on its way it is. */
    private var ledge = 2
    private var from = 2
    private var next = 0
    private var way = 1f

    /** Seconds it has been there, and since it left. */
    private var stayed = 0f
    private var landed = 0f
    private var run = 0f
    private val size get() = hard(1f, 0.8f)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        // What a key does when it is pressed would give it its own size back
        if (isHard) button.stateListAnimator = null
        button.scaleX = size
        button.scaleY = size
        every(hard(150L, 110L)) { filled -= 1 }
    }

    override fun press(view: View) {
        filled += hard(12, 11)
        if (filled < FULL) escape()
    }

    private fun escape() {
        from = ledge
        ledge = next
        next = (ledge + 1 + Random.nextInt(LEDGES.size - 1)) % LEDGES.size
        way = 0f
        stayed = 0f
    }

    private fun x(one: Int) = LEDGES[one].first * (scene.reach - 54)
    private fun y(one: Int) = LEDGES[one].second - 49 * size
    private val eased get() = way * way * (3 - 2 * way)
    private val nowX get() = x(from) + (x(ledge) - x(from)) * eased
    private val nowY get() = y(from) + (y(ledge) - y(from)) * eased - JUMP * sin(way * PI.toFloat())

    private fun step(seconds: Float) {
        way = (way + seconds / ESCAPE_SECONDS).coerceAtMost(1f)
        landed = if (way < 1) 0f else landed + seconds
        stayed += seconds
        run = if (way < 1 || filled == FULL) 0f else run + seconds * 16
        if (isHard && filled < FULL && stayed > STAYS) escape()
        scene.put(button, nowX, nowY)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val isOff = isHard && stayed > STAYS - LOOKS && filled < FULL
        for (one in LEDGES.indices) ledge(x(one), LEDGES[one].second, 62f, if (one == ledge && landed > 0) 1 - landed.coerceAtMost(0.25f) * 4 else 0f, if (isOff && one == next) 1f else 0f)
        if (from != ledge) dust(x(from), LEDGES[from].second, stayed)
        // It looks at the finger that comes, or where it is about to go
        val goalX = if (way < 1) x(ledge) - x(from) else if (isOff) x(next) - x(ledge) else 0f
        val isFinished = filled == FULL
        buddy(nowX, nowY, size, (goalX / 90).coerceIn(-1f, 1f), if (goalX == 0f) 0.5f else -0.2f, if (isFinished) 1f else 0f, if (isFinished) 0f else run, if (way < 1) 1f else 0f, filled / 100f)
    }

    private companion object {
        /** In parts of half of the bar, and how high: none is under the number, nor over another. */
        val LEDGES = listOf(-1f to 122f, -0.5f to 174f, 0f to 126f, 0.5f to 176f, 1f to 120f)
        const val ESCAPE_SECONDS = 0.18f
        const val JUMP = 26f

        /** How long it stays in the HARDCORE mode, and how long before it leaves it looks away. */
        const val STAYS = 0.95f
        const val LOOKS = 0.35f
    }
}
