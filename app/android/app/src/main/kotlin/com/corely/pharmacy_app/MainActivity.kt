package com.corely.pharmacy_app

import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// One thing beyond the stock activity: handing a file to Android's own share
/// sheet, so the receipt picture goes out the same way the PDF does.
class MainActivity : FlutterActivity() {
    private val channelName = "nour.pharmacy/share"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareImage" -> {
                        val path = call.argument<String>("path")
                        val text = call.argument<String>("text")
                        if (path == null) {
                            result.error("no_path", "the picture path is missing", null)
                            return@setMethodCallHandler
                        }
                        try {
                            shareImage(File(path), text)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("share_failed", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun shareImage(file: File, text: String?) {
        val uri = FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.fileprovider",
            file,
        )
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
            if (text != null) putExtra(Intent.EXTRA_TEXT, text)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(send, "مشاركة الفاتورة"))
    }
}
