package com.example.douyin_watermark_cleaner

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

/**
 * Android 原生层：把下载好的临时视频写入系统相册（MediaStore）。
 * 只做本地文件保存，不访问平台账号、不上传任何数据。
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.douyin_watermark_cleaner/media_saver"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Android 10 (API 29) 起通过 MediaStore 保存，无需申请存储权限
                    "needsStoragePermission" -> result.success(Build.VERSION.SDK_INT < 29)

                    "saveVideoFile" -> {
                        val path = call.argument<String>("filePath")
                        val name = call.argument<String>("displayName") ?: "video.mp4"
                        if (path.isNullOrEmpty()) {
                            result.error("INVALID_ARG", "filePath is required", null)
                        } else {
                            result.success(saveVideoToGallery(path, name))
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun saveVideoToGallery(filePath: String, displayName: String): Boolean {
        return try {
            val source = File(filePath)
            if (!source.exists()) return false

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Video.Media.DISPLAY_NAME, displayName)
                    put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                    put(
                        MediaStore.Video.Media.RELATIVE_PATH,
                        Environment.DIRECTORY_MOVIES + "/DouyinCleaner"
                    )
                    put(MediaStore.Video.Media.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, values)
                    ?: return false
                resolver.openOutputStream(uri)?.use { out ->
                    source.inputStream().use { input -> input.copyTo(out) }
                } ?: return false
                values.clear()
                values.put(MediaStore.Video.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                true
            } else {
                @Suppress("DEPRECATION")
                val moviesDir = Environment.getExternalStoragePublicDirectory(
                    Environment.DIRECTORY_MOVIES
                )
                val targetDir = File(moviesDir, "DouyinCleaner")
                if (!targetDir.exists()) targetDir.mkdirs()
                val dest = File(targetDir, displayName)
                FileOutputStream(dest).use { out ->
                    source.inputStream().use { input -> input.copyTo(out) }
                }
                // 通知系统媒体库扫描，让相册立即能看到
                MediaScannerConnection.scanFile(
                    this, arrayOf(dest.absolutePath), arrayOf("video/mp4"), null
                )
                true
            }
        } catch (_: Exception) {
            false
        }
    }
}
