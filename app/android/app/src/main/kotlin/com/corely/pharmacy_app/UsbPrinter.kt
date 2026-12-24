package com.corely.pharmacy_app

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build
import io.flutter.plugin.common.MethodChannel

/// The label printer, over the phone's USB socket.
///
/// Nothing here is allowed to take the app down: every call answers with a
/// map, and a failure answers with its own exception text so the screen can
/// show it. The printer is the part of the shop that stops everything when it
/// goes wrong, so it is also the part that must never throw past this class.
class UsbPrinter(private val activity: MainActivity, private val channel: MethodChannel) {

    private val manager: UsbManager?
        get() = activity.getSystemService(Context.USB_SERVICE) as? UsbManager

    private var pendingResult: MethodChannel.Result? = null
    private var pendingPayload: ByteArray? = null
    private var pendingDevice: UsbDevice? = null

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != ACTION_USB_PERMISSION) return
            val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
            val device = pendingDevice
            val result = pendingResult
            pendingDevice = null
            pendingResult = null
            if (result == null) return
            if (!granted || device == null) {
                fail(result, "permission_denied", "الموبايل رفض الإذن للطابعة.")
                return
            }
            send(device, pendingPayload ?: ByteArray(0), result)
        }
    }

    private var started = false

    /// Registered on first use, not at app start: nothing about the printer is
    /// allowed to stand between him and the first screen.
    fun start() {
        if (started) return
        started = true
        val filter = IntentFilter(ACTION_USB_PERMISSION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            activity.registerReceiver(receiver, filter)
        }
    }

    fun stop() {
        if (!started) return
        started = false
        try {
            activity.unregisterReceiver(receiver)
        } catch (_: Exception) {
        }
    }

    /// Every USB device Android can see right now, with enough detail to tell
    /// a printer from a charge-only cable.
    fun list(result: MethodChannel.Result) {
        start()
        try {
            val usb = manager
            if (usb == null) {
                fail(result, "no_usb_service", "الموبايل مش بيدي خدمة USB.")
                return
            }
            val devices = usb.deviceList.values.map { device ->
                val interfaces = (0 until device.interfaceCount).map { index ->
                    val iface = device.getInterface(index)
                    val endpoint = bulkOut(iface)
                    mapOf(
                        "class" to iface.interfaceClass,
                        "subclass" to iface.interfaceSubclass,
                        "endpoints" to iface.endpointCount,
                        "bulkOut" to (endpoint?.address ?: -1),
                    )
                }
                mapOf(
                    "name" to (device.productName ?: device.deviceName),
                    "deviceName" to device.deviceName,
                    "vendorId" to device.vendorId,
                    "productId" to device.productId,
                    "manufacturer" to (device.manufacturerName ?: ""),
                    "deviceClass" to device.deviceClass,
                    "hasPermission" to usb.hasPermission(device),
                    "interfaces" to interfaces,
                )
            }
            result.success(devices)
        } catch (error: Exception) {
            fail(result, "list_failed", error.toString())
        }
    }

    /// Sends the job to the device the caller names. Asks for permission first
    /// when Android has not given it yet.
    fun print(vendorId: Int, productId: Int, payload: ByteArray, result: MethodChannel.Result) {
        start()
        try {
            val usb = manager
            if (usb == null) {
                fail(result, "no_usb_service", "الموبايل مش بيدي خدمة USB.")
                return
            }
            val device = usb.deviceList.values.firstOrNull {
                it.vendorId == vendorId && it.productId == productId
            }
            if (device == null) {
                fail(result, "no_device", "الطابعة مش متوصلة دلوقتي.")
                return
            }
            if (usb.hasPermission(device)) {
                send(device, payload, result)
                return
            }
            pendingResult = result
            pendingPayload = payload
            pendingDevice = device
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_MUTABLE
            } else {
                0
            }
            val intent = Intent(ACTION_USB_PERMISSION).setPackage(activity.packageName)
            val pending = PendingIntent.getBroadcast(activity, 0, intent, flags)
            usb.requestPermission(device, pending)
        } catch (error: Exception) {
            fail(result, "print_failed", error.toString())
        }
    }

    /// Asks the printer for its status byte. An unplugged cable, a closed lid
    /// and an empty roll all look like silence here, which the screen says in
    /// his words instead of printing nothing.
    fun status(vendorId: Int, productId: Int, result: MethodChannel.Result) {
        var connection: android.hardware.usb.UsbDeviceConnection? = null
        try {
            val usb = manager
            if (usb == null) {
                fail(result, "no_usb_service", "الموبايل مش بيدي خدمة USB.")
                return
            }
            val device = usb.deviceList.values.firstOrNull {
                it.vendorId == vendorId && it.productId == productId
            }
            if (device == null) {
                fail(result, "no_device", "printer gone")
                return
            }
            if (!usb.hasPermission(device)) {
                fail(result, "no_permission", "الموبايل رفض الإذن للطابعة.")
                return
            }
            connection = usb.openDevice(device)
            if (connection == null) {
                fail(result, "open_failed", "مقدرتش أفتح الاتصال بالطابعة.")
                return
            }
            var out: UsbEndpoint? = null
            var input: UsbEndpoint? = null
            var claimed: UsbInterface? = null
            for (index in 0 until device.interfaceCount) {
                val iface = device.getInterface(index)
                val candidate = bulkOut(iface)
                if (candidate != null) {
                    claimed = iface
                    out = candidate
                    for (e in 0 until iface.endpointCount) {
                        val endpoint = iface.getEndpoint(e)
                        if (endpoint.direction == UsbConstants.USB_DIR_IN &&
                            endpoint.type == UsbConstants.USB_ENDPOINT_XFER_BULK
                        ) {
                            input = endpoint
                        }
                    }
                    break
                }
            }
            if (out == null || claimed == null) {
                fail(result, "no_endpoint", "الجهاز ده مش طابعة: مفيش مسار كتابة فيه.")
                return
            }
            if (!connection.claimInterface(claimed, true)) {
                fail(result, "claim_failed", "الجهاز مش راضي يتسلم للكتابة.")
                return
            }
            val query = byteArrayOf(0x1B, 0x21, 0x3F)
            connection.bulkTransfer(out, query, query.size, 2000)
            if (input == null) {
                result.success(mapOf("status" to null))
                return
            }
            val buffer = ByteArray(16)
            val read = connection.bulkTransfer(input, buffer, buffer.size, 2000)
            if (read <= 0) {
                result.success(mapOf("status" to null))
                return
            }
            result.success(mapOf("status" to (buffer[0].toInt() and 0xFF)))
        } catch (error: Exception) {
            fail(result, "status_failed", error.toString())
        } finally {
            try {
                connection?.close()
            } catch (_: Exception) {
            }
        }
    }

    /// The second way to the same printer: hand the identical bytes to RawBT,
    /// which owns the USB device itself and writes them straight through. Used
    /// only when Android will not let this app claim the printer.
    fun rawbt(payload: ByteArray, result: MethodChannel.Result) {
        try {
            val pm = activity.packageManager
            val installed = try {
                pm.getPackageInfo("ru.a402d.rawbtprinter", 0)
                true
            } catch (_: Exception) {
                false
            }
            if (!installed) {
                fail(result, "rawbt_missing", "RawBT not installed")
                return
            }
            val base64 = android.util.Base64.encodeToString(payload, android.util.Base64.NO_WRAP)
            val uri = android.net.Uri.parse("rawbt:base64,$base64")
            val intent = Intent(Intent.ACTION_VIEW, uri)
            intent.setPackage("ru.a402d.rawbtprinter")
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
            result.success(mapOf("sent" to true, "bytes" to payload.size))
        } catch (error: Exception) {
            fail(result, "rawbt_failed", error.toString())
        }
    }

    private fun send(device: UsbDevice, payload: ByteArray, result: MethodChannel.Result) {
        var connection: android.hardware.usb.UsbDeviceConnection? = null
        try {
            val usb = manager
            if (usb == null) {
                fail(result, "no_usb_service", "الموبايل مش بيدي خدمة USB.")
                return
            }
            connection = usb.openDevice(device)
            if (connection == null) {
                fail(result, "open_failed", "مقدرتش أفتح الاتصال بالطابعة.")
                return
            }
            var endpoint: UsbEndpoint? = null
            var claimed: UsbInterface? = null
            for (index in 0 until device.interfaceCount) {
                val iface = device.getInterface(index)
                val out = bulkOut(iface)
                if (out != null) {
                    claimed = iface
                    endpoint = out
                    break
                }
            }
            if (endpoint == null || claimed == null) {
                fail(result, "no_endpoint", "الجهاز ده مش طابعة: مفيش مسار كتابة فيه.")
                return
            }
            if (!connection.claimInterface(claimed, true)) {
                fail(result, "claim_failed", "الجهاز مش راضي يتسلم للكتابة.")
                return
            }
            // One job can be more than the driver will take in a single call:
            // write it in chunks and count what actually left, so a partial
            // write is a reported number and not a label that half prints.
            var sent = 0
            val chunk = 4096
            while (sent < payload.size) {
                val size = minOf(chunk, payload.size - sent)
                val piece = payload.copyOfRange(sent, sent + size)
                val wrote = connection.bulkTransfer(endpoint, piece, size, 8000)
                if (wrote <= 0) {
                    fail(
                        result,
                        if (sent == 0) "write_failed" else "write_partial",
                        if (sent == 0) {
                            "الطابعة ماردتش. اتأكد إن الكابل بيوصّل بيانات مش شحن بس، وإن الطابعة مولعة."
                        } else {
                            "الطابعة استلمت جزء من الليبل بس. اتأكد إن الكابل ثابت وجرّب تاني."
                        },
                    )
                    return
                }
                sent += wrote
            }
            result.success(
                mapOf(
                    "written" to sent,
                    "endpoint" to endpoint.address,
                    "device" to device.deviceName,
                ),
            )
        } catch (error: Exception) {
            fail(result, "print_failed", error.toString())
        } finally {
            try {
                connection?.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun bulkOut(iface: UsbInterface): UsbEndpoint? {
        for (index in 0 until iface.endpointCount) {
            val endpoint = iface.getEndpoint(index)
            if (endpoint.direction == UsbConstants.USB_DIR_OUT &&
                endpoint.type == UsbConstants.USB_ENDPOINT_XFER_BULK
            ) {
                return endpoint
            }
        }
        return null
    }

    private fun fail(result: MethodChannel.Result, code: String, message: String) {
        result.success(mapOf("error" to message, "code" to code))
    }

    companion object {
        const val ACTION_USB_PERMISSION = "com.corely.pharmacy_app.USB_PERMISSION"
    }
}
