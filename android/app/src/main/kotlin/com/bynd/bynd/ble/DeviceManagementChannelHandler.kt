package com.bynd.bynd.ble

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.LocationManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

/** Adapts the refactored device contract to JCVital's real JStyle V8 driver. */
class DeviceManagementChannelHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var heartSink: EventChannel.EventSink? = null
    private var heartActive = false
    private var workoutEvents: EventChannel? = null
    private var heartEvents: EventChannel? = null
    private val controller = JStyleBleController(context = activity, enableRealtimeMeasurements = false,
        onLinkLost = { address -> channel?.invokeMethod("bandDisconnected", address) },
        onEcgEvent = { raw ->
            val event = raw.toMutableMap()
            when (raw["event"]) {
                "ecg_started" -> heartActive = true
                "ecg_completed", "ecg_cancelled", "ecg_failed" -> heartActive = false
            }
            activity.runOnUiThread { heartSink?.success(event) }
        })
    private var channel: MethodChannel? = null
    private var awaitingPermission: Pair<MethodCall, MethodChannel.Result>? = null
    private var closed = false
    private var heartGeneration = 0L

    private fun cancelPendingHeartStart() {
        heartGeneration++
        if (awaitingPermission?.first?.method == "startHeartRecording") {
            awaitingPermission?.second?.error("cancelled", "Recording was cancelled.", null)
            awaitingPermission = null
        }
    }

    fun register(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "com.bynd/device_management").also { it.setMethodCallHandler(this) }
        workoutEvents = EventChannel(messenger, "com.bynd/workout_pulse").also { channel ->
            channel.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    val args = arguments as? Map<*, *>
                    val failure = controller.startWorkoutPulse(
                        args?.get("deviceId") as? String, args?.get("serialNumber") as? String,
                    ) { bpm -> sink.success(mapOf("bpm" to bpm, "at" to System.currentTimeMillis())) }
                    if (failure != null) sink.error(failure, "Workout pulse unavailable", null)
                }
                override fun onCancel(arguments: Any?) = controller.stopWorkoutPulse()
            })
        }
        heartEvents = EventChannel(messenger, "com.bynd/heart_events").also { it.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) { heartSink = sink }
            override fun onCancel(arguments: Any?) { heartSink = null; cancelPendingHeartStart(); controller.stopEcgMeasurement() }
        }) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (closed) { result.error("disposed", "Bluetooth driver is closed.", null); return }
        if ((controller.configuring || controller.workoutActive) && call.method !in setOf("capabilities", "stopScan", "close", "disconnect", "stopHeartRecording")) {
            result.error("busy", "Band is busy.", null); return
        }
        if (heartActive && (call.method in historyMethods ||
                call.method in setOf("bandSetting", "scanDevices", "connect", "readStatus", "startOnDemandSpo2", "disconnect"))) {
            result.error("busy", "A heart recording is in progress.", null); return
        }
        when (call.method) {
            "stopHeartRecording" -> { cancelPendingHeartStart(); controller.stopEcgMeasurement(result) }
            "close" -> { controller.close(); result.success(null) }
            "stopScan" -> {
                if (awaitingPermission?.first?.method == "scanDevices") {
                    awaitingPermission?.second?.success(emptyList<Any>())
                    awaitingPermission = null
                }
                controller.cancelScan(); result.success(null)
            }
            "capabilities" -> result.success(mapOf(
                "scan" to true, "connect" to true, "readStatus" to true,
                "readSleepHistory" to true, "readHeartHistory" to true, "readExerciseHistory" to true, "heartRecording" to true,
                "readStepsHistory" to true,
                "onDemandSpo2" to true, "electricalECG" to false,
                "restart" to true, "eraseUnsyncedData" to false, "installFirmware" to false,
            ))
            "eraseUnsyncedData" ->
                result.error("unsupported_operation", "The V8 history deletion mode erases the entire category.", null)
            "installFirmware" ->
                result.error("unsupported_operation", "The bundled V8 SDK does not expose a firmware installation API.", null)
            in historyMethods, "bandSetting", "scanDevices", "connect", "readStatus", "startHeartRecording", "startOnDemandSpo2", "disconnect", "restart" -> withPermissions(call, result)
            else -> result.notImplemented()
        }
    }

    private fun withPermissions(call: MethodCall, result: MethodChannel.Result) {
        val required = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (call.method == "scanDevices") arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
            else arrayOf(Manifest.permission.BLUETOOTH_CONNECT)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && call.method == "scanDevices") {
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        } else emptyArray()
        val missing = required.filter { activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (missing.isEmpty()) { execute(call, result); return }
        if (call.method == "readStatus" && call.argument<Boolean>("automatic") == true) {
            result.error("permission_denied", "Bluetooth permission required.", null)
            return
        }
        if (awaitingPermission != null) {
            result.error("busy", "A permission request is already in progress.", null); return
        }
        awaitingPermission = call to result
        activity.requestPermissions(missing.toTypedArray(), PERMISSION_REQUEST)
    }

    fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        val request = awaitingPermission ?: return true
        awaitingPermission = null
        if (closed) return true
        if (grantResults.isEmpty() || grantResults.any { it != PackageManager.PERMISSION_GRANTED }) {
            request.second.error("permission_denied", "Bluetooth permissions were not granted.", null)
        } else execute(request.first, request.second)
        return true
    }

    private fun execute(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "scanDevices" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S && !locationEnabled()) {
                        result.error("location_disabled", "Enable location services for BLE discovery on this Android version.", null)
                        return
                    }
                    controller.scanDevices(object : ForwardResult(result) {
                        override fun success(value: Any?) {
                            val devices = (value as? List<*>)?.mapNotNull { raw ->
                                val item = raw as? Map<*, *> ?: return@mapNotNull null
                                mapOf("deviceId" to item["id"], "name" to item["name"], "rssi" to item["signalStrength"])
                            } ?: emptyList()
                            result.success(devices)
                        }
                    })
                }
                "connect" -> controller.connect(call.argument<String>("deviceId"), object : ForwardResult(result) {
                    override fun success(value: Any?) {
                        controller.readManagementStatus(null, object : ForwardResult(result) {
                            override fun error(code: String, message: String?, details: Any?) {
                                controller.disconnect()
                                result.error(code, message, details)
                            }
                        })
                    }
                })
                "readStatus" -> {
                    val address = call.argument<String>("deviceId")
                    controller.ensureManagementConnection(address, object : ForwardResult(result) {
                        override fun success(value: Any?) {
                            controller.readManagementStatus(call.argument<String>("serialNumber"), result)
                        }
                    })
                }
                "bandSetting" -> {
                    val serial = call.argument<String>("serialNumber")
                    val request = runCatching {
                        BandSetting.create(call.argument("kind"), call.argument("values"))
                    }.getOrNull()
                    if (serial.isNullOrBlank() || request == null) {
                        result.error("invalid_setting", "Invalid band setting.", null)
                        return
                    }
                    controller.ensureManagementConnection(call.argument<String>("deviceId"), object : ForwardResult(result) {
                        override fun success(value: Any?) {
                            controller.readManagementStatus(serial, object : ForwardResult(result) {
                                override fun success(value: Any?) { controller.configure(request, result) }
                            })
                        }
                    })
                }
                in historyMethods -> {
                    controller.ensureManagementConnection(call.argument<String>("deviceId"), object : ForwardResult(result) {
                        override fun success(value: Any?) {
                            controller.readManagementStatus(call.argument<String>("serialNumber"), object : ForwardResult(result) {
                                override fun success(value: Any?) {
                                    controller.readHistory(historyMethods.getValue(call.method), result)
                                }
                            })
                        }
                    })
                }
                "startHeartRecording" -> {
                    val generation = heartGeneration
                    controller.ensureManagementConnection(call.argument<String>("deviceId"), object : ForwardResult(result) {
                        override fun success(value: Any?) {
                            if (closed || generation != heartGeneration) { result.error("cancelled", "Recording was cancelled.", null); return }
                            controller.readManagementStatus(call.argument<String>("serialNumber"), object : ForwardResult(result) {
                                override fun success(value: Any?) {
                                    if (closed || generation != heartGeneration) { result.error("cancelled", "Recording was cancelled.", null); return }
                                    controller.startEcgMeasurement(call.argument<String>("deviceId"), call.argument<Int>("durationSeconds") ?: 30, result)
                                }
                            })
                        }
                    })
                }
                "startOnDemandSpo2" ->
                    controller.ensureManagementConnection(call.argument<String>("deviceId"), object : ForwardResult(result) {
                        override fun success(value: Any?) {
                            controller.startOnDemandSpo2(call.argument<String>("deviceId"), result)
                        }
                    })
                "disconnect" -> controller.disconnectAddress(call.argument<String>("deviceId"), result)
                "restart" -> controller.restart(
                    call.argument<String>("deviceId"), call.argument<String>("serialNumber"), result,
                )
            }
        } catch (_: SecurityException) {
            result.error("permission_denied", "Bluetooth permission is required.", null)
        } catch (_: RuntimeException) {
            result.error("bluetooth_error", "Bluetooth operation failed.", null)
        }
    }

    @Suppress("DEPRECATION")
    private fun locationEnabled(): Boolean {
        val manager = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) manager.isLocationEnabled
        else manager.isProviderEnabled(LocationManager.GPS_PROVIDER) || manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
    }

    fun close() {
        closed = true
        awaitingPermission?.second?.error("disposed", "Activity was destroyed.", null)
        awaitingPermission = null
        heartSink = null
        workoutEvents?.setStreamHandler(null)
        workoutEvents = null
        heartEvents?.setStreamHandler(null)
        heartEvents = null
        channel?.setMethodCallHandler(null)
        channel = null
        controller.close()
    }

    private open class ForwardResult(private val result: MethodChannel.Result) : MethodChannel.Result {
        override fun success(value: Any?) = result.success(value)
        override fun error(code: String, message: String?, details: Any?) = result.error(code, message, details)
        override fun notImplemented() = result.notImplemented()
    }
    companion object {
        private const val PERMISSION_REQUEST = 8417
        private val historyMethods = mapOf(
            "readSleepHistory" to JStyleBleController.HistoryKind.SLEEP,
            "readHeartHistory" to JStyleBleController.HistoryKind.HEART,
            "readExerciseHistory" to JStyleBleController.HistoryKind.EXERCISE,
            "readStepsHistory" to JStyleBleController.HistoryKind.STEPS,
        )
    }
}
