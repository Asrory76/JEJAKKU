package com.example.login_5

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean

class AlertMonitorService : Service() {

    companion object {
        const val MONITOR_CHANNEL_ID = "jejakku_monitor_v1"
        const val EMERGENCY_CHANNEL_ID = "jejakku_emergency_v1"
        const val FOREGROUND_NOTIF_ID = 1001
        const val CRASH_NOTIF_ID = 2001
        const val THEFT_NOTIF_ID = 2002
        const val OVERSPEED_NOTIF_ID = 2003
        const val OIL_NOTIF_ID = 2004
        const val API_URL = "https://jejakku-demo.vercel.app/api/vehicles"

        fun startServiceSafe(context: Context) {
            try {
                val intent = Intent(context, AlertMonitorService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // Abaikan jika OS membatasi background start (misal saat boot Android 15)
            }
        }
    }

    private val running = AtomicBoolean(false)
    private var workerThread: Thread? = null

    private var prevCrashAlert = false
    private var prevTheftAlert = false
    private var prevOverspeed = false
    private var prevOilAlert = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannels()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val ongoing = buildMonitorNotification()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    FOREGROUND_NOTIF_ID,
                    ongoing,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                )
            } else {
                startForeground(FOREGROUND_NOTIF_ID, ongoing)
            }
        } catch (_: Exception) {
            startForeground(FOREGROUND_NOTIF_ID, ongoing)
        }

        if (running.compareAndSet(false, true)) {
            workerThread = Thread { pollLoop() }.apply {
                isDaemon = true
                start()
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        running.set(false)
        workerThread?.interrupt()
        workerThread = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val monitorChannel = NotificationChannel(
            MONITOR_CHANNEL_ID,
            "Pemantauan JEJAKKU",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Status aktif pemantauan sensor & GPS motor di latar belakang"
            setShowBadge(false)
        }
        nm.createNotificationChannel(monitorChannel)

        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val audioAttrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val emergencyChannel = NotificationChannel(
            EMERGENCY_CHANNEL_ID,
            "Peringatan Darurat JEJAKKU",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Notifikasi darurat kecelakaan, anti-maling, batas kecepatan, dan servis oli"
            enableLights(true)
            lightColor = Color.RED
            enableVibration(true)
            vibrationPattern = longArrayOf(0, 500, 200, 500, 200, 500)
            setSound(soundUri, audioAttrs)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        nm.createNotificationChannel(emergencyChannel)
    }

    private fun buildOpenAppIntent(): PendingIntent {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(this, 0, openIntent, flags)
    }

    private fun buildMonitorNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, MONITOR_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("JEJAKKU Aktif Memantau")
            .setContentText("Siaga notifikasi kecelakaan, anti-maling & servis oli")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setContentIntent(buildOpenAppIntent())
            .build()
    }

    private fun showEmergencyNotification(notifId: Int, title: String, message: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, EMERGENCY_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }

        val notif = builder
            .setContentTitle(title)
            .setContentText(message)
            .setStyle(Notification.BigTextStyle().bigText(message))
            .setSmallIcon(R.mipmap.ic_launcher)
            .setAutoCancel(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(buildOpenAppIntent())
            .build()

        nm.notify(notifId, notif)
    }

    private fun pollLoop() {
        while (running.get()) {
            try {
                checkServerAlerts()
            } catch (_: Exception) {
                // Abaikan error jaringan sementara, coba lagi siklus berikutnya
            }
            try {
                Thread.sleep(3000)
            } catch (_: InterruptedException) {
                break
            }
        }
    }

    private fun checkServerAlerts() {
        val conn = (URL(API_URL).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 5000
            readTimeout = 5000
            setRequestProperty("Accept", "application/json")
        }

        try {
            if (conn.responseCode != 200) return
            val body = BufferedReader(InputStreamReader(conn.inputStream)).use { it.readText() }
            val root = JSONObject(body)
            val vehicles = root.optJSONArray("vehicles") ?: return
            if (vehicles.length() == 0) return

            val v = vehicles.getJSONObject(0)
            val name = v.optString("name", "Sepeda Motor")
            val plate = v.optString("plate", "")
            val t = v.optJSONObject("telemetry") ?: return

            val isOnline = t.optBoolean("isOnline", false)
            val crashAlert = t.optBoolean("crashAlert", false)
            val theftAlert = t.optBoolean("theftAlert", false)
            val overspeed = isOnline && t.optBoolean("overspeed", false)
            val oilAlert = t.optBoolean("oilAlert", false)

            // 1. Notifikasi DARURAT KECELAKAAN (muncul di panel atas & layar kunci!)
            if (crashAlert && !prevCrashAlert) {
                val impactG = String.format(Locale.US, "%.2f", t.optDouble("impactG", 0.0))
                val tiltDeg = String.format(Locale.US, "%.0f", t.optDouble("tiltDeg", 0.0))
                showEmergencyNotification(
                    CRASH_NOTIF_ID,
                    "DARURAT! KECELAKAAN TERDETEKSI",
                    "$name ($plate) terdeteksi benturan/terjatuh! Benturan: ${impactG}G | Kemiringan: ${tiltDeg}°. Ketuk untuk cek lokasi!"
                )
            }
            prevCrashAlert = crashAlert

            // 2. Notifikasi BAHAYA ANTI-MALING / PARKIR BERGERAK
            if (theftAlert && !prevTheftAlert) {
                val distM = String.format(Locale.US, "%.0f", t.optDouble("parkingDistM", 0.0))
                showEmergencyNotification(
                    THEFT_NOTIF_ID,
                    "BAHAYA! MOTOR BERGERAK / DICURI",
                    "$name ($plate) bergeser ${distM} meter dari titik parkir terkunci! Ketuk untuk melacak."
                )
            }
            prevTheftAlert = theftAlert

            // 3. Notifikasi BATAS KECEPATAN
            if (overspeed && !prevOverspeed) {
                val spd = String.format(Locale.US, "%.1f", t.optDouble("speedKmh", 0.0))
                val lim = String.format(Locale.US, "%.0f", t.optDouble("speedLimitKmh", 110.0))
                showEmergencyNotification(
                    OVERSPEED_NOTIF_ID,
                    "PERINGATAN BATAS KECEPATAN",
                    "$name melaju ${spd} km/jam (melewati batas ${lim} km/jam)."
                )
            }
            prevOverspeed = overspeed

            // 4. Notifikasi SERVIS OLI 2.000 KM
            if (oilAlert && !prevOilAlert) {
                val oilKm = String.format(Locale.US, "%.1f", t.optDouble("oilKm", 0.0))
                showEmergencyNotification(
                    OIL_NOTIF_ID,
                    "PENGINGAT SERVIS OLI 2.000 KM",
                    "$name telah mencapai jarak tempuh ${oilKm} km. Segera lakukan penggantian oli."
                )
            }
            prevOilAlert = oilAlert
        } finally {
            conn.disconnect()
        }
    }
}
