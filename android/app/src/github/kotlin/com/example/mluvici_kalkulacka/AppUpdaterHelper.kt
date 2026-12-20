package com.example.mluvici_kalkulacka

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.StatFs
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream

class AppUpdaterHelper(private val activity: Activity) : UpdaterProvider {
    companion object {
        private const val ACTION_INSTALL_RESULT =
            "com.example.mluvici_kalkulacka.ACTION_INSTALL_RESULT"
    }

    private var activeReceiver: BroadcastReceiver? = null

    override fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            activity.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    override fun openUnknownSourcesSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}"),
            )
            activity.startActivity(intent)
        }
    }

    override fun getSupportedAbis(): List<String> {
        return Build.SUPPORTED_ABIS?.toList() ?: emptyList()
    }

    override fun getAvailableCacheBytes(): Long {
        val stat = StatFs(activity.cacheDir.absolutePath)
        return stat.availableBlocksLong * stat.blockSizeLong
    }

    override fun installApk(filePath: String, result: MethodChannel.Result) {
        if (!canRequestPackageInstalls()) {
            result.success(mapOf("status" to "permission_required"))
            return
        }

        val apkFile = File(filePath)
        if (!apkFile.exists() || !apkFile.isFile) {
            result.success(
                mapOf(
                    "status" to "error",
                    "errorCode" to "file_not_found",
                    "message" to "APK file does not exist.",
                ),
            )
            return
        }

        // Ověření packageName a versionCode před spuštěním PackageInstaller session.
        val pm = activity.packageManager
        val archiveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageArchiveInfo(
                apkFile.absolutePath,
                PackageManager.PackageInfoFlags.of(0),
            )
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageArchiveInfo(apkFile.absolutePath, 0)
        }

        if (archiveInfo == null || archiveInfo.packageName != activity.packageName) {
            result.success(
                mapOf(
                    "status" to "error",
                    "errorCode" to "invalid_package",
                    "message" to "APK package name mismatch.",
                ),
            )
            return
        }

        val currentInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(
                activity.packageName,
                PackageManager.PackageInfoFlags.of(0),
            )
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(activity.packageName, 0)
        }

        val newVersionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archiveInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            archiveInfo.versionCode.toLong()
        }
        val currentVersionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            currentInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            currentInfo.versionCode.toLong()
        }

        if (newVersionCode <= currentVersionCode) {
            result.success(
                mapOf(
                    "status" to "error",
                    "errorCode" to "invalid_version_code",
                    "message" to "APK versionCode ($newVersionCode) is not newer than installed ($currentVersionCode).",
                ),
            )
            return
        }

        unregisterReceiverIfNeeded()

        var finished = false
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent == null || finished) return
                val status = intent.getIntExtra(
                    PackageInstaller.EXTRA_STATUS,
                    PackageInstaller.STATUS_FAILURE,
                )
                val statusMessage = intent.getStringExtra(
                    PackageInstaller.EXTRA_STATUS_MESSAGE,
                )

                when (status) {
                    PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                        val confirmIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                        } else {
                            @Suppress("DEPRECATION")
                            intent.getParcelableExtra(Intent.EXTRA_INTENT)
                        }
                        if (confirmIntent != null) {
                            confirmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            activity.startActivity(confirmIntent)
                        }
                    }
                    PackageInstaller.STATUS_SUCCESS -> {
                        finished = true
                        unregisterReceiverIfNeeded()
                        result.success(mapOf("status" to "success"))
                    }
                    PackageInstaller.STATUS_FAILURE_ABORTED -> {
                        finished = true
                        unregisterReceiverIfNeeded()
                        result.success(mapOf("status" to "cancelled"))
                    }
                    PackageInstaller.STATUS_FAILURE_CONFLICT -> {
                        finished = true
                        unregisterReceiverIfNeeded()
                        result.success(
                            mapOf(
                                "status" to "error",
                                "errorCode" to "signature_conflict",
                                "message" to statusMessage,
                            ),
                        )
                    }
                    PackageInstaller.STATUS_FAILURE_STORAGE -> {
                        finished = true
                        unregisterReceiverIfNeeded()
                        result.success(
                            mapOf(
                                "status" to "error",
                                "errorCode" to "insufficient_storage",
                                "message" to statusMessage,
                            ),
                        )
                    }
                    else -> {
                        finished = true
                        unregisterReceiverIfNeeded()
                        result.success(
                            mapOf(
                                "status" to "error",
                                "errorCode" to "install_failed",
                                "message" to statusMessage,
                            ),
                        )
                    }
                }
            }
        }

        activeReceiver = receiver
        val filter = IntentFilter(ACTION_INSTALL_RESULT)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            activity.registerReceiver(receiver, filter)
        }

        try {
            val packageInstaller = pm.packageInstaller
            val params = PackageInstaller.SessionParams(
                PackageInstaller.SessionParams.MODE_FULL_INSTALL,
            )
            val sessionId = packageInstaller.createSession(params)
            val session = packageInstaller.openSession(sessionId)

            session.use { s ->
                s.openWrite("base.apk", 0, apkFile.length()).use { out ->
                    FileInputStream(apkFile).use { input ->
                        input.copyTo(out)
                    }
                    s.fsync(out)
                }

                val callbackIntent = Intent(ACTION_INSTALL_RESULT).setPackage(activity.packageName)
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
                val pendingIntent = PendingIntent.getBroadcast(
                    activity,
                    sessionId,
                    callbackIntent,
                    flags,
                )
                s.commit(pendingIntent.intentSender)
            }
        } catch (e: Exception) {
            finished = true
            unregisterReceiverIfNeeded()
            result.success(
                mapOf(
                    "status" to "error",
                    "errorCode" to "session_error",
                    "message" to e.message,
                ),
            )
        }
    }

    fun unregisterReceiverIfNeeded() {
        val receiver = activeReceiver ?: return
        activeReceiver = null
        try {
            activity.unregisterReceiver(receiver)
        } catch (_: IllegalArgumentException) {
        }
    }
}
