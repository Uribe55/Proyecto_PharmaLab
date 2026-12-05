package com.example.proyecto_final_movil

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

/** Escribe el CSV en el documento elegido por el usuario. */
internal class ReportFileSaver(private val activity: Activity) {
    private data class Save(val bytes: ByteArray, val result: MethodChannel.Result)

    private var pending: Save? = null

    @Suppress("DEPRECATION")
    fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "saveCsv") {
            result.notImplemented()
            return
        }
        val filename = call.argument<String>("filename")
        val bytes = call.argument<ByteArray>("bytes")
        if (filename == null || !filename.matches(Regex("[a-zA-Z0-9_.-]+\\.csv")) ||
            bytes == null || bytes.isEmpty()
        ) {
            result.error("invalid_csv", "Archivo CSV inválido.", null)
            return
        }
        if (pending != null) {
            result.error("busy", "Ya se está guardando un CSV.", null)
            return
        }

        pending = Save(bytes, result)
        try {
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "text/csv"
                putExtra(Intent.EXTRA_TITLE, filename)
            }
            activity.startActivityForResult(intent, REQUEST_SAVE_CSV)
        } catch (_: ActivityNotFoundException) {
            pending = null
            result.error("no_picker", "Selector de documentos no disponible.", null)
        } catch (_: SecurityException) {
            pending = null
            result.error("no_picker_access", "Sin acceso al selector de documentos.", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, intent: Intent?): Boolean {
        if (requestCode != REQUEST_SAVE_CSV) return false
        val save = pending ?: return true
        if (resultCode != Activity.RESULT_OK) {
            pending = null
            save.result.success(false)
            return true
        }

        val uri = intent?.data
        if (uri == null) {
            pending = null
            save.result.error("no_document", "No se recibió el destino.", null)
            return true
        }

        Thread {
            val saved = try {
                val stream = activity.contentResolver.openOutputStream(uri, "w")
                    ?: throw IOException("No se pudo abrir el documento.")
                stream.use { it.write(save.bytes) }
                true
            } catch (_: IOException) {
                false
            } catch (_: SecurityException) {
                false
            }
            activity.runOnUiThread {
                pending = null
                if (saved) save.result.success(true)
                else save.result.error("write_failed", "No se pudo escribir el CSV.", null)
            }
        }.start()

        return true
    }

    companion object {
        private const val REQUEST_SAVE_CSV = 6271
    }
}
