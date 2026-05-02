package com.example.security_app

import android.content.Intent
import android.content.Context
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import android.util.Log

class MyFirebaseMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        val body = remoteMessage.notification?.body ?: remoteMessage.data["body"] ?: ""
        Log.d("FCM", "Message received: $body")

        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        if (body.contains("Device Locked for unpaid due amount")) {
            prefs.edit().putBoolean("flutter.isLocked", true).apply()
            launchFlutterApp()
        } else if (body.contains("Device Unlocked")) {
            prefs.edit().putBoolean("flutter.isLocked", false).apply()
            launchFlutterApp()
        }
    }

    private fun launchFlutterApp() {
        val intent = Intent(this, MainActivity::class.java)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        startActivity(intent)
    }
}
