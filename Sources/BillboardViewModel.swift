import Foundation

#if !os(watchOS)
  import StoreKit
#endif

/// A shared, read-only catalog. Only in-flight requests are shared. No persistent user state.
actor CatalogLoader {
  static let shared = CatalogLoader()
  typealias Load = @Sendable (URL) async throws -> Data
  private var pending: [URL: Task<[BillboardAd], Error>] = [:]
  private let load: Load

  init(load: @escaping Load = { try await Transport.data($0, limit: 2_000_000) }) {
    self.load = load
  }

  func fetch(_ url: URL) async throws -> [BillboardAd] {
    guard BillboardConfiguration.canPresent, url.safeHTTPS else { return [] }
    try Task.checkCancellation()
    let task: Task<[BillboardAd], Error>
    let owner = pending[url] == nil
    if let running = pending[url] {
      task = running
    } else {
      task = Task { [load] in try Catalog.parse(await load(url)) }
      pending[url] = task
    }
    defer { if owner { pending[url] = nil } }
    let ads = try await task.value
    try Task.checkCancellation()
    return ads
  }
}

private final class NoRedirects: NSObject, URLSessionTaskDelegate, Sendable {
  func urlSession(
    _ session: URLSession, task: URLSessionTask,
    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
    completionHandler: @escaping @Sendable (URLRequest?) -> Void
  ) {
    completionHandler(nil)
  }
}

enum Transport {
  static let session: URLSession = {
    let c = URLSessionConfiguration.ephemeral
    c.timeoutIntervalForRequest = 4
    c.timeoutIntervalForResource = 7
    c.waitsForConnectivity = false
    c.httpShouldSetCookies = false
    c.httpCookieStorage = nil
    c.urlCache = nil
    c.urlCredentialStorage = nil
    c.httpMaximumConnectionsPerHost = 3
    return URLSession(configuration: c, delegate: NoRedirects(), delegateQueue: nil)
  }()

  static func data(_ url: URL, limit: Int) async throws -> Data {
    guard BillboardConfiguration.canPresent, url.safeHTTPS else { throw URLError(.badURL) }
    let (bytes, response) = try await session.bytes(from: url)
    defer { bytes.task.cancel() }
    guard (response as? HTTPURLResponse)?.statusCode == 200,
      response.expectedContentLength <= limit
    else { throw URLError(.badServerResponse) }
    var data = Data()
    for try await byte in bytes {
      guard data.count < limit else { throw URLError(.dataLengthExceedsMaximum) }
      data.append(byte)
    }
    return data
  }
}

public enum BillboardViewModel {
  public static func fetchAllAds(from url: URL = BillboardConfiguration.catalogURL) async throws
    -> [BillboardAd]
  {
    try await CatalogLoader.shared.fetch(url)
  }

  public static func fetchRandomAd(
    excludedIDs: [String] = [], categories: [AdCategory] = AdCategory.allCases
  ) async throws -> BillboardAd? {
    try await fetchRandomAd(configuration: .init(excludedIDs: excludedIDs, categories: categories))
  }

  public static func fetchRandomAd(
    from url: URL, excludedIDs: [String] = [],
    categories: [AdCategory] = AdCategory.allCases
  ) async throws -> BillboardAd? {
    try await fetchRandomAd(
      configuration: .init(adsJSONURL: url, excludedIDs: excludedIDs, categories: categories))
  }

  public static func fetchRandomAd(configuration: BillboardConfiguration) async throws
    -> BillboardAd?
  {
    try await select(configuration, loader: .shared, verify: availableHere)
  }

  static func select(
    _ configuration: BillboardConfiguration, loader: CatalogLoader,
    verify: @Sendable (BillboardAd, Int) async throws -> Bool
  ) async throws -> BillboardAd? {
    guard BillboardConfiguration.canPresent, !configuration.categories.isEmpty else { return nil }
    let ads = try await loader.fetch(configuration.adsJSONURL)
    guard let ad = ads.filter(configuration.allows).randomElement() else { return nil }
    let eligible = try await verify(ad, configuration.maximumAgeRating.rawValue)
    try Task.checkCancellation()
    return eligible ? ad : nil
  }

  // A different storefront needs a fresh availability check. Do not send the location to Billboard.
  static func availableHere(_ ad: BillboardAd, _ ageLimit: Int) async throws -> Bool {
    #if os(watchOS)
      return false
    #else
      var region = Locale.current.region?.identifier.lowercased()
      if let store = await Storefront.current {
        region = Locale(identifier: "en_" + store.countryCode).region?.identifier.lowercased()
      }
      guard let region, region.count == 2, region.utf8.allSatisfy({ (97...122).contains($0) })
      else { return false }
      if ad.storefront == region { return true }
      struct Lookup: Decodable {
        struct App: Decodable {
          let trackId: Int
          let contentAdvisoryRating: String?
        }
        let results: [App]
      }
      guard let url = URL(string: "https://itunes.apple.com/lookup?id=\(ad.id)&country=\(region)")
      else { return false }
      let data = try await Transport.data(url, limit: 512_000)
      return try JSONDecoder().decode(Lookup.self, from: data).results.contains { result in
        guard String(result.trackId) == ad.id, let text = result.contentAdvisoryRating,
          text.hasSuffix("+"),
          let age = Int(text.dropLast()), [4, 9, 12, 13, 16, 17, 18].contains(age)
        else { return false }
        return age <= ageLimit
      }
    #endif
  }
}
