package com.vpn.mytunnel

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingImport: String? = null

    private fun handleIntent(i: Intent?) {
        if (i == null || i.action != Intent.ACTION_VIEW) return
        val uri = i.data ?: return
        try {
            contentResolver.openInputStream(uri)?.use { s ->
                val bytes = s.readBytes()
                if (bytes.size <= 2_000_000) pendingImport = String(bytes, Charsets.UTF_8)
            }
        } catch (e: Exception) {
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mytunnel/vpn")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeImport" -> {
                        val v = pendingImport
                        pendingImport = null
                        result.success(v)
                    }
                    "pkg" -> result.success(packageName)
                    "apkPath" -> result.success(applicationInfo.sourceDir)
                    "hwid" -> result.success(
                        android.provider.Settings.Secure.getString(
                            contentResolver, android.provider.Settings.Secure.ANDROID_ID
                        ) ?: ""
                    )
                    "isWifi" -> {
                        val cm = getSystemService(android.content.Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
                        var wifi = false
                        try {
                            if (android.os.Build.VERSION.SDK_INT >= 23) {
                                val caps = cm.getNetworkCapabilities(cm.activeNetwork)
                                wifi = caps != null && caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI)
                            } else {
                                @Suppress("DEPRECATION")
                                wifi = cm.activeNetworkInfo?.type == android.net.ConnectivityManager.TYPE_WIFI
                            }
                        } catch (e: Exception) {
                        }
                        result.success(wifi)
                    }
                    "isRooted" -> {
                        val paths = arrayOf(
                            "/system/bin/su", "/system/xbin/su", "/sbin/su", "/system/su",
                            "/system/app/Superuser.apk", "/data/local/xbin/su", "/data/local/bin/su",
                            "/su/bin/su", "/system/sd/xbin/su", "/magisk/.core/bin/su"
                        )
                        result.success(paths.any { java.io.File(it).exists() })
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
