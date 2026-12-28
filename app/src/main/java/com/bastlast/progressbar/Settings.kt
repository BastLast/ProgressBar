package com.bastlast.progressbar

import android.content.Intent
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.view.animation.CycleInterpolator
import android.widget.EditText
import android.widget.TextView
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.annotation.StringRes
import androidx.appcompat.widget.SwitchCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isInvisible
import androidx.core.view.isVisible

/** Where the player chooses how the game looks: each look is shown as a small level painted with it. */
class Settings : Screen(R.layout.activity_settings) {
    private val list = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {}

    /** Google is being asked: the switch waits where the player put it. */
    private var connecting = false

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

    override fun onResume() {
        super.onResume()
        countTokens()
        showAchievements()
        findViewById<EditText>(R.id.code).setOnEditorActionListener { field, _, _ ->
            when (Tokens.enter(this, field.text.toString())) {
                Tokens.Answer.GOOD -> {
                    countTokens()
                    Achievements.send(this)
                    answer(field, R.string.code_good)
                }
                Tokens.Answer.ALREADY_USED -> answer(field, R.string.code_used)
                Tokens.Answer.WRONG -> field.animate().translationX(SHAKE_PX).setInterpolator(CycleInterpolator(3f)).setDuration(SHAKE_MS)
                    .withEndAction { field.translationX = 0f }
            }
            true
        }
    }

    private fun countTokens() {
        findViewById<TextView>(R.id.tokens).text = getString(R.string.tokens, Tokens.left(this))
    }

    private fun showAchievements() {
        val isOn = Achievements.isOn(this)
        findViewById<SwitchCompat>(R.id.play_games).apply {
            isInvisible = !Achievements.canBeOn(this@Settings)
            isChecked = isOn || connecting
        }
        findViewById<View>(R.id.achievements).isVisible = isOn
    }

    fun switchAchievements(view: View) {
        if (!(view as SwitchCompat).isChecked) {
            connecting = false
            Achievements.turnOff(this)
            showAchievements()
            return
        }
        connecting = true
        Achievements.turnOn(this) { connected -> connected(connected) }
    }

    fun listAchievements(view: View) = Achievements.list(this) { screen: Intent? ->
        if (screen == null) connected(false) else list.launch(screen)
    }

    private fun connected(isConnected: Boolean) {
        connecting = false
        if (isDestroyed) {
            return
        }
        showAchievements()
        if (!isConnected) {
            Toast.makeText(this, R.string.play_games_silent, Toast.LENGTH_SHORT).show()
        }
    }

    private fun answer(field: TextView, @StringRes text: Int) {
        field.text = ""
        field.setHint(text)
        field.clearFocus()
        WindowCompat.getInsetsController(window, field).hide(WindowInsetsCompat.Type.ime())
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
        const val SHAKE_PX = 24f
        const val SHAKE_MS = 280L
    }
}
