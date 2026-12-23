package com.neurosuite.neurotrack // <-- keep your existing package name

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

class FocusTimerService : Service() {
    companion object {
        const val TIMER_CHANNEL_ID = "neuroflow_live_updates_v2"
        const val TIMER_NOTIFICATION_ID = 1001

        const val ACTION_TOGGLE_PAUSE = "com.neuroflow.ACTION_TOGGLE_PAUSE"
        const val ACTION_ADD_SPILL = "com.neuroflow.ACTION_ADD_SPILL"
        const val ACTION_FINISH_BLOCK = "com.neuroflow.ACTION_FINISH_BLOCK"
        const val ACTION_DISMISSED = "com.neuroflow.ACTION_DISMISSED"
    }

    private val handler = Handler(Looper.getMainLooper())
    private var currentTitle = "NeuroFlow Focus"
    private var currentBody = ""
    private var currentShortText = ""
    private var currentProgress = 0
    private var currentMax = 100
    private var isRunning = true
    private var isBreakMode = false
    private var endTimeMillis = 0L

    private val ticker = object : Runnable {
        override fun run() {
            if (!isRunning || endTimeMillis <= 0L) return

            val remainingMs = (endTimeMillis - System.currentTimeMillis()).coerceAtLeast(0L)
            val remainingSecs = (remainingMs / 1000L).toInt()
            val mins = (remainingSecs / 60).toString().padLeft(2, '0')
            val secs = (remainingSecs % 60).toString().padLeft(2, '0')

            currentShortText = "$mins:$secs"
            currentProgress = (currentMax - remainingSecs).coerceIn(0, currentMax.coerceAtLeast(1))

            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(TIMER_NOTIFICATION_ID, buildNotification())

            if (remainingSecs > 0) {
                handler.postDelayed(this, 1000L)
            }
        }
    }

    private fun String.padLeft(length: Int, padChar: Char): String = padStart(length, padChar)

    override fun onCreate() {
        super.onCreate()
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null) {
            stopSelf()
            return START_NOT_STICKY
        }

        currentTitle = intent.getStringExtra("title") ?: "NeuroFlow Focus"
        currentBody = intent.getStringExtra("body") ?: ""
        currentShortText = intent.getStringExtra("shortText") ?: ""
        currentProgress = intent.getIntExtra("progress", 0)
        currentMax = intent.getIntExtra("max", 100).coerceAtLeast(1)
        isRunning = intent.getBooleanExtra("isRunning", true)
        isBreakMode = intent.getBooleanExtra("isBreakMode", false)
        endTimeMillis = intent.getLongExtra("endTimeMillis", 0L)

        val fgsType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
        } else {
            0
        }

        ServiceCompat.startForeground(this, TIMER_NOTIFICATION_ID, buildNotification(), fgsType)

        handler.removeCallbacks(ticker)
        if (isRunning && endTimeMillis > System.currentTimeMillis()) {
            handler.postDelayed(ticker, 1000L)
        }

        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(ticker)
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                TIMER_CHANNEL_ID,
                "Live Focus Timer",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Android 16 Live Update for active NeuroFlow study blocks"
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun createActionPendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(action).setPackage(packageName)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(this, requestCode, intent, flags)
    }

    private fun buildNotification(): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(this, 0, it, pendingFlags)
        }

        val safeMax = currentMax.coerceAtLeast(1)
        val safeProgress = currentProgress.coerceIn(0, safeMax)
        val chipText = currentShortText.ifEmpty { currentTitle.take(7) }

        val progressStyle = NotificationCompat.ProgressStyle()
            .setProgress(safeProgress)
            .addProgressSegment(
                NotificationCompat.ProgressStyle.Segment(safeMax)
                    .setColor(
                        if (isRunning) Color.parseColor("#2DD4BF")
                        else Color.parseColor("#94A3B8")
                    )
            )

        val builder = NotificationCompat.Builder(this, TIMER_CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(currentTitle)
            .setContentText(currentBody)
            .setOngoing(isRunning)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setRequestPromotedOngoing(true)
            .setShortCriticalText(chipText)
            .setStyle(progressStyle)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setDeleteIntent(createActionPendingIntent(ACTION_DISMISSED, 104))
            .addAction(
                0,
                if (isRunning) "Pause" else "Resume",
                createActionPendingIntent(ACTION_TOGGLE_PAUSE, 101)
            )

        if (!isBreakMode) {
            builder.addAction(
                0,
                "+1 Spill",
                createActionPendingIntent(ACTION_ADD_SPILL, 102)
            )
        }

        builder.addAction(
            0,
            "Finish",
            createActionPendingIntent(ACTION_FINISH_BLOCK, 103)
        )

        if (isRunning && endTimeMillis > System.currentTimeMillis()) {
            builder
                .setWhen(endTimeMillis)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
        } else {
            builder
                .setShowWhen(false)
                .setUsesChronometer(false)
        }

        if (contentIntent != null) {
            builder.setContentIntent(contentIntent)
        }

        return builder.build()
    }
}