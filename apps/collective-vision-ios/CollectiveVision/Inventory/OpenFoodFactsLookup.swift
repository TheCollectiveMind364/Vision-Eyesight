import Foundation

//
// Free Open Food Facts product lookup for barcodes that are not in the local inventory.
//
// Added 2026-12-16 on local branch ai/grok/off-barcode-lookup. Not run on device; not built
// (no Xcode on the build box).
//
// - Local inventory matching runs first (UnknownBarcodeLookup.resolve). The network is only
//   used when there is no local match.
// - Read-only HTTPS GET. The URL carries only the barcode digits and the fixed fields filter.
//   No body, image, location, device, user or tenant id is sent.
// - Results are suggestions for a draft only. Nothing here writes products or stock.
//

/// Copy shown with lookup results and the scanner notice.
enum ProductLookupCopy {
    static let suggestionLabel = "Suggestion (draft only — review before saving)"
    static let disclosure = "Product lookup sends only the barcode number to the Open Food Facts databases (Open Food Facts, Open Products Facts, Open Beauty Facts, Open Pet Food Facts)."
    static let attribution = "Product data from Open Food Facts (ODbL)"
    static let notFound = "Not found, enter manually"
    static let offline = "name unavailable"
    static let lookingUp = "Looking up the barcode in Open Food Facts…"
    static let scannerNotice = "Point the camera at shelves and products, not people."
    static let toggleLabel = "Online product lookup for unknown barcodes (Open Food Facts)"
    static let toggleDefaultsKey = "offOnlineLookupEnabled"
}

/// One constant selects the API version.
/// One Open Facts database in the fallback chain.
struct OpenFactsSource: Equatable, Sendable {
    let host: String
    let databaseName: String

    var homepageURL: URL? { URL(string: "https://\(host)/") }
    func productPageURL(code: String) -> URL? { URL(string: "https://\(host)/product/\(code)") }
    func apiURL(code: String, version: String = OpenFoodFactsConfig.apiVersion) -> URL? {
        URL(string: "https://\(host)/api/\(version)/product/\(code).json?fields=\(OpenFoodFactsConfig.fields)")
    }
    /// Attribution text naming the database that answered.
    var attribution: String { "Product data from \(databaseName) (ODbL)" }
}

enum OpenFoodFactsConfig {
    /// v3.6, the current version in the Open Food Facts docs (read 2026-12-16).
    /// v3.6 switch: Hive Coordinator decision, 2026-12-16 12:23 PM PT (not yet confirmed by James).
    static let apiVersion = "v3.6"
    static let fields = "code,product_name,brands,quantity"
    /// Fallback chain, tried in order, stopping at the first hit.
    static let sources: [OpenFactsSource] = [
        OpenFactsSource(host: "world.openfoodfacts.org", databaseName: "Open Food Facts"),
        OpenFactsSource(host: "world.openproductsfacts.org", databaseName: "Open Products Facts"),
        OpenFactsSource(host: "world.openbeautyfacts.org", databaseName: "Open Beauty Facts"),
        OpenFactsSource(host: "world.openpetfoodfacts.org", databaseName: "Open Pet Food Facts"),
    ]
    /// After HTTP 429 or 503, no new network lookup is sent for this long.
    static let backoff: TimeInterval = 60
    static let timeout: TimeInterval = 5
    /// Total time for one lookup across all hosts in the fallback chain (Privacy Guardian nice-to-have, 2026-12-16).
    static let totalBudget: TimeInterval = 8
    static let maxLookupsPerMinute = 15
    static let placeholderContact = "set-contact-in-local-config"

    static func productURL(code: String, version: String = apiVersion) -> URL? {
        sources[0].apiURL(code: code, version: version)
    }

    /// CollectiveVision/<version> (<contact>). Empty contact falls back to the placeholder.
    static func userAgent(appVersion: String?, contact: String?) -> String {
        let c = (contact ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let v = (appVersion ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return "CollectiveVision/\(v.isEmpty ? "0" : v) (\(c.isEmpty ? placeholderContact : c))"
    }

    /// Contact from the built Info.plist key OFF_CONTACT, which expands $(OFF_CONTACT) from
    /// the optional, gitignored OffContact.local.xcconfig. Missing means placeholder.
    static func configuredUserAgent(bundle: Bundle = .main) -> String {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let contact = bundle.object(forInfoDictionaryKey: "OFF_CONTACT") as? String
        return userAgent(appVersion: version, contact: contact)
    }

    /// Default ON. UserDefaults returns false for a missing key, so check for presence.
    static func lookupEnabled(defaults: UserDefaults = .standard) -> Bool {
        guard defaults.object(forKey: ProductLookupCopy.toggleDefaultsKey) != nil else { return true }
        return defaults.bool(forKey: ProductLookupCopy.toggleDefaultsKey)
    }
}

/// Digits only, 8 to 14 characters (EAN-8, UPC-A, EAN-13, ITF-14).
enum BarcodeLookupValidator {
    static func normalize(_ raw: String) -> String? {
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (8...14).contains(code.count) else { return nil }
        guard code.unicodeScalars.allSatisfy({ $0.value >= 48 && $0.value <= 57 }) else { return nil }
        return code
    }
}

struct LookupHTTPRequest: Equatable, Sendable {
    var url: URL
    var method: String = "GET"
    var headers: [String: String]
    var body: Data? = nil
    var timeout: TimeInterval = OpenFoodFactsConfig.timeout
}

struct LookupHTTPResponse: Equatable, Sendable {
    var status: Int
    var body: Data
}

enum LookupTransportError: Error, Equatable {
    case offline
    case timedOut
    case other
}

/// Injectable transport so tests never touch the network.
protocol ProductLookupTransport: Sendable {
    func execute(_ request: LookupHTTPRequest) async throws -> LookupHTTPResponse
}

/// Refuses HTTP redirects so a lookup request is never re-sent to another URL
/// (Privacy Guardian nice-to-have, 2026-12-16). Returning nil delivers the 3xx response
/// itself, which the parser treats as malformed and falls back to manual entry.
final class NoRedirectLookupDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

/// Platform transport: URLSession. HTTPS only. Ephemeral session, no cookies or cache. Redirects are not followed.
struct URLSessionLookupTransport: ProductLookupTransport {
    func execute(_ request: LookupHTTPRequest) async throws -> LookupHTTPResponse {
        guard request.url.scheme == "https" else { throw LookupTransportError.other }
        var urlRequest = URLRequest(url: request.url, timeoutInterval: request.timeout)
        urlRequest.httpMethod = request.method
        urlRequest.httpBody = request.body
        for (key, value) in request.headers { urlRequest.setValue(value, forHTTPHeaderField: key) }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = request.timeout
        configuration.timeoutIntervalForResource = request.timeout
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (data, response) = try await session.data(for: urlRequest, delegate: NoRedirectLookupDelegate())
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            return LookupHTTPResponse(status: status, body: data)
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .cannotFindHost, .cannotConnectToHost:
                throw LookupTransportError.offline
            case .timedOut:
                throw LookupTransportError.timedOut
            default:
                throw LookupTransportError.other
            }
        }
    }
}

struct OffProductSuggestion: Equatable, Sendable {
    let code: String
    let name: String
    let brand: String?
    let quantity: String?
    var source: OpenFactsSource = OpenFoodFactsConfig.sources[0]

    /// Product name plus quantity, when quantity is present.
    var titleLine: String {
        let q = quantity?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return q.isEmpty ? name : "\(name) · \(q)"
    }

    /// Brand only when non-empty after trimming.
    var brandLine: String? {
        let b = brand?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return b.isEmpty ? nil : b
    }

    /// Link to this product's page on the database that answered.
    var attributionURL: URL? { source.productPageURL(code: code) }
    var attributionText: String { source.attribution }
}

enum ProductLookupOutcome: Equatable, Sendable {
    enum Reason: Equatable, Sendable {
        case offline, notFound, timeout, rateLimitedServer, rateLimitedClient, serviceUnavailable, backingOff, network, malformed, emptyName
    }

    /// The local inventory matched; no network call was made.
    case localMatch
    /// Online lookup is turned off in settings; no network call was made.
    case disabled
    /// Not a GTIN (digits, 8–14); no network call was made.
    case invalidCode
    case found(OffProductSuggestion, fromCache: Bool)
    /// Manual entry stays available.
    case notAvailable(message: String, reason: Reason)
}

/// Reads the flat OFF product object for v2 (numeric status) and v3 (string status).
enum OffResponseParser {
    enum Parsed: Equatable {
        case product(name: String?, brand: String?, quantity: String?)
        case notFound
        /// The code exists in another Open Facts database: try the next host.
        case differentProductType
        case malformed
    }

    private struct Envelope: Decodable {
        struct Product: Decodable {
            let product_name: String?
            let brands: String?
            let quantity: String?
        }
        let statusNumber: Int?
        let statusWord: String?
        let product: Product?

        enum CodingKeys: String, CodingKey { case status, product }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            statusNumber = try? c.decodeIfPresent(Int.self, forKey: .status)
            statusWord = try? c.decodeIfPresent(String.self, forKey: .status)
            product = try? c.decodeIfPresent(Product.self, forKey: .product)
        }
    }

    static func parse(httpStatus: Int, body: Data) -> Parsed {
        let text = String(decoding: body, as: UTF8.self)
        if text.contains("product_found_with_a_different_product_type") { return .differentProductType }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: body) else {
            return httpStatus == 404 ? .notFound : .malformed
        }
        if httpStatus == 404 || envelope.statusNumber == 0 || envelope.statusWord == "failure" || text.contains("\"product_not_found\"") { return .notFound }
        guard (200...299).contains(httpStatus) else { return .malformed }
        guard let product = envelope.product else { return .notFound }
        func clean(_ s: String?) -> String? {
            let t = s?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return t.isEmpty ? nil : t
        }
        return .product(name: clean(product.product_name), brand: clean(product.brands), quantity: clean(product.quantity))
    }
}

/// Local-first lookup with an in-memory cache per tenant, de-duplication of identical
/// lookups, and a client-side limit of 15 network lookups per rolling minute.
actor UnknownBarcodeLookup {
    private let transport: any ProductLookupTransport
    private let userAgent: String
    private let clock: @Sendable () -> Date
    private let apiVersion: String
    private var cache: [String: ProductLookupOutcome] = [:]
    private var inFlight: [String: Task<ProductLookupOutcome, Never>] = [:]
    private var callTimes: [Date] = []
    private var backoffUntil: Date?

    /// Number of requests handed to the transport. For tests and diagnostics.
    private(set) var networkCalls = 0

    init(
        transport: any ProductLookupTransport,
        userAgent: String,
        clock: @escaping @Sendable () -> Date = { Date() },
        apiVersion: String = OpenFoodFactsConfig.apiVersion
    ) {
        self.transport = transport
        self.userAgent = userAgent
        self.clock = clock
        self.apiVersion = apiVersion
    }

    /// localMatch is the result of the existing local inventory match. When true, the
    /// transport is never called.
    func resolve(
        code: String,
        localMatch: Bool,
        tenantKey: String?,
        lookupEnabled: Bool = true
    ) async -> ProductLookupOutcome {
        if localMatch { return .localMatch }
        if !lookupEnabled { return .disabled }
        guard let digits = BarcodeLookupValidator.normalize(code) else { return .invalidCode }
        let tenant = (tenantKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let key = (tenant.isEmpty ? "session" : tenant) + "|" + digits

        if let cached = cache[key] {
            if case .found(let s, _) = cached { return .found(s, fromCache: true) }
            return cached
        }
        if let running = inFlight[key] {
            return await running.value
        }
        let task = Task { await self.performNetworkLookup(digits) }
        inFlight[key] = task
        let outcome = await task.value
        inFlight[key] = nil
        switch outcome {
        case .found:
            cache[key] = outcome
        case .notAvailable(_, let reason) where reason == .notFound || reason == .emptyName:
            cache[key] = outcome
        default:
            break
        }
        return outcome
    }

    /// Tries each database in OpenFoodFactsConfig.sources in order and stops at the first hit.
    /// Every HTTP call takes one slot of the 15-per-minute limit. HTTP 429 or 503 starts a
    /// back-off window and ends this lookup with "Not found, enter manually".
    private func performNetworkLookup(_ digits: String) async -> ProductLookupOutcome {
        if let until = backoffUntil, clock() < until {
            return .notAvailable(message: ProductLookupCopy.notFound, reason: .backingOff)
        }
        var sawNotFound = false
        var sawEmptyName = false
        let startedAt = clock()
        for source in OpenFoodFactsConfig.sources {
            // Cap the whole chain at totalBudget. Each request gets at most the time left.
            let remaining = OpenFoodFactsConfig.totalBudget - clock().timeIntervalSince(startedAt)
            if remaining <= 0 {
                return .notAvailable(message: ProductLookupCopy.notFound, reason: .timeout)
            }
            let now = clock()
            callTimes.removeAll { now.timeIntervalSince($0) >= 60 }
            if callTimes.count >= OpenFoodFactsConfig.maxLookupsPerMinute {
                return .notAvailable(message: ProductLookupCopy.notFound, reason: .rateLimitedClient)
            }
            callTimes.append(now)
            guard let url = source.apiURL(code: digits, version: apiVersion) else {
                return .notAvailable(message: ProductLookupCopy.notFound, reason: .malformed)
            }
            let request = LookupHTTPRequest(
                url: url,
                method: "GET",
                headers: ["User-Agent": userAgent, "Accept": "application/json"],
                body: nil,
                timeout: min(OpenFoodFactsConfig.timeout, remaining)
            )
            let response: LookupHTTPResponse
            do {
                networkCalls += 1
                response = try await transport.execute(request)
            } catch LookupTransportError.offline {
                return .notAvailable(message: ProductLookupCopy.offline, reason: .offline)
            } catch LookupTransportError.timedOut {
                return .notAvailable(message: ProductLookupCopy.notFound, reason: .timeout)
            } catch {
                return .notAvailable(message: ProductLookupCopy.notFound, reason: .network)
            }
            if response.status == 429 || response.status == 503 {
                backoffUntil = clock().addingTimeInterval(OpenFoodFactsConfig.backoff)
                return .notAvailable(
                    message: ProductLookupCopy.notFound,
                    reason: response.status == 429 ? .rateLimitedServer : .serviceUnavailable
                )
            }
            switch OffResponseParser.parse(httpStatus: response.status, body: response.body) {
            case .malformed:
                return .notAvailable(message: ProductLookupCopy.notFound, reason: .malformed)
            case .differentProductType:
                continue
            case .notFound:
                sawNotFound = true
            case .product(let name, let brand, let quantity):
                guard let name else {
                    sawEmptyName = true
                    continue
                }
                return .found(
                    OffProductSuggestion(code: digits, name: name, brand: brand, quantity: quantity, source: source),
                    fromCache: false
                )
            }
        }
        if sawEmptyName && !sawNotFound {
            return .notAvailable(message: ProductLookupCopy.notFound, reason: .emptyName)
        }
        return .notAvailable(message: ProductLookupCopy.notFound, reason: .notFound)
    }
}
