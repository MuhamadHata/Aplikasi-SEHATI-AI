package com.sehati.ai

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.sehati.ai.stepnotif.StepCounterForegroundService
import com.sehati.ai.stepnotif.StepNotificationHelper

/**
 * Boot Completed Receiver
 * Starts BootService after device boot if pedometer tracking was enabled.
 */
class BootCompletedReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED ||
            intent?.action == "android.intent.action.QUICKBOOT_POWERON" ||
            intent?.action == "android.intent.action.MY_PACKAGE_REPLACED") {

            context?.let { ctx ->
                // Selalu tampilkan ulang notifikasi langkah persisten & layanan sensor jika aktif
                if (StepNotificationHelper.isEnabled(ctx)) {
                    StepNotificationHelper.ensureVisible(ctx)
                    StepCounterForegroundService.startIfPermitted(ctx)
                }

                val prefs = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val isEnabled = prefs.getBoolean("flutter.bg_pedo_auto_start", false) ||
                    prefs.getBoolean("flutter.bg_pedo_enabled", false) ||
                    StepNotificationHelper.isEnabled(ctx)
                if (!isEnabled) {
                    Log.d(TAG, "Boot completed, pedometer auto-start disabled; skipping BootService")
                    return
                }

                Log.d(TAG, "Boot completed, starting BootService...")
                try {
                    val serviceIntent = Intent(ctx, BootService::class.java)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        ctx.startForegroundService(serviceIntent)
                    } else {
                        ctx.startService(serviceIntent)
                    }
                } catch (e: Exception) {
                    Log.w(TAG, "Unable to start BootService after boot: ${e.message}")
                }
            }
        }
    }

    companion object {
        private const val TAG = "BootCompletedReceiver"
    }
}

/**
 * Battery Optimization Receiver - monitors power state changes.
 */
class BatteryOptimizationReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context?, intent: Intent?) {
        when (intent?.action) {
            Intent.ACTION_POWER_CONNECTED -> {
                Log.d(TAG, "Power connected")
            }
            Intent.ACTION_POWER_DISCONNECTED -> {
                Log.d(TAG, "Power disconnected")
            }
        }
    }

    companion object {
        private const val TAG = "BatteryOptReceiver"
    }
}
