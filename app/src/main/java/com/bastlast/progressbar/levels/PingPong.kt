package com.bastlast.progressbar.levels

/** Send the ball from one end to the other: right, then left, and so on. */
class PingPong : SwipeLevel() {
    private var onTheLeft = true

    override fun swiped(toTheRight: Boolean) {
        if (toTheRight != onTheLeft) {
            fail()
            return
        }
        onTheLeft = !onTheLeft
        ball.animate().translationX(if (onTheLeft) 0f else travel).duration = ROLL_MS
        filled += 17
    }
}
