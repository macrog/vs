package com.volleystats.volleyball_stats

import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vs/speech")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "offlineLanguages" -> offlineLanguages(result)
                    "downloadOfflineLanguage" ->
                        downloadOfflineLanguage(call.argument<String>("locale")!!, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun onDeviceSupported() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
        SpeechRecognizer.isOnDeviceRecognitionAvailable(this)

    // What the on-device recogniser has, is downloading and could download; null before Android 13.
    private fun offlineLanguages(result: MethodChannel.Result) {
        if (!onDeviceSupported()) {
            result.success(null)
            return
        }
        val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
        recognizer.checkRecognitionSupport(
            Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH),
            mainExecutor,
            object : RecognitionSupportCallback {
                override fun onSupportResult(support: RecognitionSupport) {
                    recognizer.destroy()
                    result.success(
                        mapOf(
                            "installed" to support.installedOnDeviceLanguages,
                            "pending" to support.pendingOnDeviceLanguages,
                            "supported" to support.supportedOnDeviceLanguages,
                        )
                    )
                }

                override fun onError(error: Int) {
                    recognizer.destroy()
                    result.success(null)
                }
            },
        )
    }

    private fun downloadOfflineLanguage(locale: String, result: MethodChannel.Result) {
        if (!onDeviceSupported()) {
            result.success(false)
            return
        }
        val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
        recognizer.triggerModelDownload(
            Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
        )
        // The request waits for the service to connect; destroying now would drop it.
        Handler(Looper.getMainLooper()).postDelayed({ recognizer.destroy() }, 10_000)
        result.success(true)
    }
}
