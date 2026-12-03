package com.eevee.android

import android.content.Intent
import android.os.Bundle
import android.widget.Button
import androidx.appcompat.app.AppCompatActivity
import com.eevee.android.ui.SettingsActivity

class MainActivity : AppCompatActivity() {
    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        setContentView(R.layout.activity_main)
        findViewById<Button>(R.id.open).setOnClickListener {
            startActivity(Intent(this, SettingsActivity::class.java))
        }
    }
}
