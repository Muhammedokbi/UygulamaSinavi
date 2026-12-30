package com.mentalityfit.mentality_fit

import android.app.ActivityManager
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Koçun modelini (Bilge) Android'in indirme yöneticisiyle bir kez indirir.
 * Uygulama kapansa da iner, bağlantı kesilirse kaldığı yerden sürer. İnen dosya
 * SHA-256 ile doğrulanmadan kullanılmaz.
 */
class ModelBridge(context: Context, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val app = context.applicationContext
    private val prefs = app.getSharedPreferences("koc_modeli", Context.MODE_PRIVATE)
    private val downloads = app.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private val main = Handler(Looper.getMainLooper())

    init {
        MethodChannel(messenger, "mentality_fit/model").setMethodCallHandler(this)
    }

    private val dir: File? get() = app.getExternalFilesDir(null)
    private val part: File? get() = dir?.let { File(it, PART) }
    private val model: File? get() = dir?.let { File(it, NAME) }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(status())
            "start" -> start(result)
            "cancel" -> {
                removeDownload()
                result.success(null)
            }
            "delete" -> {
                model?.delete()
                removeDownload()
                result.success(null)
            }
            "license" -> try {
                app.startActivity(
                    Intent(Intent.ACTION_VIEW, Uri.parse(LICENSE)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                result.success(null)
            } catch (e: Exception) {
                result.error("license", "Lisans sayfası açılamadı.", null)
            }
            else -> result.notImplemented()
        }
    }

    /** Model yaklaşık 4,2 GB; 8 GB'lık telefonlar toplamı 7 GB'ın biraz üstünde bildirir. */
    private fun fits(): Boolean {
        val info = ActivityManager.MemoryInfo()
        (app.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(info)
        return info.totalMem >= MIN_MEMORY && Build.SUPPORTED_64_BIT_ABIS.contains("arm64-v8a")
    }

    private fun state(name: String, vararg more: Pair<String, Any?>) = mapOf("durum" to name, *more)

    private fun status(): Map<String, Any?> {
        val file = model
        if (file == null || !fits()) return state("uygunDegil")
        if (file.exists()) return state("hazir", "yol" to file.absolutePath)
        if (checking) return state("denetleniyor")
        val id = prefs.getLong(ID, -1)
        if (id < 0) return state("yok", "hata" to takeError())
        downloads.query(DownloadManager.Query().setFilterById(id))?.use { c ->
            if (c.moveToFirst()) {
                fun long(column: String) = c.getLong(c.getColumnIndexOrThrow(column))
                val bytes = arrayOf<Pair<String, Any?>>(
                    "inen" to long(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR).coerceAtLeast(0),
                    "toplam" to long(DownloadManager.COLUMN_TOTAL_SIZE_BYTES).coerceAtLeast(0),
                )
                return when (long(DownloadManager.COLUMN_STATUS).toInt()) {
                    DownloadManager.STATUS_SUCCESSFUL -> {
                        check()
                        state("denetleniyor")
                    }
                    DownloadManager.STATUS_FAILED -> {
                        val reason = long(DownloadManager.COLUMN_REASON).toInt()
                        Log.w(TAG, "İndirme başarısız: $reason")
                        removeDownload()
                        state(
                            "yok", "hata" to
                                if (reason == DownloadManager.ERROR_INSUFFICIENT_SPACE)
                                    "Telefonda yer kalmadı. 5 GB yer açıp yeniden dene."
                                else "İndirme tamamlanamadı. Yeniden dene."
                        )
                    }
                    DownloadManager.STATUS_RUNNING -> state("iniyor", *bytes)
                    else -> state("bekliyor", *bytes)
                }
            }
        }
        // Kullanıcı indirmeyi bildirimden silmiş.
        removeDownload()
        return state("yok")
    }

    private fun start(result: MethodChannel.Result) {
        val folder = dir
        if (folder == null || !fits()) {
            result.error("memory", "Bu telefon modeli çalıştıramıyor.", null)
            return
        }
        if (prefs.getLong(ID, -1) >= 0 || checking || model?.exists() == true) {
            result.success(null)
            return
        }
        part?.delete()
        if (folder.usableSpace < MIN_SPACE) {
            result.error("space", "Yer yetmiyor. Telefonda 5 GB boş yer aç.", null)
            return
        }
        try {
            val id = downloads.enqueue(
                DownloadManager.Request(Uri.parse(URL))
                    .setTitle("MF Koç modeli")
                    .setDescription("MENTALITY FIT")
                    .setAllowedOverMetered(false)
                    .setAllowedOverRoaming(false)
                    .setDestinationInExternalFilesDir(app, null, PART)
            )
            prefs.edit().putLong(ID, id).apply()
            result.success(null)
        } catch (e: Exception) {
            Log.w(TAG, "İndirme başlatılamadı", e)
            result.error("start", "İndirme başlatılamadı. Yeniden dene.", null)
        }
    }

    /** İnen dosyayı doğrular; tutmazsa siler. */
    private fun check() {
        val from = part ?: return
        val to = model ?: return
        checking = true
        worker.execute {
            val ok = try {
                val digest = MessageDigest.getInstance("SHA-256")
                from.inputStream().use { input ->
                    val buffer = ByteArray(1 shl 20)
                    while (true) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        digest.update(buffer, 0, n)
                    }
                }
                digest.digest().joinToString("") { "%02x".format(it) } == SHA256 && from.renameTo(to)
            } catch (e: Exception) {
                Log.w(TAG, "Model doğrulanamadı", e)
                false
            }
            main.post {
                if (!ok) prefs.edit().putString(ERROR, "İnen dosya bozuk çıktı ve silindi. Yeniden dene.").apply()
                // Yeniden adlandırılan dosyaya dokunmaz, yalnızca indirme kaydını siler.
                removeDownload()
                checking = false
            }
        }
    }

    private fun takeError(): String? =
        prefs.getString(ERROR, null)?.also { prefs.edit().remove(ERROR).apply() }

    private fun removeDownload() {
        val id = prefs.getLong(ID, -1)
        if (id >= 0) downloads.remove(id)
        prefs.edit().remove(ID).apply()
        part?.delete()
    }

    companion object {
        private const val TAG = "ModelBridge"
        private const val ID = "indirme"
        private const val ERROR = "hata"
        private const val NAME = "bilge.gguf"
        private const val PART = "bilge.gguf.indirme"
        private const val LICENSE = "https://bilge.gov.tr/license"
        private const val URL =
            "https://huggingface.co/bartowski/OPENZEKA_OpenZeka-Bilge-9B-V1.0-GGUF/resolve/main/" +
                "OPENZEKA_OpenZeka-Bilge-9B-V1.0-Q3_K_S.gguf"
        private const val SHA256 = "e23ecdd61e73486d715251bda791358175527ce7d8bdf56525ca9ddb9e41cf4e"
        private const val MIN_MEMORY = 6_800_000_000L
        private const val MIN_SPACE = 5_000_000_000L

        // Ekran yeniden açılsa da süren doğrulama ikinci kez başlamasın.
        private val worker = Executors.newSingleThreadExecutor()
        @Volatile private var checking = false
    }
}
