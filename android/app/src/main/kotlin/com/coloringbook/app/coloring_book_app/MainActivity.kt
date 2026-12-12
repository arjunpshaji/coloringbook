package com.coloringbook.app.coloring_book_app

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.coloringbook.app/share")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareImage") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val path = call.argument<String>("path")
                        ?: throw IllegalArgumentException("Missing path argument")
                    val text = call.argument<String>("text")
                    shareImage(path, text)
                    result.success(null)
                } catch (_: IllegalArgumentException) {
                    result.error("invalid_argument", "Invalid share image path", null)
                } catch (_: SecurityException) {
                    result.error("forbidden_path", "Share path outside allowed directory", null)
                } catch (_: ActivityNotFoundException) {
                    result.error("no_share_target", "No application available to share image", null)
                } catch (_: Exception) {
                    result.error("share_failed", "Unable to share image", null)
                }
            }
    }

    // Plain startActivity chooser avoids startActivityForResult issues on some Android targets.
    private fun shareImage(path: String, text: String?) {
        val shareRoot = File(cacheDir, "share").canonicalFile
        val target = File(path).canonicalFile
        val rootPath = shareRoot.path + File.separator
        if (!target.path.startsWith(rootPath)) {
            throw SecurityException("Path outside share cache directory")
        }
        if (!target.isFile || !target.name.lowercase().endsWith(".png")) {
            throw IllegalArgumentException("Target must be an existing PNG file")
        }

        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", target)
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
            if (!text.isNullOrBlank()) putExtra(Intent.EXTRA_TEXT, text)
            clipData = ClipData.newRawUri(null, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(send, null))
    }
}
