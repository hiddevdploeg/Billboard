import Foundation

public struct BillboardAd: Identifiable, Hashable, Sendable, Decodable {
  public var id: String { appStoreID }
  public let appStoreID: String
  public let name: String
  public let description: String
  /// Short promotional copy, when the catalog provides it.
  public let title: String?
  public let genreID: Int
  public let icon: URL
  public let minimumAge: Int
  public let storefront: String
  /// Apple lists this as a Mac-only app, separate from universal purchases.
  public let isMacOnly: Bool
  public var category: AdCategory { AdCategory(genreID: genreID) }

  private struct Campaign: Decodable, Hashable, Sendable {
    let pt: String
    let ct: String
    var valid: Bool {
      let allowed = CharacterSet.alphanumerics.union(
        CharacterSet(charactersIn: " []/\\-~+=<>:;,._‘“*&$%#@?!|{}()'\""))
      return pt.isDigits(length: 1...20) && (1...30).contains(ct.unicodeScalars.count)
        && ct.unicodeScalars.allSatisfy(allowed.contains)
        && !ct.hasPrefix(" ") && !ct.hasSuffix(" ")
    }
  }
  private let campaign: Campaign?
  var providerToken: String? { campaign?.pt }
  var campaignToken: String? { campaign?.ct }

  enum CodingKeys: String, CodingKey {
    case appStoreID, name, title, description, genreID, icon, minimumAge, storefront, macOnly,
      campaign
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    appStoreID = try c.decode(String.self, forKey: .appStoreID)
    name = try c.decode(String.self, forKey: .name)
    // An optional headline must never make an otherwise usable listing disappear.
    if let value = try? c.decode(String.self, forKey: .title),
      value.count <= 128,
      value.unicodeScalars.allSatisfy({
        !$0.properties.isBidiControl && !CharacterSet.controlCharacters.contains($0)
      })
    {
      let trimmed = value.trimmingCharacters(in: .whitespaces)
      title = trimmed.isEmpty ? nil : trimmed
    } else {
      title = nil
    }
    description = try c.decode(String.self, forKey: .description)
    genreID = try c.decode(Int.self, forKey: .genreID)
    icon = try c.decode(URL.self, forKey: .icon)
    minimumAge = try c.decode(Int.self, forKey: .minimumAge)
    storefront = try c.decode(String.self, forKey: .storefront)
    isMacOnly = c.contains(.macOnly) ? try c.decode(Bool.self, forKey: .macOnly) : false
    let candidate = try? c.decode(Campaign.self, forKey: .campaign)
    campaign = candidate?.valid == true ? candidate : nil
    guard appStoreID.isDigits(length: 1...15), !appStoreID.hasPrefix("0"),
      !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      name.count <= 128, description.count <= 250, genreID > 0,
      (name + description).unicodeScalars.allSatisfy({
        !$0.properties.isBidiControl && !CharacterSet.controlCharacters.contains($0)
      }),
      [4, 9, 12, 13, 16, 17, 18].contains(minimumAge),
      storefront.utf8.count == 2, storefront.utf8.allSatisfy({ (97...122).contains($0) }),
      icon.isAppleArtwork
    else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "Invalid Billboard entry"))
    }
  }

  /// Migrated listings keep their original 1.x headline. New listings can use the app name.
  var posterHeadline: String { title ?? name }

  // App Store names often append a subtitle after the product name.
  var bannerName: String {
    guard let separator = name.range(of: ": "), separator.lowerBound > name.startIndex else {
      return name
    }
    return String(name[..<separator.lowerBound])
  }

  var bannerHeadline: String {
    if let title, title != bannerName && title != name { return title }
    let summary = description.trimmingCharacters(in: .whitespacesAndNewlines)
    return summary.isEmpty ? name : summary
  }

  /// Always constructed locally. A feed cannot supply an arbitrary click destination.
  public var appStoreLink: URL {
    var c = URLComponents()
    c.scheme = "https"
    c.host = "apps.apple.com"
    c.path = "/app/id" + appStoreID
    var items: [URLQueryItem] = []
    if let campaign {
      items = [
        URLQueryItem(name: "pt", value: campaign.pt), URLQueryItem(name: "ct", value: campaign.ct),
      ]
    }
    if isMacOnly || campaign != nil {
      items.append(URLQueryItem(name: "mt", value: isMacOnly ? "12" : "8"))
      c.queryItems = items
      c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
    }
    return c.url!  // Fixed origin, numeric ID and URLComponents-encoded values.
  }

  public var reportURL: URL {
    URL(string: "https://billboard-modum.vercel.app/report?id=" + appStoreID)!
  }
}

extension String {
  func isDigits(length: ClosedRange<Int>) -> Bool {
    length.contains(utf8.count) && utf8.allSatisfy { (48...57).contains($0) }
  }
}

extension URL {
  var safeHTTPS: Bool {
    scheme == "https" && host?.isEmpty == false && user == nil && password == nil
      && port == nil && fragment == nil && absoluteString.utf8.count < 2048
  }
  var isAppleArtwork: Bool {
    safeHTTPS && host?.hasSuffix(".mzstatic.com") == true && path.hasPrefix("/image/")
      && query == nil
  }
}

struct Catalog: Decodable {
  struct Row: Decodable {
    let ad: BillboardAd?
    init(from decoder: Decoder) throws { ad = try? BillboardAd(from: decoder) }
  }
  let version: Int
  let ads: [Row]

  static func parse(_ data: Data) throws -> [BillboardAd] {
    let catalog = try JSONDecoder().decode(Catalog.self, from: data)
    guard catalog.version == 2, catalog.ads.count <= 5000 else {
      throw URLError(.cannotParseResponse)
    }
    var ids = Set<String>()
    return catalog.ads.compactMap(\.ad).filter { ids.insert($0.id).inserted }
  }
}
