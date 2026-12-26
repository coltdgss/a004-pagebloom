// © 2026 G-SS CO.,LTD
package com.gsslabs.pagebloom

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: required by local_auth (BiometricPrompt).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // FLAG_SECURE while Lock is on (P-020): hides the recent-apps preview and
        // blocks screenshots (AC FN10-03).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.gsslabs.pagebloom/secure")
            .setMethodCallHandler { call, result ->
                if (call.method == "setSecure") {
                    if (call.arguments == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        // A004-CR-044: Speak to write, on-device recognizer only.
        Dictation(this, flutterEngine.dartExecutor.binaryMessenger)
        // A004-CR-046: "Another language" opens the person's own email app with
        // a filled-in request; they read and send it themselves.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.gsslabs.pagebloom/mail")
            .setMethodCallHandler { call, result ->
                if (call.method == "compose") {
                    val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")).apply {
                        putExtra(Intent.EXTRA_EMAIL, arrayOf(call.argument<String>("to")))
                        putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("subject"))
                        putExtra(Intent.EXTRA_TEXT, call.argument<String>("body"))
                    }
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }
        // A004-CR-032: Spaces stop moving while the phone saves battery.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.gsslabs.pagebloom/power")
            .setMethodCallHandler { call, result ->
                if (call.method == "isPowerSaveMode") {
                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(pm.isPowerSaveMode)
                } else {
                    result.notImplemented()
                }
            }
    }
}
