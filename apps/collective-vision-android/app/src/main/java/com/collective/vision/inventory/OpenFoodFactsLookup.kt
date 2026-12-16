package com.collective.vision.inventory

import java.io.IOException
import java.net.HttpURLConnection
import java.net.SocketTimeoutException
import java.net.URL
import java.net.UnknownHostException

/*
 * Free Open Food Facts product lookup for barcodes that are not in the local catalog.
 *
 * Added 2026-12-16 on local branch ai/grok/off-barcode-lookup. Not run on device.
 *
 * Rules kept here:
 * - Local catalog matching runs first (see UnknownBarcodeLookup.resolve). The network is
 *   only used when the local catalog has no match.
 * - Read-only HTTPS GET. The URL carries only the barcode digits and the fixed fields
 *   filter. No body, image, location, device, user or tenant id is sent. The only
 *   identifying header is the User-Agent that Open Food Facts asks every client to send.
 * - Results are suggestions for a draft form. Nothing here writes products or stock.
 */

/** Copy shown with lookup results. */
object ProductLookupCopy {
    const val SUGGESTION_LABEL = "Suggestion (draft only — review before saving)"
    const val DISCLOSURE = "Product lookup sends only the barcode number to the Open Food Facts databases (Open Food Facts, Open Products Facts, Open Beauty Facts, Open Pet Food Facts)."
    const val ATTRIBUTION = "Product data from Open Food Facts (ODbL)"
    const val NOT_FOUND = "Not found, enter manually"
    const val OFFLINE = "name unavailable"
    const val LOOKING_UP = "Looking up the barcode in Open Food Facts…"
    const val SCANNER_NOTICE = "Point the camera at shelves and products, not people."
    const val USE_SUGGESTION = "USE SUGGESTION IN ADD PRODUCT"
    const val TOGGLE_LABEL = "Online product lookup for unknown barcodes (Open Food Facts)"
}

/** One Open Facts database in the fallback chain. */
data class OpenFactsSource(val host: String, val databaseName: String) {
    val homepageUrl: String get() = "https://$host/"
    fun productPageUrl(code: String): String = "https://$host/product/$code"
    fun apiUrl(code: String, version: String = OpenFoodFactsConfig.API_VERSION): String =
        "https://$host/api/$version/product/$code.json?fields=${OpenFoodFactsConfig.FIELDS}"

    /** Attribution text naming the database that answered. */
    fun attribution(): String = "Product data from $databaseName (ODbL)"
}

/** One constant selects the API version. */
object OpenFoodFactsConfig {
    /**
     * v3.6, the current version in the Open Food Facts docs (read 2026-12-16).
     * v3.6 switch: Hive Coordinator decision, 2026-12-16 12:23 PM PT (not yet confirmed by James).
     */
    const val API_VERSION = "v3.6"
    const val FIELDS = "code,product_name,brands,quantity"
    /** Fallback chain, tried in order, stopping at the first hit. */
    val SOURCES = listOf(
        OpenFactsSource("world.openfoodfacts.org", "Open Food Facts"),
        OpenFactsSource("world.openproductsfacts.org", "Open Products Facts"),
        OpenFactsSource("world.openbeautyfacts.org", "Open Beauty Facts"),
        OpenFactsSource("world.openpetfoodfacts.org", "Open Pet Food Facts"),
    )
    /** After HTTP 429 or 503, no new network lookup is sent for this long. */
    const val BACKOFF_MS = 60_000L
    const val TIMEOUT_MS = 5_000
    /** Total time for one lookup across all hosts in the fallback chain (Privacy Guardian nice-to-have, 2026-12-16). */
    const val TOTAL_BUDGET_MS = 8_000L
    const val MAX_LOOKUPS_PER_MINUTE = 15
    const val PLACEHOLDER_CONTACT = "set-contact-in-local-config"

    fun productUrl(code: String, version: String = API_VERSION): String =
        SOURCES.first().apiUrl(code, version)

    /** CollectiveVision/<version> (<contact>). Empty contact falls back to the placeholder. */
    fun userAgent(appVersion: String, contact: String?): String {
        val c = contact?.trim().orEmpty().ifEmpty { PLACEHOLDER_CONTACT }
        val v = appVersion.trim().ifEmpty { "0" }
        return "CollectiveVision/$v ($c)"
    }
}

/** Digits only, 8 to 14 characters (EAN-8, UPC-A, EAN-13, ITF-14). */
object BarcodeLookupValidator {
    fun normalize(raw: String): String? {
        val code = raw.trim()
        if (code.length !in 8..14) return null
        if (!code.all { it in '0'..'9' }) return null
        return code
    }
}

data class LookupHttpRequest(
    val url: String,
    val method: String = "GET",
    val headers: Map<String, String>,
    val body: ByteArray? = null,
    val timeoutMs: Int = OpenFoodFactsConfig.TIMEOUT_MS,
)

data class LookupHttpResponse(val status: Int, val body: String)

/** Injectable transport so tests never touch the network. */
fun interface ProductLookupTransport {
    @Throws(IOException::class)
    fun execute(request: LookupHttpRequest): LookupHttpResponse
}

/** Platform transport: HttpURLConnection, same as the existing sync client. HTTPS only. */
class HttpUrlConnectionLookupTransport : ProductLookupTransport {
    override fun execute(request: LookupHttpRequest): LookupHttpResponse {
        require(request.url.startsWith("https://")) { "HTTPS only" }
        val connection = (URL(request.url).openConnection() as HttpURLConnection)
        try {
            connection.requestMethod = request.method
            connection.connectTimeout = request.timeoutMs
            connection.readTimeout = request.timeoutMs
            connection.doOutput = false
            connection.instanceFollowRedirects = false
            request.headers.forEach { (k, v) -> connection.setRequestProperty(k, v) }
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val body = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            return LookupHttpResponse(status, body)
        } finally {
            connection.disconnect()
        }
    }
}

data class OffProductSuggestion(
    val code: String,
    val name: String,
    val brand: String?,
    val quantity: String?,
    val source: OpenFactsSource = OpenFoodFactsConfig.SOURCES.first(),
) {
    /** Product name plus quantity, when quantity is present. */
    fun titleLine(): String {
        val q = quantity?.trim().orEmpty()
        return if (q.isEmpty()) name else "$name · $q"
    }

    /** Brand only when non-empty after trimming. */
    fun brandLine(): String? = brand?.trim()?.takeIf { it.isNotEmpty() }

    /** Link to this product's page on the database that answered. */
    fun attributionUrl(): String = source.productPageUrl(code)

    fun attributionText(): String = source.attribution()

    /** Text for the optional description field of the Add product form. */
    fun descriptionDraft(): String? {
        val parts = listOfNotNull(
            brand?.takeIf { it.isNotBlank() }?.let { "Brand: $it" },
            quantity?.takeIf { it.isNotBlank() }?.let { "Quantity: $it" },
        )
        // Credits the database that actually answered (Privacy Guardian nice-to-have, 2026-12-16).
        return if (parts.isEmpty()) null else parts.joinToString(" · ") + " (${source.attribution()})"
    }
}

sealed class ProductLookupOutcome {
    /** The local catalog matched; no network call was made. */
    data object LocalMatch : ProductLookupOutcome()

    /** Online lookup is turned off in settings; no network call was made. */
    data object Disabled : ProductLookupOutcome()

    /** Not a GTIN (digits, 8–14); no network call was made. */
    data object InvalidCode : ProductLookupOutcome()

    data class Found(val suggestion: OffProductSuggestion, val fromCache: Boolean) : ProductLookupOutcome()

    /** [message] is one of the ProductLookupCopy strings. Manual entry stays available. */
    data class NotAvailable(val message: String, val reason: Reason) : ProductLookupOutcome() {
        enum class Reason { OFFLINE, NOT_FOUND, TIMEOUT, RATE_LIMITED_SERVER, RATE_LIMITED_CLIENT, SERVICE_UNAVAILABLE, BACKING_OFF, NETWORK, MALFORMED, EMPTY_NAME }
    }
}

/** Minimal reader for the OFF product object (v3 string status; v2 numeric status also accepted). */
internal object OffResponseParser {
    sealed class Parsed {
        data class Product(val name: String?, val brand: String?, val quantity: String?) : Parsed()
        data object NotFound : Parsed()
        /** The code exists in another Open Facts database: try the next host. */
        data object DifferentProductType : Parsed()
        data object Malformed : Parsed()
    }

    fun parse(httpStatus: Int, body: String): Parsed {
        val text = body.trim()
        if (text.contains("product_found_with_a_different_product_type")) return Parsed.DifferentProductType
        if (!text.startsWith("{")) return if (httpStatus == 404) Parsed.NotFound else Parsed.Malformed
        val statusNumber = Regex("\"status\"\\s*:\\s*(\\d+)").find(text)?.groupValues?.get(1)
        val statusWord = Regex("\"status\"\\s*:\\s*\"([a-z_]+)\"").find(text)?.groupValues?.get(1)
        if (httpStatus == 404 || statusNumber == "0" || statusWord == "failure" || text.contains("\"product_not_found\"")) {
            return Parsed.NotFound
        }
        if (httpStatus !in 200..299) return Parsed.Malformed
        val product = objectBody(text, "product") ?: return Parsed.NotFound
        return Parsed.Product(
            name = stringField(product, "product_name"),
            brand = stringField(product, "brands"),
            quantity = stringField(product, "quantity"),
        )
    }

    private fun objectBody(json: String, key: String): String? {
        val start = Regex("\"$key\"\\s*:\\s*\\{").find(json) ?: return null
        var depth = 0
        var inString = false
        var i = start.range.last
        val begin = i + 1
        while (i < json.length) {
            val ch = json[i]
            if (inString) {
                if (ch == '\\') i++ else if (ch == '"') inString = false
            } else when (ch) {
                '"' -> inString = true
                '{' -> depth++
                '}' -> { depth--; if (depth == 0) return json.substring(begin, i) }
            }
            i++
        }
        return null
    }

    private fun stringField(obj: String, key: String): String? {
        val m = Regex("\"$key\"\\s*:\\s*\"((?:[^\"\\\\]|\\\\.)*)\"").find(obj) ?: return null
        val raw = m.groupValues[1]
        val out = StringBuilder()
        var i = 0
        while (i < raw.length) {
            val ch = raw[i]
            if (ch == '\\' && i + 1 < raw.length) {
                when (val n = raw[i + 1]) {
                    'n' -> out.append('\n')
                    't' -> out.append('\t')
                    'u' -> if (i + 5 < raw.length) {
                        raw.substring(i + 2, i + 6).toIntOrNull(16)?.let { out.append(it.toChar()) }
                        i += 4
                    }
                    else -> out.append(n)
                }
                i += 2
            } else {
                out.append(ch)
                i++
            }
        }
        return out.toString().trim().ifEmpty { null }
    }
}

/**
 * Local-first lookup with an in-memory cache per tenant, in-flight de-duplication and a
 * client-side limit of 15 network lookups per rolling minute. Call off the main thread.
 */
class UnknownBarcodeLookup(
    private val transport: ProductLookupTransport,
    private val userAgent: String,
    private val online: () -> Boolean = { true },
    private val clock: () -> Long = { System.currentTimeMillis() },
    private val apiVersion: String = OpenFoodFactsConfig.API_VERSION,
) {
    private val lock = Object()
    private val cache = HashMap<String, ProductLookupOutcome>()
    private val inFlight = HashMap<String, MutableList<(ProductLookupOutcome) -> Unit>>()
    private val callTimes = ArrayDeque<Long>()
    private var backoffUntil = 0L

    /** Number of requests handed to the transport. For tests and diagnostics. */
    var networkCalls: Int = 0
        private set

    /**
     * [localMatch] is the result of the existing local catalog match. When true, the
     * transport is never called.
     */
    fun resolve(
        code: String,
        localMatch: Boolean,
        tenantKey: String?,
        lookupEnabled: Boolean = true,
    ): ProductLookupOutcome {
        if (localMatch) return ProductLookupOutcome.LocalMatch
        if (!lookupEnabled) return ProductLookupOutcome.Disabled
        val digits = BarcodeLookupValidator.normalize(code) ?: return ProductLookupOutcome.InvalidCode
        val key = (tenantKey?.trim()?.takeIf { it.isNotEmpty() } ?: SESSION_KEY) + "|" + digits

        synchronized(lock) {
            cache[key]?.let { cached ->
                return if (cached is ProductLookupOutcome.Found) cached.copy(fromCache = true) else cached
            }
            inFlight[key]?.let { waiters ->
                var shared: ProductLookupOutcome? = null
                waiters.add { shared = it }
                while (shared == null) lock.wait()
                return shared!!
            }
            inFlight[key] = mutableListOf()
        }

        val outcome = performNetworkLookup(digits)

        synchronized(lock) {
            if (outcome is ProductLookupOutcome.Found ||
                (outcome is ProductLookupOutcome.NotAvailable &&
                    outcome.reason in setOf(
                        ProductLookupOutcome.NotAvailable.Reason.NOT_FOUND,
                        ProductLookupOutcome.NotAvailable.Reason.EMPTY_NAME,
                    ))
            ) {
                cache[key] = outcome
            }
            val waiters = inFlight.remove(key).orEmpty()
            waiters.forEach { it(outcome) }
            lock.notifyAll()
        }
        return outcome
    }

    /**
     * Tries each database in [OpenFoodFactsConfig.SOURCES] in order and stops at the first hit.
     * Every HTTP call takes one slot of the 15-per-minute limit. HTTP 429 or 503 starts a
     * back-off window and ends this lookup with "Not found, enter manually".
     */
    private fun performNetworkLookup(digits: String): ProductLookupOutcome {
        if (!online()) return notAvailable(ProductLookupCopy.OFFLINE, ProductLookupOutcome.NotAvailable.Reason.OFFLINE)
        synchronized(lock) {
            if (clock() < backoffUntil) {
                return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.BACKING_OFF)
            }
        }
        var sawNotFound = false
        var sawEmptyName = false
        val startedAt = clock()
        for (source in OpenFoodFactsConfig.SOURCES) {
            // Cap the whole chain at TOTAL_BUDGET_MS. Each request gets at most the time left.
            val remainingMs = OpenFoodFactsConfig.TOTAL_BUDGET_MS - (clock() - startedAt)
            if (remainingMs <= 0) {
                return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.TIMEOUT)
            }
            synchronized(lock) {
                val now = clock()
                while (callTimes.isNotEmpty() && now - callTimes.first() >= 60_000) callTimes.removeFirst()
                if (callTimes.size >= OpenFoodFactsConfig.MAX_LOOKUPS_PER_MINUTE) {
                    return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.RATE_LIMITED_CLIENT)
                }
                callTimes.addLast(now)
            }
            val request = LookupHttpRequest(
                url = source.apiUrl(digits, apiVersion),
                method = "GET",
                headers = mapOf("User-Agent" to userAgent, "Accept" to "application/json"),
                body = null,
                timeoutMs = minOf(OpenFoodFactsConfig.TIMEOUT_MS.toLong(), remainingMs).toInt(),
            )
            val response = try {
                synchronized(lock) { networkCalls++ }
                transport.execute(request)
            } catch (e: SocketTimeoutException) {
                return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.TIMEOUT)
            } catch (e: UnknownHostException) {
                return notAvailable(ProductLookupCopy.OFFLINE, ProductLookupOutcome.NotAvailable.Reason.OFFLINE)
            } catch (e: IOException) {
                return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.NETWORK)
            } catch (e: RuntimeException) {
                return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.NETWORK)
            }
            if (response.status == 429 || response.status == 503) {
                synchronized(lock) { backoffUntil = clock() + OpenFoodFactsConfig.BACKOFF_MS }
                val reason = if (response.status == 429) {
                    ProductLookupOutcome.NotAvailable.Reason.RATE_LIMITED_SERVER
                } else {
                    ProductLookupOutcome.NotAvailable.Reason.SERVICE_UNAVAILABLE
                }
                return notAvailable(ProductLookupCopy.NOT_FOUND, reason)
            }
            when (val parsed = OffResponseParser.parse(response.status, response.body)) {
                OffResponseParser.Parsed.Malformed ->
                    return notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.MALFORMED)
                OffResponseParser.Parsed.DifferentProductType -> Unit
                OffResponseParser.Parsed.NotFound -> sawNotFound = true
                is OffResponseParser.Parsed.Product -> {
                    val name = parsed.name
                    if (name == null) {
                        sawEmptyName = true
                    } else {
                        return ProductLookupOutcome.Found(
                            OffProductSuggestion(digits, name, parsed.brand?.trim(), parsed.quantity?.trim(), source),
                            fromCache = false,
                        )
                    }
                }
            }
        }
        return if (sawEmptyName && !sawNotFound) {
            notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.EMPTY_NAME)
        } else {
            notAvailable(ProductLookupCopy.NOT_FOUND, ProductLookupOutcome.NotAvailable.Reason.NOT_FOUND)
        }
    }

    private fun notAvailable(message: String, reason: ProductLookupOutcome.NotAvailable.Reason) =
        ProductLookupOutcome.NotAvailable(message, reason)

    private companion object {
        const val SESSION_KEY = "session"
    }
}
