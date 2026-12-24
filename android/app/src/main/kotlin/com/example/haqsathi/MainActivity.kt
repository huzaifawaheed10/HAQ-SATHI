package com.example.haqsathi

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.database.sqlite.SQLiteDatabase
import android.os.Handler
import android.os.Looper
import java.io.File
import java.util.concurrent.Executors
import org.json.JSONObject
import android.Manifest
import android.content.pm.PackageManager
import android.location.LocationManager
import android.location.Location
import android.location.LocationListener
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var locationResult: MethodChannel.Result? = null
    private var locationCancellation: CancellationSignal? = null
    private val locationPermissionRequest = 7431
    private var activityStarted = false

    // The list of recent apps shows a blank card instead of the last screen,
    // which can hold a case or a phone number. Screenshots stay possible.
    // Android has this setting since version 13.
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) setRecentsScreenshotEnabled(false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "haqsathi/office_location")
            .setMethodCallHandler { call, result ->
                if (call.method == "cancelForegroundLocation") {
                    if (locationResult != null) finishLocationError("cancelled")
                    result.success(null)
                } else if (call.method != "getForegroundLocation") {
                    result.notImplemented()
                } else if (locationResult != null) {
                    result.error("busy", "Location request already in progress", null)
                } else {
                    locationResult = result
                    if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED &&
                        checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), locationPermissionRequest)
                    } else {
                        requestOfficeLocation()
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "haqsathi/local_city_preview")
            .setMethodCallHandler { call, result ->
                if (call.method != "find") { result.notImplemented(); return@setMethodCallHandler }
                val input = call.argument<String>("name") ?: ""
                worker.execute {
                    try {
                        // Only these source-cross-checked aliases are candidates. Exact
                        // matching intentionally avoids unverified Unicode folding.
                        val source = assets.open("geonames_pk_reviewed_aliases.json").bufferedReader(Charsets.UTF_8).use { it.readText() }
                        val aliases = JSONObject(source).getJSONArray("aliases")
                        val reviewed = (0 until aliases.length()).map { i ->
                            val item = aliases.getJSONObject(i)
                            Triple(item.getLong("id"), item.getString("en"), item.getString("ur"))
                        }
                        val clean = input.trim()
                        val candidate = reviewed.singleOrNull { clean == it.second || clean == it.third }
                        if (candidate == null) { main.post { result.success(null) }; return@execute }
                        val file = File(cacheDir, "geonames-pk-review-2026-12-20.sqlite")
                        if (!file.exists()) {
                            val tmp = File(cacheDir, "geonames-pk-review-2026-12-20.tmp")
                            assets.open("geonames_pk_candidate.sqlite").use { source ->
                                tmp.outputStream().use { target -> source.copyTo(target) }
                            }
                            check(tmp.renameTo(file))
                        }
                        val key = if (clean == candidate.second) candidate.second.lowercase(java.util.Locale.ROOT) else candidate.third
                        val db = SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READONLY)
                        val answer = try {
                            val verified = db.rawQuery("SELECT 1 FROM reviewed WHERE name=? AND id=?", arrayOf(key, candidate.first.toString())).use { it.moveToFirst() }
                            val count = db.rawQuery("SELECT id FROM names WHERE name=? LIMIT 2", arrayOf(key)).use { it.count }
                            if (verified) mapOf("id" to candidate.first, "en" to candidate.second, "ur" to candidate.third, "ambiguous" to (count > 1)) else null
                        } finally { db.close() }
                        main.post { result.success(answer) }
                    } catch (_: Exception) { main.post { result.error("unavailable", "Local city lookup unavailable", null) } }
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == locationPermissionRequest && locationResult != null) {
            if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) requestOfficeLocation()
            else finishLocationError("permission_denied")
        }
    }

    private fun requestOfficeLocation() {
        if (!activityStarted) { finishLocationError("cancelled"); return }
        try {
            val manager = getSystemService(LOCATION_SERVICE) as LocationManager
            val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
            val provider = if (fine && manager.isProviderEnabled(LocationManager.GPS_PROVIDER)) LocationManager.GPS_PROVIDER
                else if (manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)) LocationManager.NETWORK_PROVIDER
                else { finishLocationError("location_disabled"); return }
            val cancel = CancellationSignal()
            locationCancellation = cancel
            main.postDelayed({ if (locationCancellation === cancel) finishLocationError("timeout") }, 20000)
            fun complete(location: Location?) {
                if (locationCancellation !== cancel) return
                locationCancellation = null
                val reply = locationResult
                locationResult = null
                if (location == null) reply?.error("unavailable", "Location unavailable", null)
                else reply?.success(mapOf("latitude" to location.latitude, "longitude" to location.longitude))
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                manager.getCurrentLocation(provider, cancel, mainExecutor) { location -> complete(location) }
            } else {
                @Suppress("DEPRECATION")
                val listener = object : LocationListener {
                    override fun onLocationChanged(location: Location) {
                        manager.removeUpdates(this)
                        complete(location)
                    }
                    override fun onProviderDisabled(provider: String) {
                        if (locationCancellation === cancel) finishLocationError("location_disabled")
                    }
                    @Deprecated("Deprecated in Android")
                    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                }
                cancel.setOnCancelListener { manager.removeUpdates(listener) }
                @Suppress("DEPRECATION")
                manager.requestSingleUpdate(provider, listener, Looper.getMainLooper())
            }
        } catch (_: Exception) { finishLocationError("unavailable") }
    }

    private fun finishLocationError(code: String) {
        locationCancellation?.cancel()
        locationCancellation = null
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
        if (locationCancellation != null) finishLocationError("cancelled")
        super.onStop()
    }
    override fun onDestroy() {
        if (locationResult != null) finishLocationError("cancelled")
        worker.shutdown()
        super.onDestroy()
    }
}
