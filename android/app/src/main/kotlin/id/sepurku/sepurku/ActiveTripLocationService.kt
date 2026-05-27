package id.sepurku.sepurku

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.Looper
import android.util.Log
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import id.sepurku.sepurku.R

/**
 * Foreground service pelacakan lokasi saat perjalanan aktif.
 * Posisi diteruskan ke Flutter lewat MethodChannel event stream
 * "id.sepurku.sepurku/location".
 */
class ActiveTripLocationService : Service() {
    private lateinit var fused: FusedLocationProviderClient
    private lateinit var callback: LocationCallback

    override fun onCreate() {
        super.onCreate()
        if (!hasLocationPermission(this)) {
            Log.w(TAG, "Izin lokasi belum diberikan; service tidak dimulai")
            stopSelf()
            return
        }
        fused = LocationServices.getFusedLocationProviderClient(this)
        createChannel()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIF_ID,
                    buildNotification(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                )
            } else {
                startForeground(NOTIF_ID, buildNotification())
            }
        } catch (e: SecurityException) {
            Log.w(TAG, "Gagal mulai foreground location service: ${e.message}")
            stopSelf()
            return
        }
        callback = object : LocationCallback() {
            override fun onLocationResult(result: LocationResult) {
                val loc = result.lastLocation ?: return
                MainActivity.emitLocation(loc.latitude, loc.longitude, loc.accuracy, loc.speed)
            }
        }
        val request = LocationRequest.Builder(UPDATE_INTERVAL_MS)
            .setPriority(LocationRequest.PRIORITY_HIGH_ACCURACY)
            .build()
        try {
            fused.requestLocationUpdates(request, callback, Looper.getMainLooper())
        } catch (e: SecurityException) {
            Log.w(TAG, "Lokasi ditolak: ${e.message}")
            stopSelf()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        if (::callback.isInitialized) {
            try { fused.removeLocationUpdates(callback) } catch (_: Exception) {}
        }
        super.onDestroy()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID, "Perjalanan aktif", NotificationManager.IMPORTANCE_LOW
            )
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle("Sepurku")
            .setContentText("Melacak perjalanan aktif")
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val TAG = "ActiveTripLoc"
        private const val CHANNEL_ID = "sepurku_active_trip"
        private const val NOTIF_ID = 1001
        private const val UPDATE_INTERVAL_MS = 10_000L
        private const val MIN_INTERVAL_MS = 5_000L

        private fun hasLocationPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
            val fine = context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
            val coarse = context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
            return fine || coarse
        }

        fun start(context: Context) {
            if (!hasLocationPermission(context)) {
                Log.w(TAG, "Lewati startForegroundService: izin lokasi belum diberikan")
                return
            }
            val intent = Intent(context, ActiveTripLocationService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, ActiveTripLocationService::class.java))
        }
    }
}
