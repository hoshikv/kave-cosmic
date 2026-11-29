package com.kave.cosmic.kave_cosmic

import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.kave.cosmic/coloros_power"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPowerMode" -> {
                        result.success(readColorOsPowerMode())
                    }
                    "setPowerMode" -> {
                        val mode = call.argument<String>("mode") ?: "balanced"
                        result.success(writeColorOsPowerMode(mode))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun readColorOsPowerMode(): String {
        val cr = applicationContext.contentResolver
        val lowPower = Settings.Global.getInt(cr, "low_power", 0) == 1
        if (lowPower) return "battery"
        val gtMode = Settings.System.getInt(cr, "gt_mode_state_setting", 0) == 1
        if (gtMode) return "pro_gamer"
        val highPerf = Settings.System.getInt(cr, "high_performance_mode_on", 0) == 1
        if (highPerf) return "performance"
        return "balanced"
    }

    private fun writeColorOsPowerMode(mode: String): Boolean {
        val cr = applicationContext.contentResolver
        return try {
            Settings.System.putInt(cr, "high_performance_mode_on_when_shutdown", 0)
            when (mode) {
                "battery" -> {
                    Settings.Global.putInt(cr, "low_power", 1)
                    Settings.System.putInt(cr, "high_performance_mode_on", 0)
                    Settings.System.putInt(cr, "gt_mode_state_setting", 0)
                }
                "performance" -> {
                    Settings.Global.putInt(cr, "low_power", 0)
                    Settings.System.putInt(cr, "high_performance_mode_on", 1)
                    Settings.System.putInt(cr, "gt_mode_state_setting", 0)
                }
                "pro_gamer" -> {
                    Settings.Global.putInt(cr, "low_power", 0)
                    Settings.System.putInt(cr, "high_performance_mode_on", 1)
                    Settings.System.putInt(cr, "gt_mode_state_setting", 1)
                }
                else -> {
                    Settings.Global.putInt(cr, "low_power", 0)
                    Settings.System.putInt(cr, "high_performance_mode_on", 0)
                    Settings.System.putInt(cr, "gt_mode_state_setting", 0)
                }
            }
            true
        } catch (_: SecurityException) {
            false
        } catch (_: Throwable) {
            false
        }
    }
}
