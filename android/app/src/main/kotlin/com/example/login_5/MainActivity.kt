package com.example.login_5

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val REQ_POST_NOTIF = 101
        private const val CHANNEL_NAME = "com.example.jejakku_demo/alert_monitor"

        @Volatile
        var isInForeground: Boolean = false
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureNotificationPermissionAndStartMonitor()
    }

    override fun onResume() {
        super.onResume()
        isInForeground = true
    }

    override fun onPause() {
        isInForeground = false
        super.onPause()
    }

    override fun onStop() {
        isInForeground = false
        super.onStop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences(
                    AlertMonitorService.PREFS_NAME,
                    Context.MODE_PRIVATE
                )
                when (call.method) {
                    "syncConfig" -> {
                        val editor = prefs.edit()
                        call.argument<String>("baseUrl")?.let { url ->
                            if (url.isNotBlank()) {
                                editor.putString(AlertMonitorService.KEY_BASE_URL, url)
                            }
                        }
                        if (call.hasArgument("token")) {
                            editor.putString(
                                AlertMonitorService.KEY_AUTH_TOKEN,
                                call.argument<String>("token")
                            )
                        }
                        call.argument<Boolean>("shakeEnabled")?.let { enabled ->
                            editor.putBoolean(AlertMonitorService.KEY_SHAKE_ENABLED, enabled)
                        }
                        call.argument<Double>("shakeThresholdG")?.let { g ->
                            editor.putFloat(
                                AlertMonitorService.KEY_SHAKE_SENSITIVITY_G,
                                g.toFloat().coerceIn(1.10f, 2.50f)
                            )
                        }
                        call.argument<Double>("shakeTiltDeg")?.let { deg ->
                            editor.putFloat(
                                AlertMonitorService.KEY_SHAKE_TILT_DEG,
                                deg.toFloat().coerceIn(5.0f, 45.0f)
                            )
                        }
                        call.argument<Double>("zeroTiltOffsetDeg")?.let { zeroDeg ->
                            editor.putFloat(
                                AlertMonitorService.KEY_SHAKE_ZERO_TILT_DEG,
                                zeroDeg.toFloat().coerceIn(0.0f, 90.0f)
                            )
                        }
                        call.argument<Boolean>("shakeBuzzerEnabled")?.let { buz ->
                            editor.putBoolean(
                                AlertMonitorService.KEY_SHAKE_BUZZER_ENABLED,
                                buz
                            )
                        }
                        editor.apply()
                        AlertMonitorService.startServiceSafe(this)
                        result.success(true)
                    }

                    "getSettings" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED
                        } else {
                            true
                        }
                        result.success(
                            mapOf(
                                "shakeEnabled" to prefs.getBoolean(
                                    AlertMonitorService.KEY_SHAKE_ENABLED,
                                    true
                                ),
                                "shakeThresholdG" to prefs.getFloat(
                                    AlertMonitorService.KEY_SHAKE_SENSITIVITY_G,
                                    1.28f
                                ).toDouble(),
                                "shakeTiltDeg" to prefs.getFloat(
                                    AlertMonitorService.KEY_SHAKE_TILT_DEG,
                                    18.0f
                                ).toDouble(),
                                "zeroTiltOffsetDeg" to prefs.getFloat(
                                    AlertMonitorService.KEY_SHAKE_ZERO_TILT_DEG,
                                    0.0f
                                ).toDouble(),
                                "shakeBuzzerEnabled" to prefs.getBoolean(
                                    AlertMonitorService.KEY_SHAKE_BUZZER_ENABLED,
                                    true
                                ),
                                "notificationGranted" to granted
                            )
                        )
                    }

                    "simulateShakeOutsideApp" -> {
                        val delayMs = (call.argument<Number>("delayMs")?.toLong()) ?: 5000L
                        val vehicleName =
                            call.argument<String>("vehicleName") ?: "Honda Vario 160 (ESP32)"
                        val vehiclePlate = call.argument<String>("vehiclePlate") ?: "AB 1234 XY"
                        val impactG = call.argument<Double>("impactG") ?: 1.68
                        val tiltDeg = call.argument<Double>("tiltDeg") ?: 19.5

                        ensureNotificationPermissionAndStartMonitor()
                        AlertMonitorService.scheduleSimulatedShake(
                            context = this,
                            delayMs = delayMs,
                            vehicleName = vehicleName,
                            vehiclePlate = vehiclePlate,
                            impactG = impactG,
                            tiltDeg = tiltDeg
                        )
                        result.success(true)
                    }

                    "simulateMoveOutsideApp" -> {
                        val delayMs = (call.argument<Number>("delayMs")?.toLong()) ?: 5000L
                        val vehicleName =
                            call.argument<String>("vehicleName") ?: "Honda Vario 160 (ESP32)"
                        val vehiclePlate = call.argument<String>("vehiclePlate") ?: "AB 1234 XY"
                        val distanceM = call.argument<Double>("distanceM") ?: 42.0

                        ensureNotificationPermissionAndStartMonitor()
                        AlertMonitorService.scheduleSimulatedMove40m(
                            context = this,
                            delayMs = delayMs,
                            vehicleName = vehicleName,
                            vehiclePlate = vehiclePlate,
                            distanceM = distanceM
                        )
                        result.success(true)
                    }

                    "requestNotificationPermission" -> {
                        ensureNotificationPermissionAndStartMonitor()
                        result.success(true)
                    }

                    "openGoogleMaps" -> {
                        val lat = call.argument<Double>("lat") ?: -7.743462
                        val lng = call.argument<Double>("lng") ?: 110.354662
                        val label = call.argument<String>("label") ?: "Lokasi Kendaraan"
                        val navigate = call.argument<Boolean>("navigate") ?: false
                        val opened = launchGoogleMaps(lat, lng, label, navigate)
                        result.success(opened)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun launchGoogleMaps(
        lat: Double,
        lng: Double,
        label: String,
        navigate: Boolean
    ): Boolean {
        return try {
            val encodedLabel = Uri.encode(label)
            val appUri = if (navigate) {
                Uri.parse("google.navigation:q=$lat,$lng&mode=l")
            } else {
                Uri.parse("geo:$lat,$lng?q=$lat,$lng($encodedLabel)")
            }
            val mapIntent = Intent(Intent.ACTION_VIEW, appUri).apply {
                setPackage("com.google.android.apps.maps")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (mapIntent.resolveActivity(packageManager) != null) {
                startActivity(mapIntent)
                true
            } else {
                val webUrl = if (navigate) {
                    "https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving"
                } else {
                    "https://www.google.com/maps/search/?api=1&query=$lat,$lng"
                }
                val browserIntent = Intent(Intent.ACTION_VIEW, Uri.parse(webUrl)).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(browserIntent)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun ensureNotificationPermissionAndStartMonitor() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_POST_NOTIF)
                return
            }
        }
        AlertMonitorService.startServiceSafe(this)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIF) {
            AlertMonitorService.startServiceSafe(this)
        }
    }
}
