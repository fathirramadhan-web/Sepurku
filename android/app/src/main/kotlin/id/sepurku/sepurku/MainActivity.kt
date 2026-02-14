package id.sepurku.sepurku

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "id.sepurku.sepurku/core"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Catatan: Rust core dimuat via Dart FFI (DynamicLibrary.open), bukan
        // System.loadLibrary di sini. Kalau kita load di static init, aplikasi
        // crash saat libsepurku_core.so belum ada di jniLibs.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCacheDir" -> result.success(applicationContext.cacheDir.absolutePath)
                    "getAppVersion" -> result.success("0.1.0")
                    else -> result.notImplemented()
                }
            }
    }
}
