package com.example.tubes_mobile_rongawi

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // An Android Virtual Device can report a precise GPS fix with isMocked=false.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rongawi/maps")
            .setMethodCallHandler { call, result ->
                if (call.method == "isVirtualDevice") {
                    result.success(Build.HARDWARE in setOf("ranchu", "goldfish"))
                } else {
                    result.notImplemented()
                }
            }
    }
}
