package com.huzaifawaheed.haqsathi

import android.annotation.SuppressLint
import android.app.Activity
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper

/**
 * Asks the phone once where it is. GPS is exact, but finds nothing in many
 * buildings. So the network is asked at the same time, and its answer counts
 * when GPS had [gpsFirst] milliseconds and has none.
 */
class PlaceSearch(
    private val activity: Activity,
    private val manager: LocationManager,
    private val done: (Location?) -> Unit,
) {
    private val gpsFirst = 5000L
    private val main = Handler(Looper.getMainLooper())
    private val waiting = mutableMapOf<String, CancellationSignal>()
    private var rough: Location? = null
    private var gpsHadItsTime = false
    private val takeRough = Runnable {
        gpsHadItsTime = true
        if (rough != null) end(rough)
    }
    private val giveUp = Runnable { end(rough) }

    /** Asks all [providers]. [done] is called once, unless this is cancelled. */
    fun start(providers: List<String>, milliseconds: Long) {
        main.postDelayed(takeRough, gpsFirst)
        main.postDelayed(giveUp, milliseconds)
        for (provider in providers) waiting[provider] = CancellationSignal()
        for (provider in providers) waiting[provider]?.let { ask(provider, it) }
    }

    fun cancel() {
        main.removeCallbacks(takeRough)
        main.removeCallbacks(giveUp)
        val asked = waiting.values.toList()
        waiting.clear()
        for (signal in asked) signal.cancel()
    }

    // The caller only names providers that the person allowed.
    @SuppressLint("MissingPermission")
    private fun ask(provider: String, signal: CancellationSignal) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            manager.getCurrentLocation(provider, signal, activity.mainExecutor) { place -> answer(provider, place) }
            return
        }
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) = answer(provider, location)
            override fun onProviderDisabled(name: String) = answer(provider, null)
            @Deprecated("Deprecated in Android")
            override fun onStatusChanged(name: String?, status: Int, extras: Bundle?) {}
        }
        signal.setOnCancelListener { manager.removeUpdates(listener) }
        @Suppress("DEPRECATION")
        manager.requestSingleUpdate(provider, listener, Looper.getMainLooper())
    }

    private fun answer(provider: String, place: Location?) {
        // An answer that comes after the end counts no more.
        if (waiting.remove(provider) == null) return
        val gpsIsSearching = LocationManager.GPS_PROVIDER in waiting && !gpsHadItsTime
        if (place != null) rough = place
        if (waiting.isEmpty() || (place != null && !gpsIsSearching)) end(rough)
    }

    private fun end(place: Location?) {
        cancel()
        done(place)
    }
}
