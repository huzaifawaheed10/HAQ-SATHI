package com.huzaifawaheed.haqsathi

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.media.MediaDataSource
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Records a voice note and plays one. A recording is a file of this app only
 * until Dart has read it.
 */
class Voice(private val activity: Activity) {
    private val permissionRequest = 7434
    private val main = Handler(Looper.getMainLooper())
    private val file = File(activity.cacheDir, "voice_note.m4a")
    private var asking: MethodChannel.Result? = null
    private var longest = 60000L
    private var recorder: MediaRecorder? = null
    private var startedAt = 0L
    private var milliseconds = 0L
    private var player: MediaPlayer? = null
    private var playing: MethodChannel.Result? = null
    private val endRecording = Runnable { finish() }

    fun listenTo(messenger: BinaryMessenger) {
        MethodChannel(messenger, "haqsathi/voice").setMethodCallHandler { call, result ->
            when (call.method) {
                "record" -> {
                    longest = call.argument<Number>("milliseconds")?.toLong() ?: 60000L
                    if (asking != null || recorder != null) {
                        result.error("unavailable", "Already recording", null)
                    } else if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        record(result)
                    } else {
                        asking = result
                        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), permissionRequest)
                    }
                }
                "stop" -> stop(result)
                "discard" -> {
                    finish()
                    file.delete()
                    result.success(null)
                }
                "play" -> play(call.argument<ByteArray>("bytes"), result)
                "stopPlaying" -> {
                    stopPlaying()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun onPermission(requestCode: Int, grantResults: IntArray) {
        if (requestCode != permissionRequest) return
        val reply = asking ?: return
        asking = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) record(reply)
        else reply.error("denied", "No microphone permission", null)
    }

    private fun record(result: MethodChannel.Result) {
        stopPlaying()
        file.delete()
        milliseconds = 0
        @Suppress("DEPRECATION")
        val new = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(activity) else MediaRecorder()
        try {
            new.setAudioSource(MediaRecorder.AudioSource.MIC)
            new.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            new.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            new.setAudioChannels(1)
            new.setAudioSamplingRate(44100)
            new.setAudioEncodingBitRate(64000)
            new.setOutputFile(file.absolutePath)
            new.prepare()
            new.start()
        } catch (_: Exception) {
            new.release()
            file.delete()
            result.error("unavailable", "Cannot record", null)
            return
        }
        recorder = new
        startedAt = SystemClock.elapsedRealtime()
        main.postDelayed(endRecording, longest)
        result.success(null)
    }

    /** Ends the recording and keeps its file for Dart. */
    private fun finish() {
        val ended = recorder ?: return
        recorder = null
        main.removeCallbacks(endRecording)
        milliseconds = SystemClock.elapsedRealtime() - startedAt
        try {
            ended.stop()
        } catch (_: RuntimeException) {
            // Too short: there is no sound in the file.
            file.delete()
        }
        ended.release()
    }

    private fun stop(result: MethodChannel.Result) {
        finish()
        try {
            val answer = if (file.exists()) mapOf("bytes" to file.readBytes(), "milliseconds" to milliseconds.toInt()) else null
            result.success(answer)
        } catch (_: Exception) {
            result.error("unavailable", "Cannot read the recording", null)
        } finally {
            file.delete()
        }
    }

    private fun play(sound: ByteArray?, result: MethodChannel.Result) {
        stopPlaying()
        if (sound == null || sound.isEmpty()) {
            result.error("unavailable", "No sound", null)
            return
        }
        val new = MediaPlayer()
        player = new
        playing = result
        try {
            new.setDataSource(SoundInMemory(sound))
            new.setOnPreparedListener { it.start() }
            new.setOnCompletionListener { stopPlaying() }
            new.setOnErrorListener { _, _, _ ->
                val reply = playing
                playing = null
                stopPlaying()
                reply?.error("unavailable", "Cannot play", null)
                true
            }
            new.prepareAsync()
        } catch (_: Exception) {
            playing = null
            stopPlaying()
            result.error("unavailable", "Cannot play", null)
        }
    }

    private fun stopPlaying() {
        player?.release()
        player = null
        val reply = playing
        playing = null
        reply?.success(null)
    }

    /** The app is left: nothing goes on recording or playing. */
    fun onStop() {
        finish()
        stopPlaying()
    }

    fun onDestroy() {
        onStop()
        file.delete()
        asking?.error("denied", "The app was closed", null)
        asking = null
    }
}

private class SoundInMemory(private val sound: ByteArray) : MediaDataSource() {
    override fun getSize() = sound.size.toLong()

    override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
        if (position >= sound.size) return -1
        val count = minOf(size, sound.size - position.toInt())
        System.arraycopy(sound, position.toInt(), buffer, offset, count)
        return count
    }

    override fun close() {}
}
