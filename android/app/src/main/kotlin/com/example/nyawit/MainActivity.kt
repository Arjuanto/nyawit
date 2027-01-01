package com.example.nyawit

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var menungguIzin: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val pembaruan = Pembaruan(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nyawit/pembaruan").setMethodCallHandler { call, result ->
            when (call.method) {
                "keadaan" -> result.success(pembaruan.keadaan(call.arguments()))
                "bukaIzin" -> {
                    menungguIzin = result
                    @Suppress("DEPRECATION")
                    startActivityForResult(pembaruan.layarIzin(), KODE_IZIN)
                }
                "unduh" -> {
                    pembaruan.unduh(call.argument("versi")!!, call.argument("url")!!, call.argument("kuota")!!)
                    result.success(null)
                }
                "pasang" -> {
                    pembaruan.pasang(call.arguments()!!)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == KODE_IZIN) {
            menungguIzin?.success(null)
            menungguIzin = null
        }
    }

    private companion object {
        const val KODE_IZIN = 7301
    }
}
