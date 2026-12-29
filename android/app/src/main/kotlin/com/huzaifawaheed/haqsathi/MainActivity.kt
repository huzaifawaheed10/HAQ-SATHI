package com.huzaifawaheed.haqsathi

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings

class MainActivity : FlutterActivity() {
    private var locationResult: MethodChannel.Result? = null
    private var locationSearch: PlaceSearch? = null
    private val locationPermissionRequest = 7431
    private var searchMilliseconds = 20000L
    private var exactPlace = false
    private var activityStarted = false
    private val otherApps = OtherApps(this)
    private lateinit var voice: Voice

    // The list of recent apps shows a blank card instead of the last screen,
    // which can hold a case or a phone number. Screenshots stay possible.
    // Android has this setting since version 13.
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) setRecentsScreenshotEnabled(false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        otherApps.listenTo(flutterEngine.dartExecutor.binaryMessenger)
        voice = Voice(this)
        voice.listenTo(flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "haqsathi/office_location")
            .setMethodCallHandler { call, result ->
                if (call.method == "cancelForegroundLocation") {
                    if (locationResult != null) finishLocationError("cancelled")
                    result.success(null)
                } else if (call.method == "openLocationSettings") {
                    openLocationSettings(call.argument<Boolean>("app") == true)
                    result.success(null)
                } else if (call.method != "getForegroundLocation") {
                    result.notImplemented()
                } else if (locationResult != null) {
                    result.error("busy", "Location request already in progress", null)
                } else {
                    locationResult = result
                    searchMilliseconds = call.argument<Number>("milliseconds")?.toLong() ?: 20000L
                    exactPlace = call.argument<Boolean>("exact") == true
                    if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED &&
                        checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), locationPermissionRequest)
                    } else {
                        requestOfficeLocation()
                    }
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        voice.onPermission(requestCode, grantResults)
        if (requestCode == locationPermissionRequest && locationResult != null) {
            if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) requestOfficeLocation()
            else finishLocationError("permission_denied")
        }
    }

    @Deprecated("Deprecated in Android")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        otherApps.onActivityResult(requestCode, resultCode, data)
    }

    // Of this app, where a refused permission can be given, or of the phone.
    private fun openLocationSettings(app: Boolean) {
        val settings = if (app) Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))
            else Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
        try { startActivity(settings) } catch (_: ActivityNotFoundException) {}
    }

    private fun requestOfficeLocation() {
        if (!activityStarted) { finishLocationError("cancelled"); return }
        try {
            val manager = getSystemService(LOCATION_SERVICE) as LocationManager
            val providers = usableProviders(manager)
            if (providers.isEmpty()) { finishLocationError("location_disabled"); return }
            val search = PlaceSearch(this, manager) { place ->
                if (place == null) {
                    // Somebody may have switched the location off meanwhile.
                    finishLocationError(if (usableProviders(manager).isEmpty()) "location_disabled" else "unavailable")
                } else {
                    val reply = locationResult
                    locationResult = null
                    locationSearch = null
                    reply?.success(mapOf("latitude" to place.latitude, "longitude" to place.longitude))
                }
            }
            locationSearch = search
            search.start(if (exactPlace) providers.take(1) else providers, searchMilliseconds)
        } catch (_: Exception) { finishLocationError("unavailable") }
    }

    /** The most exact one first. GPS needs the permission for the exact place. */
    private fun usableProviders(manager: LocationManager): List<String> {
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        return listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
            .filter { (fine || it != LocationManager.GPS_PROVIDER) && manager.isProviderEnabled(it) }
    }

    private fun finishLocationError(code: String) {
        locationSearch?.cancel()
        locationSearch = null
        val reply = locationResult
        locationResult = null
        reply?.error(code, "Location unavailable", null)
    }

    override fun onStart() {
        super.onStart()
        activityStarted = true
    }
    override fun onStop() {
        activityStarted = false
        if (locationSearch != null) finishLocationError("cancelled")
        voice.onStop()
        super.onStop()
    }
    override fun onDestroy() {
        if (locationResult != null) finishLocationError("cancelled")
        otherApps.onDestroy()
        voice.onDestroy()
        super.onDestroy()
    }
}
