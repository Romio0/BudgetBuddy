package com.example.budget_buddy_flutter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "budgetbuddy/session")
            .setMethodCallHandler { call, result ->
                if (call.method == "getUserId") {
                    result.success(intent.getStringExtra("user_id"))
                } else {
                    result.notImplemented()
                }
            }
    }
}
