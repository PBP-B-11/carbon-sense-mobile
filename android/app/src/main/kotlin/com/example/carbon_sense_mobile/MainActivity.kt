package com.example.carbon_sense_mobile

import android.Manifest.permission.ACCESS_COARSE_LOCATION
import android.content.pm.PackageManager.PERMISSION_GRANTED
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.Locale
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val handler = Handler(Looper.getMainLooper())
    private val locationTimeout = Runnable { finishCityLookup("location_unavailable") }
    private var cityChannel: MethodChannel? = null
    private var cityLookup: MethodChannel.Result? = null
    private val locationRequests = mutableListOf<CancellationSignal>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        cityChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "carbon_sense/profile_location"
        ).apply {
            setMethodCallHandler { call, result ->
                when {
                    call.method != "findCity" -> result.notImplemented()
                    cityLookup != null -> result.error("lookup_in_progress", null, null)
                    else -> {
                        cityLookup = result
                        if (checkSelfPermission(ACCESS_COARSE_LOCATION) == PERMISSION_GRANTED) {
                            findCity(result)
                        } else {
                            requestPermissions(arrayOf(ACCESS_COARSE_LOCATION), CITY_PERMISSION_REQUEST)
                        }
                    }
                }
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != CITY_PERMISSION_REQUEST) return
        val result = cityLookup ?: return
        if (grantResults.firstOrNull() == PERMISSION_GRANTED) {
            findCity(result)
        } else {
            finishCityLookup("permission_denied")
        }
    }

    private fun findCity(result: MethodChannel.Result) {
        val manager = getSystemService(LocationManager::class.java)
        val providers = listOf(
            LocationManager.FUSED_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.GPS_PROVIDER
        ).filter { manager.isProviderEnabled(it) }
        if (providers.isEmpty() || !Geocoder.isPresent()) {
            finishCityLookup("location_unavailable")
            return
        }

        handler.postDelayed(locationTimeout, 15_000)
        val executor = ContextCompat.getMainExecutor(this)
        for (provider in providers) {
            val cancellation = CancellationSignal()
            locationRequests.add(cancellation)
            try {
                LocationManagerCompat.getCurrentLocation(manager, provider, cancellation, executor) { location ->
                    if (cityLookup !== result || !locationRequests.remove(cancellation)) {
                        return@getCurrentLocation
                    }
                    if (location != null) {
                        cancelLocationRequests()
                        resolveCity(location, result)
                    } else if (locationRequests.isEmpty()) {
                        finishCityLookup("location_unavailable")
                    }
                }
            } catch (_: SecurityException) {
                // Older Android versions may require fine permission for individual providers.
                locationRequests.remove(cancellation)
            } catch (_: IllegalArgumentException) {
                locationRequests.remove(cancellation)
            }
        }
        if (locationRequests.isEmpty()) {
            val error = if (checkSelfPermission(ACCESS_COARSE_LOCATION) == PERMISSION_GRANTED) {
                "location_unavailable"
            } else {
                "permission_denied"
            }
            finishCityLookup(error)
        }
    }

    @Suppress("DEPRECATION") // The callback overload requires API 33. Run the compatible call off the UI thread.
    private fun resolveCity(location: Location, result: MethodChannel.Result) {
        val geocoder = Geocoder(applicationContext, Locale.forLanguageTag("id-ID"))
        thread {
            val names = try {
                val address = geocoder.getFromLocation(location.latitude, location.longitude, 1)
                    ?.firstOrNull()
                if (address?.countryCode == "ID") {
                    listOfNotNull(address.subAdminArea, address.locality).filter { it.isNotBlank() }
                } else {
                    emptyList()
                }
            } catch (_: IOException) {
                emptyList()
            }
            handler.post {
                if (cityLookup === result) finishCityLookup(names = names)
            }
        }
    }

    private fun finishCityLookup(error: String? = null, names: List<String> = emptyList()) {
        val result = cityLookup ?: return
        cityLookup = null
        handler.removeCallbacks(locationTimeout)
        cancelLocationRequests()
        if (error == null) result.success(names) else result.error(error, null, null)
    }

    private fun cancelLocationRequests() {
        locationRequests.forEach { it.cancel() }
        locationRequests.clear()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        finishCityLookup("location_unavailable")
        cityChannel?.setMethodCallHandler(null)
        cityChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private companion object {
        const val CITY_PERMISSION_REQUEST = 1
    }
}
