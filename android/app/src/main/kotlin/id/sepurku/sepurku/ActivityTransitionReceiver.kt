package id.sepurku.sepurku

import android.Manifest
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import com.google.android.gms.location.ActivityRecognition
import com.google.android.gms.location.ActivityRecognitionResult
import com.google.android.gms.location.DetectedActivity

/**
 * Menerima pembaruan aktivitas (naik/turun kendaraan) dari Google Play Services
 * dan meneruskannya ke Dart lewat EventChannel "id.sepurku.sepurku/activity".
 */
class ActivityTransitionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val result = ActivityRecognitionResult.extractResult(intent) ?: return
        val detected = result.probableActivities.firstOrNull() ?: return
        val isVehicle = detected.type == DetectedActivity.IN_VEHICLE
        Log.d(TAG, "aktivitas type=${detected.type} confidence=${detected.confidence}")
        MainActivity.emitActivity(
            if (isVehicle) DetectedActivity.IN_VEHICLE else DetectedActivity.ON_FOOT,
            detected.confidence > 50,
            detected.confidence.toFloat()
        )
    }

    companion object {
        private const val TAG = "ActTransition"
        private const val REQUEST_CODE = 2001

        /** Minta Google Play Services mengirim pembaruan aktivitas ke receiver ini. */
        fun register(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                context.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) !=
                    PackageManager.PERMISSION_GRANTED
            ) {
                Log.w(TAG, "Lewati register aktivitas: izin ACTIVITY_RECOGNITION belum diberikan")
                return
            }
            val intent = Intent(context, ActivityTransitionReceiver::class.java)
            val pending = PendingIntent.getBroadcast(
                context, REQUEST_CODE, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            )
            try {
                ActivityRecognition.getClient(context).requestActivityUpdates(10_000L, pending)
            } catch (e: SecurityException) {
                Log.w(TAG, "Gagal register aktivitas: ${e.message}")
            }
        }

        /** Cabut langganan pembaruan aktivitas. */
        fun unregister(context: Context) {
            val intent = Intent(context, ActivityTransitionReceiver::class.java)
            val pending = PendingIntent.getBroadcast(
                context, REQUEST_CODE, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            )
            try {
                ActivityRecognition.getClient(context).removeActivityUpdates(pending)
            } catch (e: SecurityException) {
                Log.w(TAG, "Gagal unregister aktivitas: ${e.message}")
            }
        }
    }
}
