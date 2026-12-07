package com.sehati.ai

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.sehati.ai.stepnotif.StepCounterForegroundService
import com.sehati.ai.stepnotif.StepNotificationHelper

/**
 * Boot Service
 * Starts the background step tracking service after boot completion.
 */
class BootService : Service() {

    companion object {
        private const val TAG = "BootService"
        private const val CHANNEL_ID = "boot_service_channel"
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val KEY_PEDOMETER_ENABLED = "flutter.bg_pedo_auto_start"
        private const val KEY_PEDOMETER_ENABLED_ALT = "flutter.bg_pedo_enabled"
        private const val NOTIFICATION_ID = 9999
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "Boot service started")

        try {
            val notification = createNotification()
            startForeground(NOTIFICATION_ID, notification)
        } catch (e: Exception) {
            Log.w(TAG, "startForeground not allowed on boot: ${e.message}")
            stopSelf()
            return START_NOT_STICKY
        }

        // Check if pedometer was enabled (dukung DataStore via StepNotificationHelper maupun legacy prefs)
        val prefs: SharedPreferences = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isEnabled = prefs.getBoolean(KEY_PEDOMETER_ENABLED, false) ||
                        prefs.getBoolean(KEY_PEDOMETER_ENABLED_ALT, false) ||
                        StepNotificationHelper.isEnabled(this)

        if (isEnabled && StepNotificationHelper.hasActivityRecognitionPermission(this)) {
            StepCounterForegroundService.startIfPermitted(this)
        }

        if (isEnabled && hasRequiredBackgroundPermissions()) {
            Log.d(TAG, "Pedometer auto-start is enabled, starting background service...")
            try {
                val serviceIntent = Intent(this, Class.forName("id.flutter.flutter_background_service.BackgroundService"))
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    startForegroundService(serviceIntent)
                } else {
                    startService(serviceIntent)
                }
            } catch (e: Exception) {
                Log.w(TAG, "Background service cannot start directly on boot (Android FGS restriction): ${e.message}")
            }
        } else {
            Log.d(TAG, "Pedometer auto-start disabled or missing runtime permissions")
        }

        stopSelf()
        return START_NOT_STICKY
    }

    private fun hasRequiredBackgroundPermissions(): Boolean {
        val activityGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACTIVITY_RECOGNITION) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        val locationGranted =
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
        return activityGranted && locationGranted
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Boot Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply { description = "Service for initializing background step tracking" }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("SEHATI-AI")
            .setContentText("Menginisialisasi layanan langkah...")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(false)
            .build()
    }
}
