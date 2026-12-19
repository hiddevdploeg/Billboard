import Foundation

public enum BillboardStyle: String, CaseIterable, Sendable {
  case automatic, aurora, blueprint, ticket, folio, pop, velocity

  public func resolved(for category: AdCategory) -> Self {
    guard self == .automatic else { return self }
    switch category {
    case .developerTools, .utilities, .finance, .productivity, .business, .reference, .medical,
      .education, .graphicsAndDesign:
      return .blueprint
    case .travel, .navigation, .foodAndDrink, .shopping: return .ticket
    case .books, .news, .magazinesAndNewspapers, .lifestyle: return .folio
    case .entertainment, .games, .stickers, .socialNetworking: return .pop
    case .sports, .health: return .velocity
    default: return .aurora
    }
  }
}

/// The highest App Store rating suitable for this placement. Defaults to the most restrictive value.
public enum BillboardAgeRating: Int, Sendable, CaseIterable {
  case fourPlus = 4
  case ninePlus = 9
  case thirteenPlus = 13
  case sixteenPlus = 16
  case eighteenPlus = 18
}

public struct BillboardConfiguration: Sendable, Equatable {
  public static let catalogURL = URL(string: "https://billboard-modum.vercel.app/api/v2/ads.json")!
  public let adsJSONURL: URL
  public let duration: TimeInterval
  public let allowHaptics: Bool
  public let excludedIDs: [String]
  public let categories: [AdCategory]
  public let style: BillboardStyle
  public let maximumAgeRating: BillboardAgeRating
  public let allowsMotion: Bool

  public init(
    adsJSONURL: URL = Self.catalogURL, allowHaptics: Bool = true, advertDuration: TimeInterval = 15,
    excludedIDs: [String] = [],
    categories: [AdCategory] = AdCategory.allCases, style: BillboardStyle = .automatic,
    maximumAgeRating: BillboardAgeRating = .fourPlus, allowsMotion: Bool = true
  ) {
    self.duration = Countdown(advertDuration).duration
    self.allowHaptics = allowHaptics
    self.adsJSONURL = adsJSONURL
    self.excludedIDs = excludedIDs
    self.categories = categories
    self.style = style
    self.maximumAgeRating = maximumAgeRating
    self.allowsMotion = allowsMotion
  }

  func allows(_ ad: BillboardAd) -> Bool {
    ad.minimumAge <= maximumAgeRating.rawValue && categories.contains(ad.category)
      && !excludedIDs.contains(ad.appStoreID)
  }

  static var canPresent: Bool {
    #if os(watchOS) || APPCLIP || BILLBOARD_DISABLE_ADS
      false
    #else
      Bundle.main.bundleURL.pathExtension != "appex"
        && Bundle.main.object(forInfoDictionaryKey: "NSExtension") == nil
        && Bundle.main.object(forInfoDictionaryKey: "NSAppClip") == nil
    #endif
  }
}
