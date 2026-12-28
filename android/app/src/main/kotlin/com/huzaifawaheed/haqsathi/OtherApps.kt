package com.huzaifawaheed.haqsathi

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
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
    private val fileRequest = 7433
    private var file: MethodChannel.Result? = null
    private var shareTitle: String? = null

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
        // A PDF or a picture goes from one app to another. HaqSathi only
        // passes on its address and does not read it.
        MethodChannel(messenger, "haqsathi/files").setMethodCallHandler { call, result ->
            if (call.method != "share") {
                result.notImplemented()
            } else if (file != null) {
                result.error("unavailable", "Already choosing", null)
            } else {
                val intent = Intent(Intent.ACTION_GET_CONTENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType("*/*")
                    .putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/pdf", "image/*"))
                file = result
                shareTitle = call.argument<String>("title")
                try {
                    @Suppress("DEPRECATION")
                    activity.startActivityForResult(intent, fileRequest)
                } catch (_: ActivityNotFoundException) {
                    file = null
                    result.error("unavailable", "No app to choose a file", null)
                }
            }
        }
    }

    private fun shareFile(chosen: Uri?) {
        val reply = file
        file = null
        if (chosen == null) {
            reply?.success(false)
            return
        }
        val send = Intent(Intent.ACTION_SEND)
            .setType(activity.contentResolver.getType(chosen) ?: "application/octet-stream")
            .putExtra(Intent.EXTRA_STREAM, chosen)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // The right to read it goes with this, also through the chooser.
        send.clipData = ClipData.newRawUri(null, chosen)
        try {
            activity.startActivity(Intent.createChooser(send, shareTitle))
            reply?.success(true)
        } catch (_: ActivityNotFoundException) {
            reply?.error("unavailable", "No app to share with", null)
        } catch (_: SecurityException) {
            reply?.error("unavailable", "The file cannot be passed on", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == fileRequest) {
            shareFile(if (resultCode == Activity.RESULT_OK) data?.data else null)
            return
        }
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
        file?.success(false)
        file = null
    }
}
