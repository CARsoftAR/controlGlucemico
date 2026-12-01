package com.controlglucemico.control_glucemico

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.carsoft.glucocontrol/whatsapp"
        private const val TAG = "WhatsAppPdfShare"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "enviarPdfWhatsApp") {
                    val filePath = call.argument<String>("filePath")
                    val phone = call.argument<String>("phone") ?: ""
                    val message = call.argument<String>("message") ?: ""

                    val sent = enviarPdfWhatsApp(filePath, phone, message)
                    result.success(sent)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun enviarPdfWhatsApp(
        filePath: String?,
        phone: String,
        message: String
    ): Boolean {
        if (filePath.isNullOrEmpty()) {
            Log.w(TAG, "filePath vacío")
            return false
        }

        var normalizedPhone = phone.replace(Regex("[^0-9]"), "")
        if (normalizedPhone.startsWith("0")) {
            normalizedPhone = normalizedPhone.removePrefix("0")
        }
        if (normalizedPhone.length == 10) {
            normalizedPhone = "549$normalizedPhone"
        } else if (normalizedPhone.startsWith("54") &&
            !normalizedPhone.startsWith("549") &&
            normalizedPhone.length == 12
        ) {
            normalizedPhone = "549${normalizedPhone.substring(2)}"
        }

        if (normalizedPhone.isEmpty()) {
            Log.w(TAG, "Teléfono vacío tras normalización")
            return false
        }

        return try {
            val file = File(filePath)
            if (!file.exists()) {
                Log.w(TAG, "Archivo PDF no encontrado: $filePath")
                return false
            }

            val authority = "${applicationContext.packageName}.fileprovider"
            val contentUri: Uri = FileProvider.getUriForFile(this, authority, file)

            val candidatePackages = listOf("com.whatsapp", "com.whatsapp.w4b")
            for (pkg in candidatePackages) {
                if (!isPackageInstalled(pkg)) continue

                try {
                    grantUriPermission(
                        pkg,
                        contentUri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION
                    )

                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "application/pdf"
                        setPackage(pkg)
                        putExtra(Intent.EXTRA_STREAM, contentUri)
                        putExtra(Intent.EXTRA_TEXT, message)
                        putExtra("jid", "$normalizedPhone@s.whatsapp.net")
                        clipData = ClipData.newRawUri("", contentUri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }

                    startActivity(intent)
                    return true
                } catch (e: ActivityNotFoundException) {
                    Log.w(TAG, "No se pudo abrir $pkg: ${e.message}")
                }
            }

            false
        } catch (e: Exception) {
            Log.e(TAG, "Error enviando PDF directo a WhatsApp: ${e.message}", e)
            false
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }
}
