package com.mentalityfit.mentality_fit

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.graphics.Rect
import android.media.ExifInterface
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.nio.FloatBuffer
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.zip.GZIPInputStream
import kotlin.math.abs
import kotlin.math.min

/**
 * Kamera bölümünün gözleri: tabaktaki yiyecekler, Türk yemekleri, paket ve fiş
 * yazıları. Fotoğraflar telefonda işlenir, hiçbir yere gönderilmez.
 * Modeller ve ön işleme VitaFit projesinden (github.com/Adaptorium/VitaFit).
 */
class TanimaBridge(private val activity: Activity, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val app = activity.applicationContext
    private val main = Handler(Looper.getMainLooper())
    private val yemekModeli = File(app.filesDir, "turk-yemekleri.onnx")

    init {
        MethodChannel(messenger, "mentality_fit/tanima").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "tabak" -> work(result) { tabak(foto(call.arguments as String)) }
            "yemek" -> work(result) { yemek(foto(call.arguments as String)) }
            "yazi" -> work(result) { yazi(call.arguments as String) }
            "modelDurumu" -> result.success(
                mapOf(
                    "durum" to if (yemekModeli.exists()) "hazir" else if (iniyor) "iniyor" else "yok",
                    "oran" to oran, "hata" to hata
                )
            )
            "modelIndir" -> {
                indir()
                result.success(null)
            }
            "baglantiAc" -> try {
                val uri = Uri.parse(call.arguments as String)
                require(uri.scheme == "http" || uri.scheme == "https")
                activity.startActivity(Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE))
                result.success(true)
            } catch (_: Exception) {
                result.success(false)
            }
            else -> result.notImplemented()
        }
    }

    private fun work(result: MethodChannel.Result, job: () -> Any) = worker.execute {
        try {
            val out = job()
            main.post { result.success(out) }
        } catch (e: Throwable) {
            Log.w(TAG, "Fotoğraf işlenemedi", e)
            main.post { result.error("tanima", e.message, null) }
        }
    }

    /** Fotoğrafı, çekildiği yöne çevrilmiş olarak açar. */
    private fun foto(path: String): Bitmap {
        val b = requireNotNull(BitmapFactory.decodeFile(path)) { "Fotoğraf açılamadı" }
        val derece = when (ExifInterface(path).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)) {
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f
            ExifInterface.ORIENTATION_ROTATE_180 -> 180f
            ExifInterface.ORIENTATION_ROTATE_270 -> 270f
            else -> return b
        }
        return Bitmap.createBitmap(b, 0, 0, b.width, b.height, Matrix().apply { postRotate(derece) }, true)
    }

    /** Fotoğrafı modelin girişine (1, 3, boy, boy) çevirir. */
    private fun <T> calistir(
        s: OrtSession, b: Bitmap, boy: Int, orta: FloatArray, sapma: FloatArray, oku: (OnnxTensor) -> T
    ): T {
        val n = boy * boy
        val px = IntArray(n)
        Bitmap.createScaledBitmap(b, boy, boy, true).getPixels(px, 0, boy, 0, 0, boy, boy)
        val x = FloatArray(3 * n)
        for (i in 0 until n) for (c in 0..2) {
            x[i + c * n] = (((px[i] shr (16 - 8 * c)) and 255) / 255f - orta[c]) / sapma[c]
        }
        val shape = longArrayOf(1, 3, boy.toLong(), boy.toLong())
        return OnnxTensor.createTensor(OrtEnvironment.getEnvironment(), FloatBuffer.wrap(x), shape).use { t ->
            s.run(mapOf("rgb" to t)).use { oku(it[0] as OnnxTensor) }
        }
    }

    /** Sınıf başına piksel sayısı. */
    private fun tabak(b: Bitmap): List<Int> {
        val s = tabakOturumu ?: oturum { env, o ->
            env.createSession(app.assets.open("tabak.onnx").use { it.readBytes() }, o)
        }.also { tabakOturumu = it }
        return calistir(s, b, 512, floatArrayOf(.485f, .456f, .406f), floatArrayOf(.229f, .224f, .225f)) { t ->
            val say = IntArray(104)
            val m = t.intBuffer
            while (m.hasRemaining()) say[m.get()]++
            say.toList()
        }
    }

    private fun yemek(b: Bitmap): List<Double> {
        val s = yemekOturumu ?: oturum { env, o -> env.createSession(yemekModeli.absolutePath, o) }
            .also { yemekOturumu = it }
        val yarim = floatArrayOf(.5f, .5f, .5f)
        return calistir(s, b, 224, yarim, yarim) { t ->
            val f = t.floatBuffer
            List(f.remaining()) { f.get().toDouble() }
        }
    }

    private fun oturum(ac: (OrtEnvironment, OrtSession.SessionOptions) -> OrtSession): OrtSession =
        OrtSession.SessionOptions().use {
            it.setIntraOpNumThreads(3)
            ac(OrtEnvironment.getEnvironment(), it)
        }

    /** Fotoğraftaki yazı; aynı hizadaki parçalar (ürün adı ve fiyatı) tek satır olur. */
    private fun yazi(path: String): String {
        val okuyucu = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        try {
            val text = Tasks.await(okuyucu.process(InputImage.fromFilePath(app, Uri.fromFile(File(path)))))
            val parca = text.textBlocks.flatMap { it.lines }
                .mapNotNull { l -> l.boundingBox?.let { it to l.text } }
                .sortedBy { it.first.centerY() }
            val satirlar = mutableListOf<MutableList<Pair<Rect, String>>>()
            for (p in parca) {
                val son = satirlar.lastOrNull()?.last()?.first
                if (son != null && abs(son.centerY() - p.first.centerY()) <= min(son.height(), p.first.height()) * .55) {
                    satirlar.last().add(p)
                } else {
                    satirlar.add(mutableListOf(p))
                }
            }
            return satirlar.joinToString("\n") { s -> s.sortedBy { it.first.left }.joinToString(" ") { it.second } }
        } finally {
            okuyucu.close()
        }
    }

    /** Türk yemekleri modelini bir kez indirir; SHA-256 tutmazsa kullanmaz. */
    private fun indir() {
        if (iniyor || yemekModeli.exists()) return
        iniyor = true
        hata = null
        oran = 0.0
        indirici.execute {
            val gecici = File(app.filesDir, "turk-yemekleri.indirme")
            try {
                val c = URL(MODEL_URL).openConnection() as HttpURLConnection
                c.connectTimeout = 20_000
                c.readTimeout = 30_000
                c.setRequestProperty("Accept-Encoding", "identity")
                try {
                    if (c.responseCode != 200) throw java.io.IOException("HTTP ${c.responseCode}")
                    val ozet = MessageDigest.getInstance("SHA-256")
                    var yazilan = 0L
                    GZIPInputStream(c.inputStream.buffered(1 shl 16)).use { giris ->
                        gecici.outputStream().use { cikis ->
                            val tampon = ByteArray(1 shl 16)
                            while (true) {
                                val n = giris.read(tampon)
                                if (n < 0) break
                                ozet.update(tampon, 0, n)
                                cikis.write(tampon, 0, n)
                                yazilan += n
                                oran = yazilan.toDouble() / MODEL_BOYU
                            }
                        }
                    }
                    val tuttu = ozet.digest().joinToString("") { "%02x".format(it) } == MODEL_SHA256
                    if (!tuttu || !gecici.renameTo(yemekModeli)) throw java.io.IOException("Dosya doğrulanamadı")
                } finally {
                    c.disconnect()
                }
            } catch (e: Exception) {
                Log.w(TAG, "Model indirilemedi", e)
                gecici.delete()
                hata = "İndirme tamamlanamadı. İnterneti kontrol edip yeniden dene."
            } finally {
                iniyor = false
            }
        }
    }

    companion object {
        private const val TAG = "TanimaBridge"
        private const val MODEL_URL =
            "https://raw.githubusercontent.com/Muhammedokbi/UygulamaSinavi/main/model/turk-yemekleri.onnx.gz"
        private const val MODEL_BOYU = 88_704_736L
        private const val MODEL_SHA256 = "37f718c24f67c1d42b825a9493ffdab56d5c48f40a6aecd636c40014370e1be0"

        // Ekran yeniden kurulsa da model ikinci kez açılmasın, indirme ikinci kez başlamasın.
        private val worker = Executors.newSingleThreadExecutor()
        private val indirici = Executors.newSingleThreadExecutor()
        private var tabakOturumu: OrtSession? = null
        private var yemekOturumu: OrtSession? = null
        @Volatile private var iniyor = false
        @Volatile private var oran = 0.0
        @Volatile private var hata: String? = null
    }
}
