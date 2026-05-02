package com.example.security_app

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Bundle
import android.view.WindowManager
import android.widget.TextView

class LockActivity : Activity() {

    companion object {
        const val LOCK_MESSAGE = "Device Locked by Admin. Contact Admin."
        const val ACTION_UNLOCK = "com.example.security_app.ACTION_UNLOCK"
    }

    // BroadcastReceiver to listen for unlock action
    private val unlockReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            finish() // Close lock screen
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Make activity fullscreen and show over lock screen
        window.setFlags(
            WindowManager.LayoutParams.FLAG_FULLSCREEN or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            WindowManager.LayoutParams.FLAG_FULLSCREEN or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )

        // Simple TextView showing lock message
        val tv = TextView(this)
        tv.text = LOCK_MESSAGE
        tv.textSize = 22f
        tv.setPadding(50, 50, 50, 50)
        setContentView(tv)
    }

    override fun onStart() {
        super.onStart()
        // Register unlock broadcast
        registerReceiver(unlockReceiver, IntentFilter(ACTION_UNLOCK))
    }

    override fun onStop() {
        super.onStop()
        // Unregister receiver to prevent memory leaks
        unregisterReceiver(unlockReceiver)
    }

    // Prevent back button press
    override fun onBackPressed() {}
}
