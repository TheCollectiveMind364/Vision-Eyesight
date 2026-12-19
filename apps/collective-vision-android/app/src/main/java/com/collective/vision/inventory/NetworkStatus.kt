package com.collective.vision.inventory

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities

/**
 * Validated-connectivity check for offline policy A, added 2026-12-16 (Privacy Guardian item 3).
 * Uses the ACCESS_NETWORK_STATE permission. It reads the current network state only and sends nothing.
 */
fun interface NetworkStatus {
    /** True only when the active network has both INTERNET and VALIDATED capabilities. */
    fun hasValidatedInternet(): Boolean
}

class AndroidValidatedNetworkStatus(context: Context) : NetworkStatus {
    private val appContext = context.applicationContext

    override fun hasValidatedInternet(): Boolean = try {
        val manager = appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        val network = manager?.activeNetwork
        val capabilities = network?.let { manager.getNetworkCapabilities(it) }
        capabilities != null &&
            capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
            capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
    } catch (e: RuntimeException) {
        false
    }
}
