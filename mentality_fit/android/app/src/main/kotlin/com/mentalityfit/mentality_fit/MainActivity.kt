package com.mentalityfit.mentality_fit

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tarif: TarifKutusuBridge? = null
    private var pose: PoseBridge? = null
    private var ar: ArBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tarif = TarifKutusuBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        pose = PoseBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        ar = ArBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        ModelBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        TanimaBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        // Bazı telefonlar uygulama kapatılınca alarmı siler; her açılışta yeniden kurulur.
        WorkoutReceiver.schedule(applicationContext)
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
                        WidgetData.save(applicationContext, call.arguments as Map<*, *>)
                        result.success(null)
                    }
                    // Widget'tan ya da bildirimden eklenen bardaklar.
                    "takeWater" -> result.success(WidgetData.takeWater(applicationContext))
                    "reminder" -> {
                        val on = call.arguments as Boolean
                        withNotifications(on, result) { ok -> WaterReceiver.set(applicationContext, on && ok) }
                    }
                    // Gün içindeki dakika; -1 kapatır.
                    "workoutReminder" -> {
                        val at = call.arguments as Int
                        withNotifications(at >= 0, result) { ok -> WorkoutReceiver.set(applicationContext, if (ok) at else -1) }
                    }
                    "workoutTest" -> withNotifications(true, result) { ok -> if (ok) WorkoutReceiver.test(applicationContext) }
                    // Sistemin "ana ekrana ekle" penceresini açar (Android 8+).
                    "pin" -> {
                        val mgr = android.appwidget.AppWidgetManager.getInstance(this)
                        val ok = android.os.Build.VERSION.SDK_INT >= 26 &&
                            mgr.isRequestPinAppWidgetSupported &&
                            mgr.requestPinAppWidget(
                                android.content.ComponentName(
                                    this,
                                    when (call.arguments as? String) {
                                        "water" -> WaterWidget::class.java
                                        "week" -> WeekWidget::class.java
                                        "weight" -> WeightWidget::class.java
                                        "meal" -> MealWidget::class.java
                                        "protein" -> ProteinWidget::class.java
                                        "plan" -> PlanWidget::class.java
                                        "pet" -> PetWidget::class.java
                                        "calendar" -> CalendarWidget::class.java
                                        "day" -> DayWidget::class.java
                                        else -> StreakWidgetProvider::class.java
                                    }
                                ),
                                null, null
                            )
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private var afterPermission: ((Boolean) -> Unit)? = null

    /** Android 13 ve sonrasında önce bildirim izni istenir. */
    private fun withNotifications(on: Boolean, result: MethodChannel.Result, apply: (Boolean) -> Unit) {
        val done = { ok: Boolean ->
            apply(ok)
            result.success(ok)
        }
        val ask = on && android.os.Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) !=
            android.content.pm.PackageManager.PERMISSION_GRANTED
        if (ask) {
            afterPermission?.invoke(false)
            afterPermission = done
            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), REMINDER_REQUEST)
            return
        }
        done(!on || WaterReceiver.allowed(this))
    }

    companion object {
        private const val REMINDER_REQUEST = 7301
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
        pose?.onDestroy()
        pose = null
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        ar?.onActivityResult(requestCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REMINDER_REQUEST) {
            afterPermission?.invoke(WaterReceiver.allowed(this))
            afterPermission = null
            return
        }
        tarif?.onRequestPermissionsResult(requestCode, grantResults)
    }
}
