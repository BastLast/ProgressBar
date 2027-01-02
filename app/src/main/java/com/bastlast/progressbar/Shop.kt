package com.bastlast.progressbar

import android.content.Context
import android.view.View

/**
 * What the shop a game comes from adds to it. Each variant of the game has its own, the object `TheShop` of its folder,
 * along with the pieces of layout and the texts it needs: where the achievements are kept, a ranking, stars.
 */
interface Shop {
    /** Its name, as it is told to who would like the game too. */
    val name: String

    /** Its logo, or 0. */
    val logo: Int get() = 0

    /** A screen is in front, or has just changed. */
    fun show(screen: Screen) = Unit

    /** Something was achieved in the middle of a screen, or is one step closer. */
    fun count(screen: Screen) = Unit

    /** Whether there is something to tell the player, which [offer] tells once, in a box of the screen. */
    fun hasAnOffer(context: Context): Boolean = false

    fun offer(screen: Screen, box: View) = Unit

    /** Every bar of the last screen is full. */
    fun finish(end: TheEnd) = Unit
}
