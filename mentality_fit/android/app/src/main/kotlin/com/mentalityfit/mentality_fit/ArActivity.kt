package com.mentalityfit.mentality_fit

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowManager
import android.webkit.JavascriptInterface
import android.webkit.WebView
import android.widget.FrameLayout
import android.widget.TextView
import com.google.ar.core.Anchor
import com.google.ar.core.ArCoreApk
import com.google.ar.core.Config
import com.google.ar.core.Coordinates2d
import com.google.ar.core.Frame
import com.google.ar.core.Plane
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import java.util.concurrent.atomic.AtomicReference
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import kotlin.math.atan2

/**
 * Hareketi yapan karakteri odanın zeminine koyar. Kamera ve zemin ARCore'dan,
 * karakter uygulamanın kendi 3D sahnesinden (assets/hareket) gelir: sahne
 * saydam bir WebView'dir ve her karede kameranın yerini alır.
 */
class ArActivity : Activity(), GLSurfaceView.Renderer {
    private lateinit var gl: GLSurfaceView
    private lateinit var web: WebView
    private lateinit var hint: TextView
    private var session: Session? = null
    private var installAsked = false

    @Volatile private var ready = false
    @Volatile private var jsBusy = false
    private val tap = AtomicReference<FloatArray?>()

    // Yalnızca çizim iş parçacığında kullanılır.
    private var anchor: Anchor? = null
    private var facing = 0f
    private var texture = 0
    private var program = 0
    private var width = 1
    private var height = 1
    private var resized = false
    private val ndc = floats(-1f, -1f, 1f, -1f, -1f, 1f, 1f, 1f)
    private val uv = floats(0f, 0f, 0f, 0f, 0f, 0f, 0f, 0f)
    private val view = FloatArray(16)
    private val proj = FloatArray(16)

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val name = intent.getStringExtra(NAME).orEmpty()
        val motion = intent.getStringExtra(MOTION).orEmpty()
        val body = if (intent.getBooleanExtra(FEMALE, false)) "f" else "m"

        gl = GLSurfaceView(this).apply {
            preserveEGLContextOnPause = true
            setEGLContextClientVersion(2)
            setRenderer(this@ArActivity)
            renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
        }
        web = WebView(this).apply {
            setBackgroundColor(Color.TRANSPARENT)
            settings.javaScriptEnabled = true
            addJavascriptInterface(object {
                @JavascriptInterface
                fun postMessage(m: String) {
                    when {
                        m == "kuruldu" -> runOnUiThread { web.evaluateJavascript("MF.ac('$motion','$body','#383838')", null) }
                        m == "hazir" -> ready = true
                        m == "hata" -> runOnUiThread { fail("sahne", null) }
                        m.startsWith("dokun,") -> {
                            val p = m.split(",").drop(1).mapNotNull { it.toFloatOrNull() }
                            if (p.size == 2) tap.set(floatArrayOf(p[0], p[1]))
                        }
                    }
                }
            }, "Hareket")
            loadUrl("file:///android_asset/flutter_assets/assets/hareket/index.html#ar")
        }
        hint = label(
            "Telefonu yavaşça yere doğru gezdir\n\nAR, Google Play AR Hizmetleri ile çalışır (Google Gizlilik Politikası: policies.google.com/privacy)"
        )
        val close = label("Kapat").apply { setOnClickListener { finish() } }
        val slow = label("Yavaş çekim")
        slow.setOnClickListener {
            val on = !slow.isSelected
            slow.isSelected = on
            slow.text = if (on) "Normal hız" else "Yavaş çekim"
            web.evaluateJavascript("MF.hiz(${if (on) 0.4 else 1})", null)
        }
        val overlay = FrameLayout(this).apply {
            addView(label(name).apply { background = null }, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.TOP or Gravity.CENTER_HORIZONTAL))
            addView(close, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.TOP or Gravity.START))
            addView(slow, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.TOP or Gravity.END))
            addView(hint, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL))
            val m = dp(12)
            setPadding(m, m, m, m)
            setOnApplyWindowInsetsListener { v, i ->
                @Suppress("DEPRECATION")
                v.setPadding(m, m + i.systemWindowInsetTop, m, m + i.systemWindowInsetBottom)
                i
            }
        }
        setContentView(FrameLayout(this).apply {
            listOf<View>(gl, web, overlay).forEach { addView(it, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT)) }
        })
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun label(t: String) = TextView(this).apply {
        text = t
        textSize = 16f
        setTextColor(Color.WHITE)
        gravity = Gravity.CENTER
        minHeight = dp(48)
        setPadding(dp(16), dp(8), dp(16), dp(8))
        background = GradientDrawable().apply {
            setColor(0xB3000000.toInt())
            cornerRadius = dp(24).toFloat()
        }
    }

    override fun onResume() {
        super.onResume()
        if (isFinishing) return
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(Manifest.permission.CAMERA), 1)
            return
        }
        try {
            if (session == null) {
                // Telefonda "AR için Google Play Hizmetleri" yoksa Play Store'dan kurdurur.
                if (ArCoreApk.getInstance().requestInstall(this, !installAsked) ==
                    ArCoreApk.InstallStatus.INSTALL_REQUESTED
                ) {
                    installAsked = true
                    return
                }
                session = Session(this).also { s ->
                    s.configure(Config(s).apply {
                        planeFindingMode = Config.PlaneFindingMode.HORIZONTAL
                        updateMode = Config.UpdateMode.LATEST_CAMERA_IMAGE
                        focusMode = Config.FocusMode.AUTO
                        lightEstimationMode = Config.LightEstimationMode.DISABLED
                    })
                }
            }
            session?.resume()
            gl.onResume()
            web.onResume()
        } catch (e: Exception) {
            fail("oturum", e)
        }
    }

    override fun onPause() {
        super.onPause()
        gl.onPause()
        web.onPause()
        session?.pause()
    }

    override fun onDestroy() {
        session?.close()
        session = null
        web.destroy()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        // İzin verildiyse onResume yeniden çalışır.
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            setResult(RESULT_CANCELED, Intent().putExtra(REASON, "izin"))
            finish()
        }
    }

    /** AR açılamadı; uygulama kameralı yedek ekranı açar. */
    private fun fail(where: String, e: Exception?) {
        Log.w("ArActivity", where, e)
        if (isFinishing) return
        setResult(RESULT_CANCELED, Intent().putExtra(REASON, "hata"))
        finish()
    }

    // ---- Kamera görüntüsü ve zemin

    override fun onSurfaceCreated(unused: GL10?, config: EGLConfig?) {
        val ids = IntArray(1)
        GLES20.glGenTextures(1, ids, 0)
        texture = ids[0]
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, texture)
        for ((k, v) in listOf(
            GLES20.GL_TEXTURE_WRAP_S to GLES20.GL_CLAMP_TO_EDGE, GLES20.GL_TEXTURE_WRAP_T to GLES20.GL_CLAMP_TO_EDGE,
            GLES20.GL_TEXTURE_MIN_FILTER to GLES20.GL_LINEAR, GLES20.GL_TEXTURE_MAG_FILTER to GLES20.GL_LINEAR,
        )) GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, k, v)
        program = GLES20.glCreateProgram()
        for ((type, src) in listOf(GLES20.GL_VERTEX_SHADER to VERTEX, GLES20.GL_FRAGMENT_SHADER to FRAGMENT)) {
            val s = GLES20.glCreateShader(type)
            GLES20.glShaderSource(s, src)
            GLES20.glCompileShader(s)
            GLES20.glAttachShader(program, s)
        }
        GLES20.glLinkProgram(program)
        resized = true
    }

    override fun onSurfaceChanged(unused: GL10?, w: Int, h: Int) {
        width = w
        height = h
        resized = true
        GLES20.glViewport(0, 0, w, h)
    }

    override fun onDrawFrame(unused: GL10?) {
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT)
        val s = session ?: return
        try {
            if (resized) {
                @Suppress("DEPRECATION")
                s.setDisplayGeometry(windowManager.defaultDisplay.rotation, width, height)
                resized = false
            }
            s.setCameraTextureName(texture)
            val frame = s.update()
            if (frame.timestamp == 0L) return
            drawCamera(frame)
            place(frame)
            send(frame)
        } catch (e: Exception) {
            // Uygulama arka plana geçerken tek tük kare kaçabilir.
            Log.w("ArActivity", "kare", e)
        }
    }

    private fun drawCamera(frame: Frame) {
        ndc.position(0)
        uv.position(0)
        frame.transformCoordinates2d(
            Coordinates2d.OPENGL_NORMALIZED_DEVICE_COORDINATES, ndc, Coordinates2d.TEXTURE_NORMALIZED, uv
        )
        ndc.position(0)
        uv.position(0)
        GLES20.glUseProgram(program)
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, texture)
        GLES20.glUniform1i(GLES20.glGetUniformLocation(program, "t"), 0)
        for ((name, data) in listOf("p" to ndc, "c" to uv)) {
            val at = GLES20.glGetAttribLocation(program, name)
            GLES20.glEnableVertexAttribArray(at)
            GLES20.glVertexAttribPointer(at, 2, GLES20.GL_FLOAT, false, 0, data)
        }
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
    }

    /** Zemin bulununca karakteri ekranın ortasının altına koyar; dokunulan yere taşır. */
    private fun place(frame: Frame) {
        if (!ready || frame.camera.trackingState != TrackingState.TRACKING) return
        val at = tap.getAndSet(null)
        if (anchor != null && at == null) return
        val (x, y) = at ?: floatArrayOf(0.5f, 0.62f)
        val hit = frame.hitTest(x * width, y * height).firstOrNull {
            val t = it.trackable
            t is Plane && t.type == Plane.Type.HORIZONTAL_UPWARD_FACING && t.isPoseInPolygon(it.hitPose) &&
                it.distance in 0.8f..8f
        } ?: return
        val first = anchor == null
        anchor?.detach()
        anchor = hit.createAnchor()
        val cam = frame.camera.pose
        facing = atan2(cam.tx() - hit.hitPose.tx(), cam.tz() - hit.hitPose.tz())
        if (first) runOnUiThread { hint.text = "Yere dokun: taşı. Sürükle: döndür. İki parmak: boy" }
    }

    private fun send(frame: Frame) {
        val a = anchor ?: return
        if (jsBusy || frame.camera.trackingState != TrackingState.TRACKING || a.trackingState != TrackingState.TRACKING) return
        frame.camera.getViewMatrix(view, 0)
        frame.camera.getProjectionMatrix(proj, 0, 0.1f, 30f)
        val p = a.pose
        val js = "MF.ar([${view.joinToString()}],[${proj.joinToString()}],${p.tx()},${p.ty()},${p.tz()},$facing)"
        jsBusy = true
        runOnUiThread {
            if (isDestroyed) return@runOnUiThread
            web.evaluateJavascript(js) { jsBusy = false }
        }
    }

    private fun floats(vararg v: Float): FloatBuffer =
        ByteBuffer.allocateDirect(v.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer().apply {
            put(v)
            position(0)
        }

    companion object {
        const val NAME = "ad"
        const val MOTION = "hareket"
        const val FEMALE = "kadin"
        const val REASON = "neden"
        private const val VERTEX =
            "attribute vec4 p; attribute vec2 c; varying vec2 v; void main() { gl_Position = p; v = c; }"
        private const val FRAGMENT =
            "#extension GL_OES_EGL_image_external : require\n" +
                "precision mediump float; varying vec2 v; uniform samplerExternalOES t;" +
                "void main() { gl_FragColor = texture2D(t, v); }"
    }
}
