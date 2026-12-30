package com.bastlast.progressbar

import android.content.Context
import android.view.View

/**
 * What the shop a game comes from adds to it. Each variant of the game has its own, the object `TheShop` of its folder,
 * along with the pieces of layout and the texts it needs; by default, nothing.
 */
interface Shop {
    /** A screen is in front, or has just changed. */
    fun show(screen: Screen) = Unit

    /** Whether there is something to tell the player, which [offer] tells once, in a box of the screen. */
    fun hasAnOffer(context: Context): Boolean = false

    fun offer(screen: Screen, box: View) = Unit

    /** Every bar of the last screen is full. */
    fun finish(end: TheEnd) = Unit
}
