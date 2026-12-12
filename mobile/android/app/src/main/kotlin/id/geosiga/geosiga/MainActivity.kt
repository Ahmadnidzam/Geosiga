package id.geosiga.geosiga

import android.app.ActivityManager
import android.content.Context
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Level IV alerts raise the alarm stream to max, then restore the user's volume.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "geosiga/alarm_volume")
            .setMethodCallHandler { call, result ->
                val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                when (call.method) {
                    "maximize" -> {
                        val previous = audio.getStreamVolume(AudioManager.STREAM_ALARM)
                        audio.setStreamVolume(
                            AudioManager.STREAM_ALARM,
                            audio.getStreamMaxVolume(AudioManager.STREAM_ALARM),
                            0,
                        )
                        result.success(previous)
                    }
                    "restore" -> {
                        val volume = call.arguments as? Int
                        if (volume == null) {
                            result.error("bad_args", "volume missing", null)
                        } else {
                            audio.setStreamVolume(AudioManager.STREAM_ALARM, volume, 0)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        // Total RAM, to decide whether the offline model can run (peak ~2.5 GB).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "geosiga/memory")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "totalBytes" -> {
                        val info = ActivityManager.MemoryInfo()
                        (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(info)
                        result.success(info.totalMem)
                    }
                    // Wi-Fi or other unmetered network: safe to fetch the 1,2 GB model unasked.
                    "unmetered" -> {
                        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                        val caps = cm.getNetworkCapabilities(cm.activeNetwork)
                        result.success(caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
