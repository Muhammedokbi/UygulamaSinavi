package com.mentalityfit.mentality_fit

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.*
import android.os.*
import android.speech.*
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.sqrt

/// Yemek sekmesindeki Tarif Kutusu'nun Android tarafı: ekranı açık tutma, sesli
/// pişirme, video bağlantıları ve ivmeölçer. Sensörler yalnızca sekme açıkken çalışır.
class TarifKutusuBridge(private val activity: Activity, messenger: BinaryMessenger) : SensorEventListener {
    private val channel = MethodChannel(messenger, "tarifkutusu/screen")
    private var speech: SpeechRecognizer? = null
    private var requested = false
    private var active = false
    private var resumed = false
    private var keepOn = false
    private val handler = Handler(Looper.getMainLooper())
    private var lastShake = 0L
    private var lastPeak = 0L
    private var lastFrame = 0L
    private var failures = 0
    private var tiltX = 0.0
    private var tiltY = 0.0
    private val sensors by lazy { activity.getSystemService(Activity.SENSOR_SERVICE) as SensorManager }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "recipeVideo" -> {
                    val url = call.arguments as? String
                    if (url == null || !Regex("""https://www[.]youtube[.]com/watch[?]v=[a-zA-Z0-9_-]{11}""").matches(url)) {
                        result.error("url", "Geçersiz video bağlantısı", null)
                        return@setMethodCallHandler
                    }
                    try {
                        activity.startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url)))
                    } catch (_: android.content.ActivityNotFoundException) {
                        result.error("browser", "Tarayıcı bulunamadı", null)
                        return@setMethodCallHandler
                    }
                }
                "keepOn" -> {
                    keepOn = call.arguments == true
                    updateScreen()
                }
                "active" -> {
                    active = call.arguments == true
                    if (!active) stopVoice()
                    updateScreen()
                    updateSensors()
                }
                "listen" -> if (call.arguments == true) {
                    requested = true
                    failures = 0
                    if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
                        listen()
                    else activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 84)
                } else stopVoice()
                else -> { result.notImplemented(); return@setMethodCallHandler }
            }
            result.success(null)
        }
    }

    private fun updateScreen() {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (keepOn && active) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }
    private fun updateSensors() {
        sensors.unregisterListener(this)
        if (active && resumed) sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let {
            sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME)
        }
    }

    fun onResume() {
        resumed = true
        updateSensors()
    }
    fun onPause() {
        resumed = false
        updateSensors()
    }
    fun onStop() {
        if (requested) stopVoice("Sesli mod durduruldu")
    }
    fun onDestroy() {
        stopVoice()
        channel.setMethodCallHandler(null)
    }
    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    override fun onSensorChanged(event: SensorEvent) {
        val (x,y,z) = event.values
        val now = SystemClock.elapsedRealtime()
        val force = sqrt(x*x+y*y+z*z)
        if (force > 22 && now-lastPeak>120) {
            if (now-lastPeak<650 && now-lastShake>1800) {
                channel.invokeMethod("shuffle",null)
                lastShake=now
            }
            lastPeak=now
        }
        tiltX=0.84*tiltX-0.16*x
        tiltY=0.84*tiltY+0.16*y
        if (now-lastFrame>45) {
            lastFrame=now
            channel.invokeMethod("tilt",listOf(tiltX,tiltY))
        }
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode==84 && requested) {
            if (grantResults.firstOrNull()==PackageManager.PERMISSION_GRANTED) listen()
            else stopVoice("Mikrofon izni verilmedi")
        }
    }
    private fun stopVoice(message:String?=null) {
        requested=false
        handler.removeCallbacksAndMessages(null)
        val old=speech
        speech=null
        old?.cancel()
        old?.destroy()
        if (message!=null) channel.invokeMethod("stopped",message)
    }
    private fun listen() {
        if (!requested) return
        try {
            if (!SpeechRecognizer.isRecognitionAvailable(activity)) {
                stopVoice("Cihazda konuşma tanıma hizmeti bulunamadı")
                return
            }
            if (speech==null) {
                speech=SpeechRecognizer.createSpeechRecognizer(activity)
                val owner=speech
                speech?.setRecognitionListener(object:RecognitionListener {
                    override fun onReadyForSpeech(params:Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rms:Float) {}
                    override fun onBufferReceived(buffer:ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onPartialResults(partial:Bundle?) {}
                    override fun onEvent(eventType:Int,params:Bundle?) {}
                    override fun onError(error:Int) {
                        if (!requested || owner!==speech) return
                        if ((error==SpeechRecognizer.ERROR_NO_MATCH || error==SpeechRecognizer.ERROR_SPEECH_TIMEOUT) && ++failures<4)
                            handler.postDelayed({ listen() },650)
                        else stopVoice(if(failures>=4) "Sesli mod bekleme süresi doldu" else "Ses tanıma açılamadı. Türkçe dil paketini ve bağlantını kontrol et.")
                    }
                    override fun onResults(bundle:Bundle?) {
                        if (!requested || owner!==speech) return
                        failures=0
                        val text=bundle?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                        if (text!=null) channel.invokeMethod("voice",text)
                        handler.postDelayed({ listen() },500)
                    }
                })
            }
            val intent=Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE,"tr-TR")
                .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE,true)
            speech?.startListening(intent)
        } catch (_: Exception) { stopVoice("Ses tanıma kullanılamıyor") }
    }
}
