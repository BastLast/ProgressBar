package com.bastlast.progressbar.levels

/** Swipe to the right: the ball rolls, and comes back for the next one. */
class RollingBall : SwipeLevel() {
    override fun swiped(toTheRight: Boolean) {
        if (!toTheRight) {
            fail()
            return
        }
        filled += 20
        ball.animate().translationX(travel).setDuration(ROLL_MS).withEndAction {
            ball.animate().translationX(0f).duration = ROLL_MS
        }
    }
}
