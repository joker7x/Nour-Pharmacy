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
    private val usbChannelName = "nour.pharmacy/usb"
    private var printer: UsbPrinter? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // The label printer lives on the phone's own USB socket: no other app
        // in between, and no call here can throw past its own answer.
        val usb = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, usbChannelName)
        val usbPrinter = UsbPrinter(this, usb)
        printer = usbPrinter
        // The receiver is registered on the first printer call, not here: a
        // failure in this class must never keep the app from opening.
        usb.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "list" -> usbPrinter.list(result)
                    "rawbt" -> {
                        val payload = call.argument<ByteArray>("bytes")
                        if (payload == null) {
                            result.success(
                                mapOf("error" to "bad request", "code" to "bad_request"),
                            )
                        } else {
                            usbPrinter.rawbt(payload, result)
                        }
                    }
                    "status" -> {
                        val vendorId = call.argument<Int>("vendorId")
                        val productId = call.argument<Int>("productId")
                        if (vendorId == null || productId == null) {
                            result.success(
                                mapOf("error" to "printer gone", "code" to "bad_request"),
                            )
                        } else {
                            usbPrinter.status(vendorId, productId, result)
                        }
                    }
                    "print" -> {
                        val vendorId = call.argument<Int>("vendorId")
                        val productId = call.argument<Int>("productId")
                        val payload = call.argument<ByteArray>("bytes")
                        if (vendorId == null || productId == null || payload == null) {
                            result.success(
                                mapOf(
                                    "error" to "الطلب ناقص: مفيش جهاز أو مفيش بيانات.",
                                    "code" to "bad_request",
                                ),
                            )
                        } else {
                            usbPrinter.print(vendorId, productId, payload, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.success(mapOf("error" to error.toString(), "code" to "handler_failed"))
            }
        }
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
                    "shareFile" -> {
                        val path = call.argument<String>("path")
                        val mime = call.argument<String>("mime") ?: "application/octet-stream"
                        val title = call.argument<String>("title") ?: "مشاركة"
                        if (path == null) {
                            result.error("no_path", "the file path is missing", null)
                            return@setMethodCallHandler
                        }
                        try {
                            shareFile(File(path), mime, title)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("share_failed", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun shareFile(file: File, mime: String, title: String) {
        val uri = FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.fileprovider",
            file,
        )
        val send = Intent(Intent.ACTION_SEND).apply {
            type = mime
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(send, title))
    }

    override fun onDestroy() {
        try {
            printer?.stop()
        } catch (_: Exception) {
        }
        super.onDestroy()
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
