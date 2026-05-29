package com.flutter_med_reminder.android

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import com.gdelataillade.alarm.api.AlarmApiImpl

class MedicineRingingService : Service() {
    companion object {
        private const val CHANNEL_ID = "medicine_native_ringing"
        private const val NOTIFICATION_ID = 62001
        const val ACTION_TAKEN = "com.flutter_med_reminder.ACTION_MEDICINE_TAKEN"
    }

    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null) {
            stopSelf()
            return START_NOT_STICKY
        }

        val scheduleId = intent.getIntExtra("schedule_id", -1)
        if (scheduleId <= 0) {
            stopSelf()
            return START_NOT_STICKY
        }

        MedicineNativeAlarmStore.setRingingScheduleId(this, scheduleId)

        val title = intent.getStringExtra("title") ?: "服药提醒"
        val body = intent.getStringExtra("body") ?: ""

        acquireWakeLock()
        createChannel()
        startForeground(NOTIFICATION_ID, buildNotification(scheduleId, title, body))
        startRingtone()

        // 同步停止 alarm 插件侧响铃，避免双音轨。
        try {
            AlarmApiImpl(applicationContext).stopAlarm(scheduleId.toLong()) {}
        } catch (_: Exception) {
            // ignore
        }

        return START_STICKY
    }

    override fun onDestroy() {
        stopRingtone()
        releaseWakeLock()
        super.onDestroy()
    }

    private fun acquireWakeLock() {
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        @Suppress("DEPRECATION")
        val lock = powerManager.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                PowerManager.ACQUIRE_CAUSES_WAKEUP or
                PowerManager.ON_AFTER_RELEASE,
            "med_reminder:native_ring",
        )
        lock.acquire(10 * 60 * 1000L)
        wakeLock = lock
    }

    private fun releaseWakeLock() {
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        wakeLock = null
    }

    private fun startRingtone() {
        stopRingtone()
        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        mediaPlayer = MediaPlayer().apply {
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            setDataSource(this@MedicineRingingService, uri)
            isLooping = true
            prepare()
            start()
        }
    }

    private fun stopRingtone() {
        mediaPlayer?.let {
            try {
                if (it.isPlaying) it.stop()
            } catch (_: Exception) {
                // ignore
            }
            it.release()
        }
        mediaPlayer = null
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "服药闹钟",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "到点服药闹钟"
            setSound(null, null)
        }
        val manager = getSystemService(NotificationManager::class.java)
        manager?.createNotificationChannel(channel)
    }

    private fun buildNotification(scheduleId: Int, title: String, body: String): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            putExtra("schedule_id", scheduleId)
            putExtra("alarm_action", "open")
        }
        val contentPending = PendingIntent.getActivity(
            this,
            scheduleId,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val takenIntent = Intent(this, MedicineTakeActionReceiver::class.java).apply {
            action = ACTION_TAKEN
            putExtra("schedule_id", scheduleId)
        }
        val takenPending = PendingIntent.getBroadcast(
            this,
            scheduleId + 200_000,
            takenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val icon = applicationInfo.icon
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(contentPending)
            .setFullScreenIntent(contentPending, true)
            .addAction(0, "已服用", takenPending)
            .build()
    }
}
