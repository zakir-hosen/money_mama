package com.example.money_mama

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "money_mama/downloads")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "save" -> result.success(
                            save(call.argument<String>("name")!!, call.argument<ByteArray>("bytes")!!)
                        )
                        "prune" -> result.success(
                            prune(call.argument<String>("prefix")!!, call.argument<Int>("keep")!!)
                        )
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("downloads", e.message, null)
                }
            }
    }

    // Backups go to Download/Money Mama, which stays when the app is uninstalled.
    private val folder = Environment.DIRECTORY_DOWNLOADS + "/Money Mama/"

    /** Saves a file to Download/Money Mama. Returns false before Android 10. */
    private fun save(name: String, bytes: ByteArray): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return false
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, "application/json")
            put(MediaStore.Downloads.RELATIVE_PATH, folder)
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: return false
        try {
            contentResolver.openOutputStream(uri)!!.use { it.write(bytes) }
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return true
        } catch (e: Exception) {
            contentResolver.delete(uri, null, null)
            throw e
        }
    }

    /**
     * Deletes all but the newest [keep] files in Download/Money Mama whose name
     * starts with [prefix]. Android only lists files this app saved, so the
     * user's own files there are never touched.
     */
    private fun prune(prefix: String, keep: Int): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return 0
        val uri = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val ids = mutableListOf<Long>()
        contentResolver.query(
            uri,
            arrayOf(MediaStore.Downloads._ID),
            "${MediaStore.Downloads.RELATIVE_PATH} = ? AND ${MediaStore.Downloads.DISPLAY_NAME} LIKE ?",
            arrayOf(folder, "$prefix%"),
            // Names hold the date and time, so this is newest first.
            "${MediaStore.Downloads.DISPLAY_NAME} DESC"
        )?.use { c -> while (c.moveToNext()) ids.add(c.getLong(0)) }
        var deleted = 0
        for (id in ids.drop(keep)) {
            deleted += contentResolver.delete(
                android.content.ContentUris.withAppendedId(uri, id), null, null
            )
        }
        return deleted
    }
}
