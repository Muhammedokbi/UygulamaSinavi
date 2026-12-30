package com.mentalityfit.mentality_fit

import android.content.Context
import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Kamera karelerinde vücudu MediaPipe Pose Landmarker ile bulur (telefonun içinde,
 * internetsiz). Her nokta için görüntüdeki yer, görünürlük ve metre cinsinden
 * üç boyutlu yer döner.
 */
class PoseBridge(context: Context, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val app = context.applicationContext
    private val prefs = app.getSharedPreferences("pose_engine", Context.MODE_PRIVATE)
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, "mentality_fit/pose")

    // Yalnızca worker üzerinde kullanılır.
    private var landmarker: PoseLandmarker? = null
    private var gpu = false
    private var pixels = IntArray(0)
    private var bitmap: Bitmap? = null
    private var lastTime = 0L

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "detect" -> run(result) { detect(call) }
            "stop" -> run(result) { close(); null }
            else -> result.notImplemented()
        }
    }

    private fun run(result: MethodChannel.Result, work: () -> Any?) = worker.execute {
        val out = runCatching(work)
        main.post {
            out.fold({ result.success(it) }, {
                Log.w("PoseBridge", "Vücut takibi hatası", it)
                result.error("pose", it.message, null)
            })
        }
    }

    private fun create(useGpu: Boolean): PoseLandmarker {
        val base = BaseOptions.builder()
            .setModelAssetPath("pose_landmarker_full.task")
            .setDelegate(if (useGpu) Delegate.GPU else Delegate.CPU)
            .build()
        return PoseLandmarker.createFromOptions(
            app,
            PoseLandmarker.PoseLandmarkerOptions.builder()
                .setBaseOptions(base)
                .setRunningMode(RunningMode.VIDEO)
                .setNumPoses(1)
                .setMinPoseDetectionConfidence(.5f)
                .setMinPosePresenceConfidence(.5f)
                .setMinTrackingConfidence(.5f)
                .build()
        )
    }

    /**
     * Bazı telefonların ekran kartı sürücüsü uygulamayı kapatabiliyor. İlk GPU
     * karesinden önce iz bırakılır; iz silinmemişse bir daha GPU denenmez.
     */
    private fun ready(): PoseLandmarker = landmarker ?: run {
        val crashed = prefs.getBoolean(GPU_TRYING, false)
        if (crashed) prefs.edit().putBoolean(GPU_BAD, true).putBoolean(GPU_TRYING, false).commit()
        gpu = !prefs.getBoolean(GPU_BAD, false)
        if (gpu) {
            prefs.edit().putBoolean(GPU_TRYING, true).commit()
            runCatching { create(true) }.getOrElse { fallback(); null }
        } else null
    }?.also { landmarker = it } ?: create(false).also { landmarker = it }

    private fun fallback() {
        gpu = false
        prefs.edit().putBoolean(GPU_BAD, true).putBoolean(GPU_TRYING, false).commit()
    }

    private fun detect(call: MethodCall): DoubleArray {
        val w = call.argument<Int>("width")!!
        val h = call.argument<Int>("height")!!
        val rotation = call.argument<Int>("rotation")!!
        val upright = rotation == 90 || rotation == 270
        val outW = if (upright) h else w
        val outH = if (upright) w else h
        if (pixels.size != w * h) pixels = IntArray(w * h)
        Nv21.toArgb(call.argument<ByteArray>("bytes")!!, w, h, call.argument<Int>("stride")!!, rotation, pixels)
        val bmp = bitmap?.takeIf { it.width == outW && it.height == outH }
            ?: Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888).also { bitmap = it }
        bmp.setPixels(pixels, 0, outW, 0, 0, outW, outH)

        val image = BitmapImageBuilder(bmp).build()
        lastTime = maxOf(lastTime + 1, SystemClock.uptimeMillis())
        val engine = ready()
        val found = try {
            engine.detectForVideo(image, lastTime)
        } catch (e: RuntimeException) {
            if (!gpu) throw e
            runCatching { engine.close() }
            fallback()
            landmarker = create(false)
            landmarker!!.detectForVideo(image, lastTime)
        }
        if (gpu && prefs.getBoolean(GPU_TRYING, false)) {
            prefs.edit().putBoolean(GPU_TRYING, false).apply()
        }
        val points = found.landmarks().firstOrNull()
        val world = found.worldLandmarks().firstOrNull()
        if (points == null || world == null) return doubleArrayOf(outW.toDouble(), outH.toDouble())
        val out = DoubleArray(2 + points.size * 6)
        out[0] = outW.toDouble()
        out[1] = outH.toDouble()
        for (i in points.indices) {
            val o = 2 + i * 6
            out[o] = points[i].x().toDouble() * outW
            out[o + 1] = points[i].y().toDouble() * outH
            out[o + 2] = points[i].visibility().orElse(0f).toDouble()
            out[o + 3] = world[i].x().toDouble()
            out[o + 4] = world[i].y().toDouble()
            out[o + 5] = world[i].z().toDouble()
        }
        return out
    }

    private fun close() {
        landmarker?.close()
        landmarker = null
        bitmap = null
        // Kamera ilk kare gelmeden normal yolla kapandı, bu bir çökme değil.
        if (prefs.getBoolean(GPU_TRYING, false)) prefs.edit().putBoolean(GPU_TRYING, false).apply()
    }

    fun onDestroy() {
        channel.setMethodCallHandler(null)
        worker.execute { close() }
        worker.shutdown()
    }

    private companion object {
        const val GPU_TRYING = "gpu_trying"
        const val GPU_BAD = "gpu_bad"
    }
}
