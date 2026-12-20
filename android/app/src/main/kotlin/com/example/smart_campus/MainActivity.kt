package com.example.smart_campus

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val channelName = "smart_campus/reminders"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7401)
                        }
                        result.success(true)
                    }
                    "schedule" -> {
                        val id = call.argument<Int>("id") ?: 0
                        val atMillis = call.argument<Long>("atMillis") ?: 0L
                        val title = call.argument<String>("title") ?: "SmartCampus"
                        val body = call.argument<String>("body") ?: ""
                        if (atMillis <= System.currentTimeMillis()) {
                            result.success(false)
                        } else {
                            val intent = Intent(this, ReminderReceiver::class.java).apply {
                                putExtra("title", title)
                                putExtra("body", body)
                            }
                            val pending = PendingIntent.getBroadcast(this, id, intent,
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                            val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending)
                            } else {
                                alarm.set(AlarmManager.RTC_WAKEUP, atMillis, pending)
                            }
                            result.success(true)
                        }
                    }
                    "cancel" -> {
                        val id = call.argument<Int>("id") ?: 0
                        val intent = Intent(this, ReminderReceiver::class.java)
                        val pending = PendingIntent.getBroadcast(this, id, intent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                        (getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pending)
                        (getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager).cancel(id)
                        result.success(true)
                    }
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.error("bad_url", "URL is required", null)
                        } else {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
