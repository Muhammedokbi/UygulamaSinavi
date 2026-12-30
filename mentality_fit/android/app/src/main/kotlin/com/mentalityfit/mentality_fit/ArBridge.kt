package com.mentalityfit.mentality_fit

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Handler
import android.os.Looper
import com.google.ar.core.ArCoreApk
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.atan
import kotlin.math.max

/** AR ekranını açar; ARCore olmayan telefonda yedek ekrana telefonun yönünü verir. */
class ArBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private var pending: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())

    init {
        MethodChannel(messenger, "mentality_fit/ar").setMethodCallHandler { call, result ->
            when (call.method) {
                "ac" -> open(call.arguments as Map<*, *>, result, 10)
                "gorus" -> result.success(verticalFov())
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, "mentality_fit/yon").setStreamHandler(Direction(activity))
    }

    /** Destek bilgisi ilk soruda hazır olmayabilir; en çok iki saniye beklenir. */
    private fun open(args: Map<*, *>, result: MethodChannel.Result, tries: Int) {
        val a = try {
            ArCoreApk.getInstance().checkAvailability(activity)
        } catch (_: Exception) {
            return result.success("yok")
        }
        if (a.isTransient && tries > 0) {
            main.postDelayed({ open(args, result, tries - 1) }, 200)
            return
        }
        if (!a.isSupported) return result.success("yok")
        pending?.success("hata")
        pending = result
        activity.startActivityForResult(
            Intent(activity, ArActivity::class.java)
                .putExtra(ArActivity.NAME, args["ad"] as String)
                .putExtra(ArActivity.MOTION, args["hareket"] as String)
                .putExtra(ArActivity.FEMALE, args["kadin"] as Boolean),
            REQUEST
        )
    }

    fun onActivityResult(code: Int, data: Intent?) {
        if (code != REQUEST) return
        pending?.success(data?.getStringExtra(ArActivity.REASON) ?: "tamam")
        pending = null
    }

    /** Arka kameranın dik tutuşta düşey görüş açısı (derece). */
    private fun verticalFov(): Double {
        try {
            val m = activity.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            for (id in m.cameraIdList) {
                val c = m.getCameraCharacteristics(id)
                if (c.get(CameraCharacteristics.LENS_FACING) != CameraCharacteristics.LENS_FACING_BACK) continue
                val size = c.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE) ?: continue
                val focal = c.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)?.firstOrNull() ?: continue
                return Math.toDegrees(2.0 * atan(max(size.width, size.height) / (2.0 * focal)))
            }
        } catch (_: Exception) {
        }
        return 65.0
    }

    /** Telefonun dünyaya göre dönüş matrisi (satır sıralı 9 sayı; X doğu, Y kuzey, Z yukarı). */
    private class Direction(c: Context) : EventChannel.StreamHandler, SensorEventListener {
        private val sensors = c.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        private var sink: EventChannel.EventSink? = null

        override fun onListen(args: Any?, events: EventChannel.EventSink) {
            sink = events
            val s = sensors.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR)
                ?: sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            if (s == null) events.error("yok", null, null)
            else sensors.registerListener(this, s, SensorManager.SENSOR_DELAY_GAME)
        }

        override fun onCancel(args: Any?) {
            sensors.unregisterListener(this)
            sink = null
        }

        override fun onSensorChanged(e: SensorEvent) {
            val r = FloatArray(9)
            SensorManager.getRotationMatrixFromVector(r, e.values)
            sink?.success(DoubleArray(9) { r[it].toDouble() })
        }

        override fun onAccuracyChanged(s: Sensor?, a: Int) {}
    }

    companion object {
        private const val REQUEST = 7302
    }
}
