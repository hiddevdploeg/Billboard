import Foundation

/// Leave a placement on `.automatic` to match each app's category, or choose any one
/// design to use it for every eligible app in that placement.
public enum BillboardStyle: String, CaseIterable, Sendable {
  case automatic, aurora, blueprint, ticket, folio, pop, velocity, airtime, nocturne

  /// A fixed choice is returned unchanged, even when the category is unknown.
  public func resolved(for category: AdCategory) -> Self {
    guard self == .automatic else { return self }
    switch category {
    case .developerTools, .utilities, .finance, .productivity, .business, .reference, .medical,
      .graphicsAndDesign:
      return .blueprint
    case .travel, .navigation, .foodAndDrink: return .ticket
    case .books, .news, .magazinesAndNewspapers: return .folio
    case .entertainment, .games, .stickers: return .pop
    case .sports, .health: return .velocity
    case .education, .shopping, .socialNetworking: return .airtime
    case .photoAndVideo, .lifestyle: return .nocturne
    case .music, .weather, .none: return .aurora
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
  /// Defaults to `.automatic`. Use e.g. `BillboardConfiguration(style: .nocturne)`
  /// to keep full-screen and inline ads in the same style regardless of category.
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

  /// A style change should redraw the current ad without fetching a new one
  /// or restarting its countdown.
  struct Selection: Equatable {
    let url: URL
    let excludedIDs: [String]
    let categories: [AdCategory]
    let maximumAgeRating: BillboardAgeRating
  }

  var selection: Selection {
    Selection(
      url: adsJSONURL, excludedIDs: excludedIDs, categories: categories,
      maximumAgeRating: maximumAgeRating)
  }

  /// Checks local platform, age, category and ID filters. For storefront availability,
  /// use BillboardViewModel.fetchRandomAd(configuration:).
  public func allows(_ ad: BillboardAd) -> Bool {
    #if !os(macOS) && !targetEnvironment(macCatalyst)
      if ad.isMacOnly { return false }
    #endif
    return ad.minimumAge <= maximumAgeRating.rawValue && categories.contains(ad.category)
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
