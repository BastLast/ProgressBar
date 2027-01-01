package com.bastlast.progressbar

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.res.Resources
import android.view.ContextThemeWrapper
import android.view.accessibility.AccessibilityManager
import androidx.core.content.getSystemService

/**
 * All that is settled by hand in the HARDCORE mode, but for its colours, which are in embers.xml: nothing of them is
 * written anywhere else. The fuse and the numbers of each level are in the level. The same on iPhone: Hardcore.swift.
 */
object Hardcore {
    // The rules

    /** Before the fuse is lit. Nothing counts as a fall until then: it takes that long to see the trap. */
    const val GRACE_MS = 1_500L

    /** How long a level lasts, unless it says otherwise, once the fuse is lit. */
    const val FUSE_SECONDS = 30

    /** How many times longer fuses are for who hears the screen, or plays with a switch. */
    const val PATIENT = 2

    /** From a fall to the next try. */
    const val REST_MS = 600L

    /** Falls after which a level may be passed over. It never costs more than that, passed over or won later. */
    const val CAP = 10

    /** What a level costs when the phone cannot play it, or when what it needs is not at hand. */
    const val MISSING = 3

    /** How long before such a level may be passed over. */
    const val MISSING_AFTER_MS = 15_000L

    // The ranking

    /** What the Play Console calls it: whole numbers with three decimals, the lowest first. Empty, there is no ranking. */
    const val RANKING = ""

    /** Twelve falls in 95 minutes are 12095: the minutes, never more than that, only tell equals apart. */
    fun score(falls: Int, time: Long): Long = falls * 1_000L + (time / 60_000).coerceAtMost(999)

    /** No climb is shorter than that, whoever plays: it is not sent. */
    const val SOONEST_MS = 20 * 60_000L

    // The achievements: what their texts say of them is in store/succes/hardcore

    /** How many of the first levels have to be behind, once then twice. */
    const val WARM = 25
    const val WHITE_HOT = 75

    /** Levels won in a row without a fall. */
    const val SPOTLESS = 10

    /** Falls on a level, then won all the same. */
    const val TENTH_ROUND = 9

    /** A whole climb with fewer falls than that. */
    const val MASTERLY = 50

    /** What is left of the fuse when a level is won, at most. */
    const val CLOSE_MS = 1_000L

    // What it sounds like

    /** The notes of the bar, a fifth lower than in the game, in semitones. */
    private const val LOWER = -7

    /** The fall is the noise of a mistake, lower too, and cut short. */
    private const val FALL_LOWER = -5
    const val FALL_LASTS_MS = 350L

    val lower get() = Scale.higher(LOWER)
    val fallLower get() = Scale.higher(FALL_LOWER)

    // The colours

    private val EMBERS = listOf(R.style.Embers_First, R.style.Embers_Second, R.style.Embers_Third, R.style.Embers_White)

    /** Another heat every so many levels. */
    const val HEAT_LEVELS = 25

    /** From 0 to 3, for a level by its place from 1. */
    fun heat(place: Int): Int = ((place - 1) / HEAT_LEVELS).coerceIn(EMBERS.indices)

    /** Whatever the look, the ground is black. */
    fun dress(theme: Resources.Theme, look: Look, place: Int) {
        theme.applyStyle(R.style.Embers, true)
        theme.applyStyle(if (look == Look.MONO) R.style.Embers_Bone else EMBERS[heat(place)], true)
    }

    /** What is painted as a level of this place, on a screen that is not. */
    fun painted(context: Context, place: Int): Context = ContextThemeWrapper(context, R.style.Game).also { dress(it.theme, Look.of(context), place) }

    /** Who hears the screen, or plays with a switch. */
    fun isPatient(context: Context): Boolean = context.getSystemService<AccessibilityManager>()?.run {
        isTouchExplorationEnabled || getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK).any { "switchaccess" in it.id.orEmpty().lowercase() }
    } == true
}
