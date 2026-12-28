package com.huzaifawaheed.haqsathi

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Asks other apps of the phone for something and hands their answer to Dart.
 * So HaqSathi needs no permission for it.
 */
class OtherApps(private val activity: Activity) {
    private val speechRequest = 7432
    private var speech: MethodChannel.Result? = null

    fun listenTo(messenger: BinaryMessenger) {
        // The phone's speech recognition records and gives back only the words.
        MethodChannel(messenger, "haqsathi/speech").setMethodCallHandler { call, result ->
            if (call.method != "listen") {
                result.notImplemented()
            } else if (speech != null) {
                result.error("unavailable", "Already listening", null)
            } else {
                val language = call.argument<String>("language")
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                    .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    .putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
                    .putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, language)
                    .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                speech = result
                try {
                    @Suppress("DEPRECATION")
                    activity.startActivityForResult(intent, speechRequest)
                } catch (_: ActivityNotFoundException) {
                    speech = null
                    result.error("unavailable", "No speech recognition", null)
                }
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != speechRequest) return
        val reply = speech
        speech = null
        when (resultCode) {
            Activity.RESULT_OK ->
                reply?.success(data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull())
            Activity.RESULT_CANCELED, RecognizerIntent.RESULT_NO_MATCH -> reply?.success(null)
            else -> reply?.error("unavailable", "Speech recognition failed", null)
        }
    }

    fun onDestroy() {
        speech?.success(null)
        speech = null
    }
}
