package com.deteriorando.detium

import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.deteriorando.detium/update",
        ).setMethodCallHandler { call, result ->
            if (call.method == "verifyApk") {
                val path = call.argument<String>("path")
                if (path == null) {
                    result.success(mapOf("ok" to false, "error" to "invalid"))
                    return@setMethodCallHandler
                }
                Thread {
                    val response = try {
                        verifyApk(path)
                    } catch (_: Exception) {
                        mapOf("ok" to false, "error" to "invalid")
                    }
                    Handler(Looper.getMainLooper()).post { result.success(response) }
                }.start()
            } else {
                result.notImplemented()
            }
        }
    }

    private fun verifyApk(path: String): Map<String, Any> {
        val packageManager = applicationContext.packageManager
        val archive = archiveInfo(packageManager, path)
            ?: return mapOf("ok" to false, "error" to "invalid")
        val installed = installedInfo(packageManager)
            ?: return mapOf("ok" to false, "error" to "invalid")
        if (archive.packageName != packageName) {
            return mapOf("ok" to false, "error" to "package")
        }
        if (archiveVersionCode(archive) <= archiveVersionCode(installed)) {
            return mapOf("ok" to false, "error" to "version")
        }
        val archiveSignatures = signerDigests(archive)
        val installedSignatures = signerDigests(installed)
        if (
            archiveSignatures.isEmpty() ||
            installedSignatures.isEmpty() ||
            archiveSignatures != installedSignatures
        ) {
            return mapOf("ok" to false, "error" to "signature")
        }
        return mapOf("ok" to true)
    }

    @Suppress("DEPRECATION")
    private fun archiveInfo(packageManager: PackageManager, path: String): PackageInfo? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageManager.getPackageArchiveInfo(
                path,
                PackageManager.GET_SIGNING_CERTIFICATES,
            )
        } else {
            packageManager.getPackageArchiveInfo(path, PackageManager.GET_SIGNATURES)
        }
    }

    @Suppress("DEPRECATION")
    private fun installedInfo(packageManager: PackageManager): PackageInfo? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
        } else {
            packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
        }
    }

    @Suppress("DEPRECATION")
    private fun archiveVersionCode(info: PackageInfo): Long {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            info.versionCode.toLong()
        }
    }

    @Suppress("DEPRECATION")
    private fun signerDigests(info: PackageInfo): Set<String> {
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            info.signatures
        } ?: return emptySet()
        return signatures.map { signature ->
            MessageDigest.getInstance("SHA-256")
                .digest(signature.toByteArray())
                .joinToString("") { byte -> "%02x".format(byte) }
        }.toSet()
    }
}
