package Pipe.Buyerapp

import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var speech: TextToSpeech? = null
    private var pendingSpeech: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pipebuyer/menu_speech")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        val text = call.arguments as? String
                        if (text.isNullOrBlank()) {
                            result.error("invalid_text", "Menu text is required", null)
                        } else {
                            stopMenuSpeech()
                            pendingSpeech = result
                            speech = TextToSpeech(this) { status ->
                                runOnUiThread {
                                    if (pendingSpeech === result) {
                                        pendingSpeech = null
                                        val engine = speech
                                        if (status == TextToSpeech.SUCCESS && engine != null &&
                                            engine.setLanguage(Locale.ENGLISH) >= 0 &&
                                            engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "menu") == TextToSpeech.SUCCESS
                                        ) {
                                            result.success(null)
                                        } else {
                                            result.error("unavailable", "Menu audio is unavailable", null)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    "stop" -> {
                        stopMenuSpeech()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun stopMenuSpeech() {
        pendingSpeech?.success(null)
        pendingSpeech = null
        speech?.stop()
        speech?.shutdown()
        speech = null
    }

    override fun onStop() {
        stopMenuSpeech()
        super.onStop()
    }
}
