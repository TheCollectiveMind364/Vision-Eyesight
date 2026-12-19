package com.collective.vision.inventory

import com.collective.vision.BuildConfig
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.io.IOException
import java.net.SocketTimeoutException
import java.net.UnknownHostException

/**
 * Unknown-barcode lookup tests, added 2026-12-16. Synthetic fixtures and a fake transport
 * only: no network, no files written, no images. JVM unit tests; not run on device.
 */
class OpenFoodFactsLookupTest {
    private val tenantA = "11111111-1111-4111-8111-111111111111"
    private val tenantB = "22222222-2222-4222-8222-222222222222"
    private val nutella = "3017620422003"
    private val nutellaBody =
        """{"code":"3017620422003","product":{"brands":"Ferrero, Nutella","product_name":"Nutella","quantity":"400 g e"},"status":1,"status_verbose":"product found"}"""
    private val ua = "CollectiveVision/0.1.0 (set-contact-in-local-config)"

    private class FakeTransport(
        var handler: (LookupHttpRequest) -> LookupHttpResponse = { LookupHttpResponse(200, "") },
    ) : ProductLookupTransport {
        val requests = mutableListOf<LookupHttpRequest>()
        override fun execute(request: LookupHttpRequest): LookupHttpResponse {
            requests.add(request)
            return handler(request)
        }
    }

    private fun lookup(fake: FakeTransport, online: Boolean = true, clock: () -> Long = { 1_000_000L }) =
        UnknownBarcodeLookup(fake, ua, online = { online }, clock = clock)

    @Test fun localMatchShortCircuitsWithNoNetworkCall() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val l = lookup(fake)
        assertEquals(ProductLookupOutcome.LocalMatch, l.resolve(nutella, localMatch = true, tenantKey = tenantA))
        assertTrue(fake.requests.isEmpty())
        assertEquals(0, l.networkCalls)
    }

    @Test fun localCatalogMatchThroughReviewModelMakesNoNetworkCall() {
        val bytes = MemoryTenantInventoryBytes().apply {
            files[checkNotNull(BusinessCatalogPath.inventoryRelativePath(tenantA))] =
                """{"products":[{"id":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1","name":"Test Nutella","sku":"NUT-1","barcode":"$nutella","location":"A","onHand":4}]}"""
                    .toByteArray()
        }
        val model = IdentificationReviewModel(FileTenantBoundCatalog(bytes))
        val context = TenantContext("33333333-3333-4333-8333-333333333333", tenantA, TenantRole.STAFF)
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val l = lookup(fake)

        val hit = model.acceptScannedBarcode(nutella, "ean13", context)
        assertEquals(IdentificationStatus.MATCHED, hit?.status)
        l.resolve(nutella, localMatch = hit?.status == IdentificationStatus.MATCHED, tenantKey = tenantA)
        assertTrue("network client must never be called for a local match", fake.requests.isEmpty())

        val miss = model.acceptScannedBarcode("5449000000996", "ean13", context)
        assertEquals(IdentificationStatus.UNMATCHED, miss?.status)
    }

    @Test fun unknownBarcodeWithHitReturnsNameBrandAndQuantity() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val outcome = lookup(fake).resolve(nutella, localMatch = false, tenantKey = tenantA)
        val found = outcome as ProductLookupOutcome.Found
        assertEquals("Nutella", found.suggestion.name)
        assertEquals("Ferrero, Nutella", found.suggestion.brand)
        assertEquals("400 g e", found.suggestion.quantity)
        assertFalse(found.fromCache)
        assertEquals(1, fake.requests.size)
    }

    @Test fun notFoundStatusZeroAndHttp404() {
        val fake = FakeTransport { LookupHttpResponse(404, """{"code":"0041196001234","status":0,"status_verbose":"product not found"}""") }
        val outcome = lookup(fake).resolve("0041196001234", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.NOT_FOUND, outcome.reason)
    }

    @Test fun nonFoodItemReportedAsDifferentProductTypeIsNotFound() {
        val fake = FakeTransport {
            LookupHttpResponse(404, """{"code":"0730143318327","status":0,"status_verbose":"product found with a different product type: product"}""")
        }
        val outcome = lookup(fake).resolve("0730143318327", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
    }

    @Test fun emptyNameIsNotFound() {
        val fake = FakeTransport { LookupHttpResponse(200, """{"code":"3017620422003","product":{"brands":"Ferrero","product_name":"","quantity":"400 g"},"status":1}""") }
        val outcome = lookup(fake).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.EMPTY_NAME, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
    }

    @Test fun malformedJsonIsNotFound() {
        val fake = FakeTransport { LookupHttpResponse(200, "<html>not json") }
        val outcome = lookup(fake).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.MALFORMED, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
    }

    @Test fun timeoutIsNotFoundEnterManually() {
        val fake = FakeTransport { throw SocketTimeoutException("timeout") }
        val outcome = lookup(fake).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.TIMEOUT, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
    }

    @Test fun serverRateLimit429IsNotFoundEnterManually() {
        val fake = FakeTransport { LookupHttpResponse(429, "Too Many Requests") }
        val outcome = lookup(fake).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.RATE_LIMITED_SERVER, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
    }

    @Test fun offlineSkipsLookupAndSaysNameUnavailable() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val outcome = lookup(fake, online = false).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupCopy.OFFLINE, outcome.message)
        assertEquals("name unavailable", outcome.message)
        assertTrue(fake.requests.isEmpty())

        val dns = FakeTransport { throw UnknownHostException("offline") }
        val o2 = lookup(dns).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupCopy.OFFLINE, o2.message)
    }

    @Test fun networkErrorIsNotFoundEnterManually() {
        val fake = FakeTransport { throw IOException("reset") }
        val outcome = lookup(fake).resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
    }

    @Test fun invalidCodeRejectedWithoutNetworkCall() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val l = lookup(fake)
        for (bad in listOf("1234567", "123456789012345", "ABC12345678", "https://example.com", "301762042200a", "")) {
            assertEquals(bad, ProductLookupOutcome.InvalidCode, l.resolve(bad, false, tenantA))
        }
        assertTrue(fake.requests.isEmpty())
        assertEquals("00123457", BarcodeLookupValidator.normalize(" 00123457 "))
        assertNull(BarcodeLookupValidator.normalize("١٢٣٤٥٦٧٨"))
    }

    @Test fun requestCarriesOnlyTheBarcodeAndUserAgentWithNoBody() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        lookup(fake).resolve(nutella, false, tenantA)
        val req = fake.requests.single()
        assertEquals("GET", req.method)
        assertNull(req.body)
        assertEquals(
            "https://world.openfoodfacts.org/api/v3.6/product/3017620422003.json?fields=code,product_name,brands,quantity",
            req.url,
        )
        assertTrue(req.url.startsWith("https://"))
        assertEquals(setOf("User-Agent", "Accept"), req.headers.keys)
        assertEquals(ua, req.headers["User-Agent"])
        assertEquals(5_000, req.timeoutMs)
        for (leak in listOf(tenantA, "tenant", "user", "lat", "lon", "device")) {
            assertFalse(req.url.contains(leak))
        }
    }

    @Test fun userAgentUsesPlaceholderWhenContactMissing() {
        assertEquals("CollectiveVision/0.1.0 (set-contact-in-local-config)", OpenFoodFactsConfig.userAgent("0.1.0", null))
        assertEquals("CollectiveVision/0.1.0 (set-contact-in-local-config)", OpenFoodFactsConfig.userAgent("0.1.0", " "))
        assertEquals("CollectiveVision/0.1.0 (contact-from-local-config)", OpenFoodFactsConfig.userAgent("0.1.0", "contact-from-local-config"))
    }

    @Test fun cacheHitDoesNotCallNetworkAgain() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val l = lookup(fake)
        l.resolve(nutella, false, tenantA)
        val second = l.resolve(nutella, false, tenantA) as ProductLookupOutcome.Found
        assertTrue(second.fromCache)
        assertEquals(1, fake.requests.size)
        // Cache is keyed per tenant: another business does its own lookup.
        l.resolve(nutella, false, tenantB)
        assertEquals(2, fake.requests.size)
    }

    @Test fun sixteenthLookupWithinAMinuteIsRefused() {
        var now = 5_000_000L
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        val l = lookup(fake, clock = { now })
        for (i in 0 until 15) {
            val code = (4000000000000L + i).toString()
            assertTrue(l.resolve(code, false, tenantA) is ProductLookupOutcome.Found)
            now += 1_000
        }
        assertEquals(15, fake.requests.size)
        val sixteenth = l.resolve("4000000000099", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.RATE_LIMITED_CLIENT, sixteenth.reason)
        assertEquals(15, fake.requests.size)
        // After the rolling minute passes, lookups are allowed again.
        now += 61_000
        assertTrue(l.resolve("4000000000099", false, tenantA) is ProductLookupOutcome.Found)
        assertEquals(16, fake.requests.size)
    }

    @Test fun disabledToggleMakesNoNetworkCall() {
        val fake = FakeTransport { LookupHttpResponse(200, nutellaBody) }
        assertEquals(ProductLookupOutcome.Disabled, lookup(fake).resolve(nutella, false, tenantA, lookupEnabled = false))
        assertTrue(fake.requests.isEmpty())
    }

    @Test fun v3ShapeIsParsed() {
        val fake = FakeTransport {
            LookupHttpResponse(200, """{"code":"3017620422003","errors":[],"product":{"brands":"Ferrero, Nutella","product_name":"Nutella","quantity":"400 g e"},"result":{"id":"product_found"},"status":"success"}""")
        }
        val l = UnknownBarcodeLookup(fake, ua, apiVersion = "v3")
        val found = l.resolve(nutella, false, tenantA) as ProductLookupOutcome.Found
        assertEquals("Nutella", found.suggestion.name)
        assertTrue(fake.requests.single().url.contains("/api/v3/product/"))
        assertEquals("v3.6", OpenFoodFactsConfig.API_VERSION)
    }

    // The tautological lookupDoesNotChangeProductsStockOrMovements test was replaced on 2026-12-16
    // (Privacy Guardian R7) by InventoryActivityLookupNoWriteTest, which drives the real InventoryActivity.

    @Test fun lookupSourceHasNoWritePath() {
        val source = sourceFile("src/main/java/com/collective/vision/inventory/OpenFoodFactsLookup.kt").readText()
        for (forbidden in listOf("submitInventoryChange", "persist(", "InventoryStore", "AndroidInventoryStore", "Square", "Supabase", "FileOutputStream", "openFileOutput")) {
            assertFalse("lookup must not reference $forbidden", source.contains(forbidden))
        }
    }

    @Test fun liveScannerReturnsOnlyBarcodeTextAndNoFrameIsSavedOrSent() {
        val activity = sourceFile("src/main/java/com/collective/vision/InventoryActivity.kt").readText()
        val start = activity.indexOf("private fun launchBarcodeScanner()")
        assertTrue(start > 0)
        val end = activity.indexOf("private fun lookUpUnknownBarcode(", start)
        val scan = activity.substring(start, end)
        assertTrue(scan.contains("GmsBarcodeScanning.getClient"))
        assertTrue(scan.contains("barcode.rawValue"))
        for (forbidden in listOf("Bitmap", "InputImage", "ImageProxy", "openFileOutput", "FileOutputStream", "MediaStore", "compress(", "http")) {
            assertFalse("scanner path must not touch $forbidden", scan.contains(forbidden))
        }
        // The notice is shown before the scanner opens.
        val opener = activity.substring(activity.indexOf("private fun startBarcodeScan()"), start)
        assertTrue(opener.contains("ProductLookupCopy.SCANNER_NOTICE"))
        assertEquals("Point the camera at shelves and products, not people.", ProductLookupCopy.SCANNER_NOTICE)
    }

    @Test fun newLookupStringsAvoidBannedWords() {
        val strings = listOf(
            ProductLookupCopy.SUGGESTION_LABEL, ProductLookupCopy.DISCLOSURE, ProductLookupCopy.ATTRIBUTION,
            ProductLookupCopy.NOT_FOUND, ProductLookupCopy.OFFLINE, ProductLookupCopy.LOOKING_UP,
            ProductLookupCopy.SCANNER_NOTICE, ProductLookupCopy.USE_SUGGESTION, ProductLookupCopy.TOGGLE_LABEL,
        )
        for (s in strings) {
            val lower = s.lowercase()
            for (banned in listOf("nothing leaves your device", "private", "anonymous", "verified")) {
                assertFalse("$s contains $banned", lower.contains(banned))
            }
        }
        assertTrue(BuildConfig.OFF_CONTACT.isNotBlank())
    }


    // ---- Fallback host chain (v3.6), added 2026-12-16 ----

    private val missBody = """{"code":"0041196001234","errors":[{"message":{"id":"product_not_found"}}],"result":{"id":"product_not_found"},"status":"failure"}"""
    private fun differentTypeBody(type: String) =
        """{"code":"0730143318327","errors":[{"field":{"id":"product_type","value":"$type"},"message":{"id":"product_found_with_a_different_product_type"}}],"result":{"id":"product_found_with_a_different_product_type"},"status":"failure"}"""
    private fun hitBody(name: String, brand: String, quantity: String) =
        """{"code":"x","errors":[],"product":{"brands":"$brand","code":"x","product_name":"$name","quantity":"$quantity"},"result":{"id":"product_found"},"status":"success"}"""

    private fun hostOf(req: LookupHttpRequest) = java.net.URI(req.url).host

    @Test fun chainOrderIsFoodProductsBeautyPetFood() {
        assertEquals(
            listOf("world.openfoodfacts.org", "world.openproductsfacts.org", "world.openbeautyfacts.org", "world.openpetfoodfacts.org"),
            OpenFoodFactsConfig.SOURCES.map { it.host },
        )
    }

    @Test fun fallbackHopToOpenProductsFacts() {
        val fake = FakeTransport { req ->
            if (hostOf(req) == "world.openfoodfacts.org") LookupHttpResponse(404, differentTypeBody("product"))
            else LookupHttpResponse(200, hitBody("AMD Ryzen 9 9950X3D2 Dual Edition", "AMD", "1"))
        }
        val found = lookup(fake).resolve("0730143318327", false, tenantA) as ProductLookupOutcome.Found
        assertEquals("Open Products Facts", found.suggestion.source.databaseName)
        assertEquals("Product data from Open Products Facts (ODbL)", found.suggestion.attributionText())
        assertEquals(listOf("world.openfoodfacts.org", "world.openproductsfacts.org"), fake.requests.map(::hostOf))
    }

    @Test fun fallbackHopToOpenBeautyFacts() {
        val fake = FakeTransport { req ->
            when (hostOf(req)) {
                "world.openfoodfacts.org", "world.openproductsfacts.org" -> LookupHttpResponse(404, differentTypeBody("beauty"))
                else -> LookupHttpResponse(200, hitBody("Sabonete Vegetal Bambu e Musgo", "Francis", "90 g"))
            }
        }
        val found = lookup(fake).resolve("7896090403127", false, tenantA) as ProductLookupOutcome.Found
        assertEquals("Open Beauty Facts", found.suggestion.source.databaseName)
        assertEquals(3, fake.requests.size)
    }

    @Test fun fallbackHopToOpenPetFoodFacts() {
        val fake = FakeTransport { req ->
            if (hostOf(req) == "world.openpetfoodfacts.org") LookupHttpResponse(200, hitBody("Test Pet Food", "", "2 kg"))
            else LookupHttpResponse(404, differentTypeBody("petfood"))
        }
        val found = lookup(fake).resolve("0012345678905", false, tenantA) as ProductLookupOutcome.Found
        assertEquals("Open Pet Food Facts", found.suggestion.source.databaseName)
        assertEquals(4, fake.requests.size)
        assertNull(found.suggestion.brandLine())
    }

    @Test fun differentProductTypeMovesToNextHostAndStopsAtFirstHit() {
        val fake = FakeTransport { req ->
            if (hostOf(req) == "world.openfoodfacts.org") LookupHttpResponse(404, differentTypeBody("product"))
            else LookupHttpResponse(200, hitBody("Hit", "B", "1"))
        }
        lookup(fake).resolve("0730143318327", false, tenantA)
        assertEquals(2, fake.requests.size)
    }

    @Test fun missOnEveryHostIsNotFound() {
        val fake = FakeTransport { LookupHttpResponse(404, missBody) }
        val outcome = lookup(fake).resolve("0041196001234", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.NOT_FOUND, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
        assertEquals(4, fake.requests.size)
    }

    @Test fun everyHostGetsTheSameDigitsOnlyRequestAndUserAgent() {
        val fake = FakeTransport { LookupHttpResponse(404, missBody) }
        lookup(fake).resolve("0041196001234", false, tenantA)
        for (req in fake.requests) {
            assertEquals("GET", req.method)
            assertNull(req.body)
            assertTrue(req.url.startsWith("https://"))
            assertTrue(req.url.endsWith("/api/v3.6/product/0041196001234.json?fields=code,product_name,brands,quantity"))
            assertEquals(ua, req.headers["User-Agent"])
            assertFalse(req.url.contains(tenantA))
        }
    }

    @Test fun serviceUnavailable503BacksOffThenFallsBack() {
        var now = 9_000_000L
        val fake = FakeTransport { LookupHttpResponse(503, "Service Unavailable") }
        val l = lookup(fake, clock = { now })
        val outcome = l.resolve(nutella, false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.SERVICE_UNAVAILABLE, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
        assertEquals(1, fake.requests.size)
        // During the back-off window no request is sent.
        now += 10_000
        val during = l.resolve("5449000000996", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.BACKING_OFF, during.reason)
        assertEquals(1, fake.requests.size)
        // After the window, lookups are sent again.
        now += OpenFoodFactsConfig.BACKOFF_MS
        fake.handler = { LookupHttpResponse(200, nutellaBody) }
        assertTrue(l.resolve(nutella, false, tenantA) is ProductLookupOutcome.Found)
    }

    @Test fun http429AlsoStartsBackoff() {
        val fake = FakeTransport { LookupHttpResponse(429, "Too Many Requests") }
        val l = lookup(fake)
        l.resolve(nutella, false, tenantA)
        val next = l.resolve("5449000000996", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.BACKING_OFF, next.reason)
        assertEquals(1, fake.requests.size)
    }

    @Test fun limiterCountsEachFallbackHop() {
        val fake = FakeTransport { LookupHttpResponse(404, missBody) }
        val l = lookup(fake)
        // Three misses use 12 calls.
        for (i in 0 until 3) l.resolve((5000000000000L + i).toString(), false, tenantA)
        assertEquals(12, fake.requests.size)
        // Fourth lookup: hops 13, 14, 15 go out; hop 16 (pet food) is refused by the limiter.
        val fourth = l.resolve("5000000000099", false, tenantA) as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.RATE_LIMITED_CLIENT, fourth.reason)
        assertEquals(15, fake.requests.size)
    }

    @Test fun suggestionFormattingWithEmptyBrandShowsNameAndQuantityOnly() {
        val s = OffProductSuggestion("9999999999994", "Light & Free SKYR A BOIRE", "   ", "")
        assertEquals("Light & Free SKYR A BOIRE", s.titleLine())
        assertNull(s.brandLine())
        val t = OffProductSuggestion("0012000140525", "Pepsi Soda", " Pepsi, Cola ", "355 ml")
        assertEquals("Pepsi Soda · 355 ml", t.titleLine())
        assertEquals("Pepsi, Cola", t.brandLine())
    }

    @Test fun attributionLinksToProductPageOfAnsweringDatabaseOrHomepage() {
        val opf = OpenFoodFactsConfig.SOURCES[1]
        val s = OffProductSuggestion("0730143318327", "AMD", "AMD", "1", opf)
        assertEquals("https://world.openproductsfacts.org/product/0730143318327", s.attributionUrl())
        assertEquals("https://world.openfoodfacts.org/", OpenFoodFactsConfig.SOURCES.first().homepageUrl)
        assertEquals("https://world.openbeautyfacts.org/", OpenFoodFactsConfig.SOURCES[2].homepageUrl)
        val activity = sourceFile("src/main/java/com/collective/vision/InventoryActivity.kt").readText()
        assertTrue(activity.contains("attributionLink(s.attributionText(), s.attributionUrl())"))
        assertTrue(activity.contains("attributionLink(first.attribution(), first.homepageUrl)"))
    }

    private fun sourceFile(relative: String): File {
        val candidates = listOf(File(relative), File("app/$relative"), File("../$relative"))
        return candidates.firstOrNull { it.isFile } ?: error("source not found: $relative from ${File(".").absolutePath}")
    }
}

/** Fails if an email-like string appears in committed app source or config. */
class CommittedSourceEmailScanTest {
    private val email = Regex("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}")
    private val allowedDomains = listOf("@example.com", "@example.org")

    @Test fun noEmailAddressInCommittedSource() {
        val roots = listOf("src/main", "src/test", "build.gradle.kts", "../build.gradle.kts").map(::File).filter { it.exists() }
        assertTrue("source roots not found from ${File(".").absolutePath}", roots.isNotEmpty())
        val hits = mutableListOf<String>()
        roots.forEach { root ->
            root.walkTopDown().filter { it.isFile && it.extension in setOf("kt", "kts", "xml", "properties", "java") }.forEach { f ->
                email.findAll(f.readText()).forEach { m ->
                    if (allowedDomains.none { m.value.endsWith(it) }) hits += "${f.path}: ${m.value}"
                }
            }
        }
        assertTrue("email-like strings in committed source: $hits", hits.isEmpty())
    }
}

/**
 * Privacy Guardian follow-up, 2026-12-16: wider banned-word scan, 8 s chain cap,
 * description attribution, and the release User-Agent contact check.
 */
class LookupPrivacyFollowUpTest {
    private val banned = listOf("nothing leaves your device", "private", "anonymous", "verified")
    private val literal = Regex("\"(?:\\\\.|[^\"\\\\])*\"")

    private fun repoRoot(): File =
        generateSequence(File(".").absoluteFile) { it.parentFile }.first { File(it, "apps").isDirectory }

    private fun repoFile(relative: String): File = File(repoRoot(), relative).also { check(it.isFile) { "not found: $relative" } }

    private fun addedLines(path: String): List<String> {
        val p = ProcessBuilder("git", "diff", "origin/main...HEAD", "--", path).directory(repoRoot()).redirectErrorStream(true).start()
        val out = p.inputStream.bufferedReader().readText()
        p.waitFor()
        return out.lines().filter { it.startsWith("+") && !it.startsWith("+++") }.map { it.drop(1) }
    }

    private fun literalsIn(line: String): List<String> =
        literal.findAll(line.substringBefore("//")).map { it.value }.toList()

    @Test fun addedStringLiteralsAndPermissionTextAvoidBannedWords() {
        val files = listOf(
            "apps/collective-vision-android/app/src/main/java/com/collective/vision/InventoryActivity.kt",
            "apps/collective-vision-android/app/src/main/java/com/collective/vision/inventory/OpenFoodFactsLookup.kt",
            "apps/collective-vision-android/app/src/main/AndroidManifest.xml",
            "apps/collective-vision-ios/CollectiveVision/Inventory/InventoryScreen.swift",
            "apps/collective-vision-ios/CollectiveVision/Inventory/OpenFoodFactsLookup.swift",
            "apps/collective-vision-ios/CollectiveVision-Info.plist",
        )
        val hits = mutableListOf<String>()
        var scanned = 0
        for (f in files) {
            for (line in addedLines(f)) {
                val strings = if (f.endsWith(".plist") || f.endsWith(".xml")) listOf(line) else literalsIn(line)
                for (s in strings) {
                    scanned++
                    for (b in banned) if (s.lowercase().contains(b)) hits += "$f: $s"
                }
            }
        }
        println("Privacy string scan: $scanned literals; hits=$hits")
        assertTrue("no added strings scanned", scanned > 10)
        assertTrue("banned words in added strings: $hits", hits.isEmpty())
        val plist = repoFile("apps/collective-vision-ios/CollectiveVision-Info.plist").readText()
        val camera = Regex("NSCameraUsageDescription</key>\\s*<string>([^<]*)</string>").find(plist)!!.groupValues[1]
        for (b in banned) assertFalse("camera permission text contains $b", camera.lowercase().contains(b))
    }

    @Test fun descriptionDraftCreditsTheDatabaseThatAnswered() {
        val beauty = OpenFoodFactsConfig.SOURCES[2]
        val s = OffProductSuggestion("7896090403127", "Sabonete", "Francis", "90 g", beauty)
        assertEquals("Brand: Francis · Quantity: 90 g (Product data from Open Beauty Facts (ODbL))", s.descriptionDraft())
    }

    @Test fun disclosureNamesAllFourDatabases() {
        assertEquals(
            "Product lookup sends only the barcode number to the Open Food Facts databases (Open Food Facts, Open Products Facts, Open Beauty Facts, Open Pet Food Facts).",
            ProductLookupCopy.DISCLOSURE,
        )
    }

    private class ClockTransport(val clock: LongArray, val advanceMs: Long, val body: String) : ProductLookupTransport {
        val requests = mutableListOf<LookupHttpRequest>()
        override fun execute(request: LookupHttpRequest): LookupHttpResponse {
            requests.add(request)
            clock[0] += advanceMs
            return LookupHttpResponse(404, body)
        }
    }

    private val miss = """{"code":"0041196001234","errors":[{"message":{"id":"product_not_found"}}],"result":{"id":"product_not_found"},"status":"failure"}"""

    @Test fun totalLookupTimeAcrossHostsIsCappedAtEightSeconds() {
        assertEquals(8_000L, OpenFoodFactsConfig.TOTAL_BUDGET_MS)
        val clock = longArrayOf(1_000_000L)
        // Each host takes 3 s to answer "not found".
        val fake = ClockTransport(clock, 3_000, miss)
        val l = UnknownBarcodeLookup(fake, "CollectiveVision/0.1.0 (test)", clock = { clock[0] })
        val outcome = l.resolve("0041196001234", false, "t") as ProductLookupOutcome.NotAvailable
        assertEquals(ProductLookupOutcome.NotAvailable.Reason.TIMEOUT, outcome.reason)
        assertEquals(ProductLookupCopy.NOT_FOUND, outcome.message)
        // Hop 1 starts at 0 s, hop 2 at 3 s, hop 3 at 6 s with 2 s left; hop 4 would start at 9 s,
        // past the 8 s budget, so it is not sent.
        assertEquals(3, fake.requests.size)
        assertEquals(5_000, fake.requests[0].timeoutMs)
        assertEquals(5_000, fake.requests[1].timeoutMs)
        assertEquals(2_000, fake.requests[2].timeoutMs)
    }

    @Test fun fastMissesStillTryAllFourHosts() {
        val clock = longArrayOf(1_000_000L)
        val fake = ClockTransport(clock, 100, miss)
        val l = UnknownBarcodeLookup(fake, "CollectiveVision/0.1.0 (test)", clock = { clock[0] })
        l.resolve("0041196001234", false, "t")
        assertEquals(4, fake.requests.size)
        assertTrue(fake.requests.all { it.timeoutMs == 5_000 })
    }

    @Test fun releaseBuildsRequireARealUserAgentContact() {
        val gradle = repoFile("apps/collective-vision-android/app/build.gradle.kts").readText()
        assertTrue(gradle.contains("checkReleaseOffContact"))
        assertTrue(gradle.contains("preReleaseBuild"))
        assertTrue(gradle.contains("Release build refused"))
        val pbx = repoFile("apps/collective-vision-ios/CollectiveVision.xcodeproj/project.pbxproj").readText()
        assertTrue(pbx.contains("Check OFF_CONTACT for Release"))
        assertTrue(pbx.contains("CONFIGURATION"))
    }
}
