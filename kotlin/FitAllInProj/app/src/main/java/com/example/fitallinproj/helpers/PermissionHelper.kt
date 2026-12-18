package com.example.fitallinproj.helpers

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

object PermissionHelper {

    private const val REQUEST_ACTIVITY_RECOGNITION = 1001

        fun ensureActivityRecognitionPermission(activity: Activity, onGranted: () -> Unit) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                onGranted
                return
            }
            val granted = ContextCompat.checkSelfPermission(
                activity,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
            if (granted) {
                onGranted()
            } else {
                ActivityCompat.requestPermissions(
                    activity,
                    arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                    REQUEST_ACTIVITY_RECOGNITION
                )
            }
        }

        fun handleActivityRecognitionResult(
            requestCode: Int,
            grantResults: IntArray,
            onGranted: () -> Unit,
            onDenied: (() -> Unit)? = null
        ) {
            if (requestCode != REQUEST_ACTIVITY_RECOGNITION) return
            val granted = grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) onGranted() else onDenied?.invoke()
        }

    }