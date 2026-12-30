package com.bastlast.progressbar.levels

import android.os.Bundle
import android.widget.EditText
import androidx.core.widget.doAfterTextChanged
import com.bastlast.progressbar.R

/** Copy the piece of bar and paste it in the frame, with the menu of the phone, until it is long enough. */
class CopyPaste : Level(R.layout.copy_paste) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val piece = getString(R.string.piece)
        findViewById<EditText>(R.id.frame).apply {
            // The keyboard would cover the level, and has nothing to do here
            showSoftInputOnFocus = false
            doAfterTextChanged { text -> filled = text.toString().count { it == piece[0] } * FULL / (PIECES * piece.length) }
        }
    }

    private companion object {
        const val PIECES = 4
    }
}
