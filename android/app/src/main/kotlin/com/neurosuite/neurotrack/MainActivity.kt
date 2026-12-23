package com.neurosuite.neurotrack // <-- keep your existing package name

import android.Manifest
import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.neuroflow/focus_shield"
    private val REQ_POST_NOTIFICATIONS = 2001

    private var methodChannel: MethodChannel? = null
    private var receiverRegistered = false

    private val notificationActionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            val actionName = when (intent?.action) {
                FocusTimerService.ACTION_TOGGLE_PAUSE -> "toggle_pause"
                FocusTimerService.ACTION_ADD_SPILL -> "add_spill"
                FocusTimerService.ACTION_FINISH_BLOCK -> "finish"
                FocusTimerService.ACTION_DISMISSED -> "dismissed"
                else -> return
            }
            runOnUiThread {
                methodChannel?.invokeMethod("onNotificationAction", actionName)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerNotificationActionReceiver()

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceManufacturer" -> {
                    result.success(Build.MANUFACTURER ?: "")
                }
                "getSystemAccentColors" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        val c = { resId: Int -> ContextCompat.getColor(this, resId) }
                        val map = mapOf(
                            // Legacy seed keys (used by Samsung One UI & fallback)
                            "accentSeed" to c(android.R.color.system_accent1_500),
                            "accentStrong" to c(android.R.color.system_accent1_600),
                            "accentButton" to c(android.R.color.system_accent1_300),
                            "accentLight" to c(android.R.color.system_accent1_100),
                            "accentSecondary" to c(android.R.color.system_accent2_200),
                            "accentTertiary" to c(android.R.color.system_accent3_200),

                            // Exact Material 3 Light semantic roles (API 34+)
                            "primaryLight" to c(android.R.color.system_primary_light),
                            "onPrimaryLight" to c(android.R.color.system_on_primary_light),
                            "primaryContainerLight" to c(android.R.color.system_primary_container_light),
                            "onPrimaryContainerLight" to c(android.R.color.system_on_primary_container_light),
                            "secondaryContainerLight" to c(android.R.color.system_secondary_container_light),
                            "onSecondaryContainerLight" to c(android.R.color.system_on_secondary_container_light),
                            "tertiaryLight" to c(android.R.color.system_tertiary_light),
                            "tertiaryContainerLight" to c(android.R.color.system_tertiary_container_light),
                            "onTertiaryContainerLight" to c(android.R.color.system_on_tertiary_container_light),
                            "surfaceLight" to c(android.R.color.system_surface_light),
                            "surfaceContainerLowestLight" to c(android.R.color.system_surface_container_lowest_light),
                            "surfaceContainerLowLight" to c(android.R.color.system_surface_container_low_light),
                            "surfaceContainerLight" to c(android.R.color.system_surface_container_light),
                            "surfaceContainerHighLight" to c(android.R.color.system_surface_container_high_light),
                            "onSurfaceLight" to c(android.R.color.system_on_surface_light),
                            "onSurfaceVariantLight" to c(android.R.color.system_on_surface_variant_light),
                            "outlineVariantLight" to c(android.R.color.system_outline_variant_light),

                            // Exact Material 3 Dark semantic roles (API 34+)
                            "primaryDark" to c(android.R.color.system_primary_dark),
                            "onPrimaryDark" to c(android.R.color.system_on_primary_dark),
                            "primaryContainerDark" to c(android.R.color.system_primary_container_dark),
                            "onPrimaryContainerDark" to c(android.R.color.system_on_primary_container_dark),
                            "secondaryContainerDark" to c(android.R.color.system_secondary_container_dark),
                            "onSecondaryContainerDark" to c(android.R.color.system_on_secondary_container_dark),
                            "tertiaryDark" to c(android.R.color.system_tertiary_dark),
                            "tertiaryContainerDark" to c(android.R.color.system_tertiary_container_dark),
                            "onTertiaryContainerDark" to c(android.R.color.system_on_tertiary_container_dark),
                            "surfaceDark" to c(android.R.color.system_surface_dark),
                            "surfaceContainerLowestDark" to c(android.R.color.system_surface_container_lowest_dark),
                            "surfaceContainerLowDark" to c(android.R.color.system_surface_container_low_dark),
                            "surfaceContainerDark" to c(android.R.color.system_surface_container_dark),
                            "surfaceContainerHighDark" to c(android.R.color.system_surface_container_high_dark),
                            "onSurfaceDark" to c(android.R.color.system_on_surface_dark),
                            "onSurfaceVariantDark" to c(android.R.color.system_on_surface_variant_dark),
                            "outlineVariantDark" to c(android.R.color.system_outline_variant_dark)
                        )
                        result.success(map)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        val map = mapOf(
                            "accentSeed" to ContextCompat.getColor(this, android.R.color.system_accent1_500),
                            "accentStrong" to ContextCompat.getColor(this, android.R.color.system_accent1_600),
                            "accentButton" to ContextCompat.getColor(this, android.R.color.system_accent1_300),
                            "accentLight" to ContextCompat.getColor(this, android.R.color.system_accent1_100),
                            "accentSecondary" to ContextCompat.getColor(this, android.R.color.system_accent2_200),
                            "accentTertiary" to ContextCompat.getColor(this, android.R.color.system_accent3_200)
                        )
                        result.success(map)
                    } else {
                        result.success(null)
                    }
                }
                "hasUsagePermission" -> result.success(hasUsageStatsPermission())
                "requestUsagePermission" -> {
                    startActivity(
                        Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    )
                    result.success(null)
                }
                "hasNotificationPermission" -> {
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    val promotedOk = if (Build.VERSION.SDK_INT >= 36) {
                        nm.canPostPromotedNotifications()
                    } else {
                        true
                    }
                    result.success(hasNotificationPermission() && promotedOk)
                }
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !hasNotificationPermission()) {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQ_POST_NOTIFICATIONS
                        )
                    } else if (Build.VERSION.SDK_INT >= 36) {
                        try {
                            val promoIntent = Intent("android.settings.APP_NOTIFICATION_PROMOTION_SETTINGS").apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(promoIntent)
                        } catch (_: Exception) {
                            val fallback = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(fallback)
                        }
                    }
                    result.success(null)
                }
                "updateTimerNotification" -> {
                    if (hasNotificationPermission()) {
                        val serviceIntent = Intent(this, FocusTimerService::class.java).apply {
                            putExtra("title", call.argument<String>("title") ?: "NeuroFlow Focus")
                            putExtra("body", call.argument<String>("body") ?: "")
                            putExtra("shortText", call.argument<String>("shortText") ?: "")
                            putExtra("progress", call.argument<Int>("progress") ?: 0)
                            putExtra("max", call.argument<Int>("max") ?: 100)
                            putExtra("isRunning", call.argument<Boolean>("isRunning") ?: true)
                            putExtra("isBreakMode", call.argument<Boolean>("isBreakMode") ?: false)
                            putExtra("endTimeMillis", (call.argument<Number>("endTimeMillis")?.toLong()) ?: 0L)
                        }
                        ContextCompat.startForegroundService(this, serviceIntent)
                    }
                    result.success(null)
                }
                "cancelTimerNotification" -> {
                    stopService(Intent(this, FocusTimerService::class.java))
                    result.success(null)
                }
                "getForegroundApp" -> {
                    result.success(if (hasUsageStatsPermission()) getForegroundAppLabel() else "")
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "neurotrack/updater")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPrimaryAbi" -> {
                        val abi = Build.SUPPORTED_ABIS.firstOrNull() ?: "arm64-v8a"
                        result.success(abi)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrEmpty()) {
                            result.error("NO_PATH", "APK path missing", null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            val settingsIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(settingsIntent)
                            result.success("permission_required")
                            return@setMethodCallHandler
                        }
                        val file = File(path)
                        val apkUri = FileProvider.getUriForFile(
                            this,
                            "$packageName.update_fileprovider",
                            file
                        )
                        val installIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(apkUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(installIntent)
                        result.success("launched")
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerNotificationActionReceiver() {
        if (receiverRegistered) return
        val filter = IntentFilter().apply {
            addAction(FocusTimerService.ACTION_TOGGLE_PAUSE)
            addAction(FocusTimerService.ACTION_ADD_SPILL)
            addAction(FocusTimerService.ACTION_FINISH_BLOCK)
            addAction(FocusTimerService.ACTION_DISMISSED)
        }
        ContextCompat.registerReceiver(
            this,
            notificationActionReceiver,
            filter,
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
        receiverRegistered = true
    }

    override fun onDestroy() {
        if (receiverRegistered) {
            try {
                unregisterReceiver(notificationActionReceiver)
            } catch (_: Exception) {
            }
            receiverRegistered = false
        }
        super.onDestroy()
    }

    private fun hasNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun getForegroundAppLabel(): String {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val endTime = System.currentTimeMillis()
        val startTime = endTime - 30_000L

        val events = usm.queryEvents(startTime, endTime)
        val event = UsageEvents.Event()
        var latestPkg = ""

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val isForeground = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
            } else {
                @Suppress("DEPRECATION")
                event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
            }
            if (isForeground && !event.packageName.isNullOrEmpty()) {
                latestPkg = event.packageName
            }
        }

        if (latestPkg.isEmpty()) return ""
        if (latestPkg == packageName) return "NeuroFlow"

        return try {
            val appInfo = packageManager.getApplicationInfo(latestPkg, 0)
            val label = packageManager.getApplicationLabel(appInfo).toString()
            "$label ($latestPkg)"
        } catch (_: Exception) {
            latestPkg
        }
    }
}