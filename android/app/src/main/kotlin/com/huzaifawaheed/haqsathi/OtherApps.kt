package com.huzaifawaheed.haqsathi

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.speech.RecognizerIntent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException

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
    private val photoRequest = 7434
    private var photo: MethodChannel.Result? = null
    private val photoSide = 1600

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
        // One photo, which HaqSathi reads. The answer is a smaller copy.
        MethodChannel(messenger, "haqsathi/photo").setMethodCallHandler { call, result ->
            if (call.method != "choose") {
                result.notImplemented()
            } else if (photo != null) {
                result.error("unavailable", "Already choosing", null)
            } else {
                val intent = Intent(Intent.ACTION_GET_CONTENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType("image/*")
                photo = result
                try {
                    @Suppress("DEPRECATION")
                    activity.startActivityForResult(intent, photoRequest)
                } catch (_: ActivityNotFoundException) {
                    photo = null
                    result.error("unavailable", "No app to choose a photo", null)
                }
            }
        }
    }

    private fun readPhoto(chosen: Uri?) {
        val reply = photo
        photo = null
        if (chosen == null) {
            reply?.success(null)
            return
        }
        Thread {
            val copy = try {
                smallCopy(chosen)
            } catch (_: IOException) {
                null
            } catch (_: SecurityException) {
                null
            } catch (_: OutOfMemoryError) {
                null
            }
            activity.runOnUiThread {
                if (copy == null) reply?.error("unavailable", "The photo cannot be read", null)
                else reply?.success(copy)
            }
        }.start()
    }

    /**
     * The photo as a JPEG with at most [photoSide] pixels on its longer side.
     * A new file has none of what the camera wrote into the old one, such as
     * the place and the time.
     */
    private fun smallCopy(chosen: Uri): ByteArray? {
        val resolver = activity.contentResolver
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(chosen).use { BitmapFactory.decodeStream(it, null, options) }
        val longer = maxOf(options.outWidth, options.outHeight)
        if (longer <= 0) return null
        options.inJustDecodeBounds = false
        options.inSampleSize = 1
        while (longer / (options.inSampleSize * 2) >= photoSide) options.inSampleSize *= 2
        val picture = resolver.openInputStream(chosen).use { BitmapFactory.decodeStream(it, null, options) }
            ?: return null
        // A camera notes how it was held in place of turning the picture.
        val held = resolver.openInputStream(chosen)?.use {
            ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        }
        val change = Matrix()
        val scale = photoSide.toFloat() / maxOf(picture.width, picture.height)
        if (scale < 1) change.postScale(scale, scale)
        when (held) {
            ExifInterface.ORIENTATION_ROTATE_90 -> change.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> change.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> change.postRotate(270f)
        }
        val turned = Bitmap.createBitmap(picture, 0, 0, picture.width, picture.height, change, true)
        return ByteArrayOutputStream().use {
            if (turned.compress(Bitmap.CompressFormat.JPEG, 80, it)) it.toByteArray() else null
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
        if (requestCode == photoRequest) {
            readPhoto(if (resultCode == Activity.RESULT_OK) data?.data else null)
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
        photo?.success(null)
        photo = null
    }
}
