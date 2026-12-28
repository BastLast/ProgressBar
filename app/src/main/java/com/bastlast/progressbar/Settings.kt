package com.bastlast.progressbar

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.TextView

/** Where the player chooses how the game looks: each look is shown as a small level painted with it. */
class Settings : Screen(R.layout.activity_settings) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val looks = findViewById<ViewGroup>(R.id.looks)
        Look.entries.forEachIndexed { index, choice ->
            layoutInflater.inflate(R.layout.look_choice, looks)
            looks.getChildAt(index).apply {
                choice.inflater(this@Settings, PREVIEWED).inflate(R.layout.look_preview, findViewById(R.id.preview))
                findViewById<TextView>(R.id.name).setText(choice.label)
                isSelected = choice == look
                setOnClickListener { choose(choice) }
            }
        }
    }

    private fun choose(choice: Look) {
        if (choice != look) {
            Look.choose(this, choice)
            recreate()
        }
    }

    fun leave(view: View) {
        finish()
    }

    private companion object {
        /** The level whose colour the previews wear, which is not that of this screen. */
        const val PREVIEWED = 36
    }
}
