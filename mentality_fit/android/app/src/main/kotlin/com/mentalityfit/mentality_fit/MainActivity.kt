package com.mentalityfit.mentality_fit

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tarif: TarifKutusuBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tarif = TarifKutusuBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        // Uygulamanın özel veri klasörünü Dart tarafına verir (kayıt dosyası için).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mentality_fit/storage")
            .setMethodCallHandler { call, result ->
                if (call.method == "filesDir") result.success(filesDir.absolutePath)
                else result.notImplemented()
            }
        // Ana ekran widget'ını günceller.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mentality_fit/widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        StreakWidgetProvider.save(applicationContext, call.arguments as Map<*, *>)
                        result.success(null)
                    }
                    // Sistemin "ana ekrana ekle" penceresini açar (Android 8+).
                    "pin" -> {
                        val mgr = android.appwidget.AppWidgetManager.getInstance(this)
                        val ok = android.os.Build.VERSION.SDK_INT >= 26 &&
                            mgr.isRequestPinAppWidgetSupported &&
                            mgr.requestPinAppWidget(
                                android.content.ComponentName(this, StreakWidgetProvider::class.java),
                                null, null
                            )
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        tarif?.onResume()
    }

    override fun onPause() {
        tarif?.onPause()
        super.onPause()
    }

    override fun onStop() {
        tarif?.onStop()
        super.onStop()
    }

    override fun onDestroy() {
        tarif?.onDestroy()
        tarif = null
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        tarif?.onRequestPermissionsResult(requestCode, grantResults)
    }
}
