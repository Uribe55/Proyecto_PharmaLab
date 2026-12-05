package com.example.proyecto_final_movil

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val reports = ReportFileSaver(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pharmalab/report_files")
            .setMethodCallHandler(reports::onMethodCall)
    }

    @Deprecated("Compatibilidad con el selector nativo de documentos.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!reports.onActivityResult(requestCode, resultCode, data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
// uribe pesoa eric
//oña alcoba sebastian
//perez torrico sebastian
//justo laura jose francisco
