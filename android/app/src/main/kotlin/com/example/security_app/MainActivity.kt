package com.example.security_app

import android.app.ActivityManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "device.lock"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startLockTask" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            try {
                                // Ensure this app is whitelisted for LockTask
                                val dpm = getSystemService(DEVICE_POLICY_SERVICE) as DevicePolicyManager
                                val adminComponent = ComponentName(this, DeviceAdminReceiver::class.java)

                                if (dpm.isDeviceOwnerApp(packageName)) {
                                    dpm.setLockTaskPackages(adminComponent, arrayOf(packageName))
                                }

                                startLockTask()
                                result.success("LOCK_STARTED")
                            } catch (e: Exception) {
                                result.error("FAILED", "Could not start lock task", e.message)
                            }
                        } else {
                            result.error("UNSUPPORTED", "Lock task not supported", null)
                        }
                    }
                    "stopLockTask" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            try {
                                stopLockTask()
                                result.success("LOCK_STOPPED")
                            } catch (e: Exception) {
                                result.error("FAILED", "Could not stop lock task", e.message)
                            }
                        } else {
                            result.error("UNSUPPORTED", "Unlock task not supported", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
