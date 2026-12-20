package com.example.mluvici_kalkulacka

import android.content.Context
import android.content.Intent
import android.content.UriPermission
import android.net.Uri
import android.provider.DocumentsContract
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.mluvici_kalkulacka/accessibility"
    private val ACCESSIBILITY_EVENTS_CHANNEL =
        "com.example.mluvici_kalkulacka/accessibility_events"
    private val TTS_SETTINGS_CHANNEL = "com.example.mluvici_kalkulacka/tts_settings"
    private val AUTO_IMPORT_CHANNEL = "com.example.mluvici_kalkulacka/auto_import"
    private val APP_UPDATER_CHANNEL = "com.example.mluvici_kalkulacka/app_updater"
    private val DIST_INFO_CHANNEL = "com.example.mluvici_kalkulacka/dist_info"
    private val mainHandler = Handler(Looper.getMainLooper())
    private var appUpdaterHelper: UpdaterProvider? = null

    private var accessibilityManager: AccessibilityManager? = null
    private var touchExplorationListener:
        AccessibilityManager.TouchExplorationStateChangeListener? = null
    private var accessibilityEventSink: EventChannel.EventSink? = null
    private var accessibilityListenerGeneration = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "isTalkBackEnabled") {
                val am = getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
                result.success(am.isTouchExplorationEnabled)
            } else {
                result.notImplemented()
            }
        }
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ACCESSIBILITY_EVENTS_CHANNEL,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                stopAccessibilityUpdates()

                val manager =
                    getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
                val generation = accessibilityListenerGeneration
                accessibilityManager = manager
                accessibilityEventSink = events

                val listener =
                    AccessibilityManager.TouchExplorationStateChangeListener { enabled ->
                        mainHandler.post {
                            if (generation == accessibilityListenerGeneration &&
                                accessibilityEventSink === events
                            ) {
                                events.success(enabled)
                            }
                        }
                    }
                touchExplorationListener = listener
                manager.addTouchExplorationStateChangeListener(listener)
                events.success(manager.isTouchExplorationEnabled)
            }

            override fun onCancel(arguments: Any?) {
                stopAccessibilityUpdates()
            }
        })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_SETTINGS_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "openTtsSettings") {
                val intent = Intent("android.settings.TEXT_TO_SPEECH_SETTINGS")
                startActivity(intent)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
        // Aktualizační kanál se registruje jen tam, kde flavor poskytuje
        // implementaci (github). Play build `createUpdaterProvider` vrací null
        // a kanál `app_updater` vůbec nevznikne – Dart pak dostane
        // MissingPluginException, ke kterému ale díky gatingu nedojde.
        val updater = createUpdaterProvider(this)
        appUpdaterHelper = updater
        if (updater != null) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_UPDATER_CHANNEL).setMethodCallHandler { call, result ->
                when (call.method) {
                    "canRequestPackageInstalls" -> result.success(updater.canRequestPackageInstalls())
                    "openUnknownSourcesSettings" -> {
                        updater.openUnknownSourcesSettings()
                        result.success(null)
                    }
                    "getSupportedAbis" -> result.success(updater.getSupportedAbis())
                    "getAvailableCacheBytes" -> result.success(updater.getAvailableCacheBytes())
                    "installApk" -> {
                        val filePath = call.argument<String>("filePath")
                        if (filePath.isNullOrBlank()) {
                            result.success(
                                mapOf(
                                    "status" to "error",
                                    "errorCode" to "invalid_arguments",
                                    "message" to "Missing filePath.",
                                ),
                            )
                        } else {
                            updater.installApk(filePath, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
        // Pojistka proti rozporu: Dart compile-time DIST_CHANNEL vs. hodnota
        // z BuildConfig (stejný zdroj jako flavor). Při rozporu se má Dart
        // chovat jako `disabled`.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DIST_INFO_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getDistChannel") {
                result.success(BuildConfig.DIST_CHANNEL)
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTO_IMPORT_CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "takePersistablePermission" -> {
                        val treeUriString = call.argument<String>("treeUri")
                        if (treeUriString.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val uri = Uri.parse(treeUriString)
                            contentResolver.takePersistableUriPermission(
                                uri,
                                Intent.FLAG_GRANT_READ_URI_PERMISSION,
                            )
                            result.success(true)
                        } catch (e: SecurityException) {
                            result.success(false)
                        }
                    }
                    "readTreeFile" -> {
                        val treeUri = Uri.parse(call.argument<String>("treeUri"))
                        val fileName = call.argument<String>("fileName")
                            ?: throw IllegalArgumentException("Missing fileName")
                        val treeId = DocumentsContract.getTreeDocumentId(treeUri)
                        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, treeId)
                        val cursor = try {
                            contentResolver.query(
                                childrenUri,
                                arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID, DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                                null,
                                null,
                                null,
                            )
                        } catch (e: SecurityException) {
                            result.error("AUTO_IMPORT_ERROR", "PERMISSION_DENIED: ${e.message ?: "SecurityException"}", null)
                            return@setMethodCallHandler
                        }
                        if (cursor == null) {
                            result.error("AUTO_IMPORT_ERROR", "QUERY_FAILED: Unable to list directory contents", null)
                            return@setMethodCallHandler
                        }
                        val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                        val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                        if (idIndex < 0 || nameIndex < 0) {
                            cursor.close()
                            result.error("AUTO_IMPORT_ERROR", "MISSING_COLUMNS: Required document columns unavailable", null)
                            return@setMethodCallHandler
                        }
                        var fileUri: Uri? = null
                        cursor.use {
                            while (it.moveToNext()) {
                                val name = it.getString(nameIndex)
                                val id = it.getString(idIndex)
                                if (name == fileName && id != null) {
                                    fileUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, id)
                                    break
                                }
                            }
                        }
                        if (fileUri == null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        val maxBytes = call.argument<Int>("maxBytes") ?: (1024 * 1024)
                        val bytes = try {
                            contentResolver.openInputStream(fileUri)?.use { input ->
                                val buffer = ByteArray(8192)
                                val output = java.io.ByteArrayOutputStream()
                                var total = 0
                                while (true) {
                                    val read = input.read(buffer)
                                    if (read == -1) break
                                    total += read
                                    if (total > maxBytes) {
                                        result.error(
                                            "AUTO_IMPORT_ERROR",
                                            "FILE_TOO_LARGE: Configuration file exceeds $maxBytes bytes",
                                            null
                                        )
                                        return@setMethodCallHandler
                                    }
                                    output.write(buffer, 0, read)
                                }
                                output.toByteArray()
                            }
                        } catch (e: SecurityException) {
                            result.error("AUTO_IMPORT_ERROR", "PERMISSION_DENIED: ${e.message ?: "SecurityException"}", null)
                            return@setMethodCallHandler
                        }
                        if (bytes == null) {
                            result.error("AUTO_IMPORT_ERROR", "READ_FAILED: Cannot read file content", null)
                            return@setMethodCallHandler
                        }
                        result.success(bytes.toList())
                    }
                    "diagnoseTreeUri" -> {
                        val treeUriString = call.argument<String>("treeUri")
                            ?: throw IllegalArgumentException("Missing treeUri")
                        val expectedFiles = call.argument<List<String>>("expectedFiles") ?: emptyList()
                        val treeUri = Uri.parse(treeUriString)
                        val hasPersistedPermission = contentResolver.persistedUriPermissions.any {
                            it.uri == treeUri && it.isReadPermission
                        }
                        val treeId = DocumentsContract.getTreeDocumentId(treeUri)
                        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, treeId)
                        val items = mutableListOf<Map<String, String?>>()
                        var matchedFile: String? = null
                        var status = "ok"
                        var errorMessage: String? = null

                        try {
                            val cursor = contentResolver.query(
                                childrenUri,
                                arrayOf(
                                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                                ),
                                null,
                                null,
                                null,
                            )
                            if (cursor == null) {
                                status = "query_failed"
                                errorMessage = "ContentResolver.query returned null"
                            } else {
                                val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                                val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                                if (idIndex < 0 || nameIndex < 0) {
                                    cursor.close()
                                    status = "provider_error"
                                    errorMessage = "Missing required document columns"
                                } else {
                                    cursor.use {
                                        while (it.moveToNext()) {
                                            val name = it.getString(nameIndex)
                                            val id = it.getString(idIndex)
                                            items.add(
                                                mapOf(
                                                    "displayName" to name,
                                                    "documentId" to id,
                                                ),
                                            )
                                            if (matchedFile == null && name != null && expectedFiles.contains(name)) {
                                                matchedFile = name
                                            }
                                        }
                                    }
                                    status = when {
                                        items.isEmpty() -> "empty_directory"
                                        matchedFile == null -> "file_not_found"
                                        else -> "ok"
                                    }
                                }
                            }
                        } catch (e: SecurityException) {
                            status = "permission_denied"
                            errorMessage = e.message ?: "SecurityException"
                        } catch (e: Exception) {
                            status = "provider_error"
                            errorMessage = e.message ?: e.javaClass.simpleName
                        }

                        result.success(
                            mapOf(
                                "treeUri" to treeUriString,
                                "authority" to treeUri.authority,
                                "treeDocumentId" to treeId,
                                "hasPersistedPermission" to hasPersistedPermission,
                                "itemCount" to items.size,
                                "items" to items,
                                "matchedFile" to matchedFile,
                                "status" to status,
                                "error" to errorMessage,
                            ),
                        )
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("AUTO_IMPORT_ERROR", error.message, null)
            }
        }
    }

    override fun onDestroy() {
        stopAccessibilityUpdates()
        super.onDestroy()
    }

    private fun stopAccessibilityUpdates() {
        accessibilityListenerGeneration++
        accessibilityEventSink = null

        val manager = accessibilityManager
        val listener = touchExplorationListener
        if (manager != null && listener != null) {
            manager.removeTouchExplorationStateChangeListener(listener)
        }
        touchExplorationListener = null
        accessibilityManager = null
    }
}
