package com.bastlast.progressbar.workshop

import com.bastlast.progressbar.levels.Crayon
import kotlin.math.sin

/**
 * The characters of the workshop, the same as on the iPhone (ActorDrawing.swift). Each is drawn around (0, 0), in the
 * square from -50 to 50, facing right. [mood] is calm, happy, surprised or asleep, and began [since] seconds ago; [walk]
 * is how far it has walked, and the gaze where it looks, from -1 to 1.
 */
internal fun Crayon.actor(name: String, mood: String, since: Float, walk: Float, gazeX: Float, gazeY: Float) {
    line(-14f, 30f, -14 + sin(walk / 6) * 10, 46f, ink, 7f)
    line(14f, 30f, 14 - sin(walk / 6) * 10, 46f, ink, 7f)
    disc(0f, 0f, 38f, ink)
    for (eye in listOf(-4f, 20f)) {
        if (mood == "asleep") line(eye - 6, -6f, eye + 6, -6f, ground, 4f) else disc(eye + gazeX * 4, -6 + gazeY * 4, if (mood == "surprised") 9f else 5f, ground)
    }
    if (mood == "happy") arc(8f, 6f, 12f, 20f, 140f, ground, 4f)
    write(name.take(2), 0f, 22f, 14f, fill)
}
