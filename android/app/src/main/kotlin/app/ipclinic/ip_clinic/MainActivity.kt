package app.ipclinic.ip_clinic

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.os.Debug
import android.os.Process
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.MethodChannel.Result

class MainActivity : FlutterActivity() {
    private var pendingSaveResult: Result? = null
    private var pendingSaveBytes: ByteArray? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.ipclinic/runtime_metrics")
            .setMethodCallHandler { call, result ->
                if (call.method == "snapshot") {
                    result.success(mapOf("cpuTimeMs" to Process.getElapsedCpuTime(), "pssKb" to Debug.getPss()))
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.ipclinic/handoff")
            .setMethodCallHandler { call, result ->
                if (call.method != "saveProjectFile" || pendingSaveResult != null) {
                    result.error("handoff_busy", "A handoff export is already active.", null)
                    return@setMethodCallHandler
                }
                val args = call.arguments as? Map<*, *>
                val bytes = args?.get("bytes") as? ByteArray
                if (bytes == null) {
                    result.error("handoff_data", "Encrypted project data is missing.", null)
                    return@setMethodCallHandler
                }
                pendingSaveBytes = bytes
                pendingSaveResult = result
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "application/octet-stream"
                    putExtra(Intent.EXTRA_TITLE, "IP Clinic project.ipclinic")
                }
                startActivityForResult(intent, REQUEST_SAVE_HANDOFF)
            }
    }

    @Deprecated("Handled for compatibility with the Flutter activity result flow")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_SAVE_HANDOFF) return
        val result = pendingSaveResult
        val bytes = pendingSaveBytes
        pendingSaveResult = null
        pendingSaveBytes = null
        if (result == null) return
        val uri: Uri? = data?.data
        if (resultCode != RESULT_OK || uri == null || bytes == null) {
            result.success(false)
            return
        }
        try {
            contentResolver.openOutputStream(uri, "w")?.use { it.write(bytes) }
                ?: throw IllegalStateException("Could not open the selected file.")
            result.success(true)
        } catch (error: Exception) {
            result.error("handoff_write", error.message, null)
        }
    }

    companion object { private const val REQUEST_SAVE_HANDOFF = 7712 }
}
