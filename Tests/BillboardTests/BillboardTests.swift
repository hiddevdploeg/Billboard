import Foundation
import SwiftUI
import Testing

@testable import Billboard

private let fixture = #"""
  {"appStoreID":"6479357934","name":"Helm for App Store Connect","description":"Helm is a native App Store Connect companion built for developers who ship often.","genreID":6026,"minimumAge":4,"icon":"https://is1-ssl.mzstatic.com/image/thumb/helm.jpg","storefront":"us","campaign":{"pt":"123456","ct":"Ship + & = #"}}
  """#

private func parse(_ content: String = fixture) throws -> BillboardAd {
  try JSONDecoder().decode(BillboardAd.self, from: Data(content.utf8))
}

private func feed(_ content: String) -> Data {
  Data("{\"version\":2,\"ads\":[\(content)]}".utf8)
}

@Test func validatedCatalog() throws {
  let ad = try parse()
  #expect(ad.category == .developerTools)
  #expect(try Catalog.parse(feed("null,{},\(fixture),\(fixture)")) == [ad])
  let bad = Data(#"{"version":3,"ads":[]}"#.utf8)
  #expect(throws: URLError.self) { try Catalog.parse(bad) }
  #expect(throws: URLError.self) {
    try Catalog.parse(feed(Array(repeating: "null", count: 5001).joined(separator: ",")))
  }
  #expect(try Catalog.parse(feed("")).isEmpty)
  for (field, value) in [
    ("6479357934", "6479357934?x=1"), ("6479357934", "١"), ("6479357934", "01"),
    ("mzstatic.com", "mzstatic.com.example.org"), ("https://", "http://"),
    ("https://", "https://a@"),
    ("image/thumb", "other/path"), ("helm.jpg", "helm.jpg?q=1"), ("helm.jpg", "helm.jpg#id"),
    ("Helm", "\u{202E}helm"), ("Helm", String(repeating: "a", count: 300)),
    ("\"minimumAge\":4", "\"minimumAge\":0"), ("\"us\"", "\"usa\""),
  ] {
    #expect(try Catalog.parse(feed(fixture.replacingOccurrences(of: field, with: value))).isEmpty)
  }
}

@Test func adCopy() throws {
  let oldCatalog = try parse()
  #expect(oldCatalog.bannerHeadline == oldCatalog.description)
  #expect(oldCatalog.posterHeadline == oldCatalog.name)
  let listing = fixture.replacingOccurrences(
    of: "Helm for App Store Connect", with: "NowPlaying: Music Discovery")
  func withTitle(_ value: String) throws -> BillboardAd {
    try parse(
      listing.replacingOccurrences(
        of: "\"description\":", with: "\"title\":\(value),\"description\":"))
  }
  let original = try withTitle(#""Learn everything about any song""#)
  #expect(original.posterHeadline == "Learn everything about any song")
  #expect(original.bannerName == "NowPlaying")
  #expect(original.bannerHeadline == "Learn everything about any song")
  #expect(original.name == "NowPlaying: Music Discovery")
  #expect(original.description == oldCatalog.description)
  for title in [
    "null", "7", #"" ""#, #""a\nb""#, #""\u202Ebad""#, "\"\(String(repeating: "x", count: 129))\"",
  ] {
    let invalid = try withTitle(title)
    #expect(invalid.title == nil)
    #expect(invalid.bannerHeadline == oldCatalog.description)
  }
  #expect(try withTitle(#""NowPlaying""#).bannerHeadline == oldCatalog.description)
  #expect(try withTitle(#""NowPlaying""#).posterHeadline == "NowPlaying")
  let blank = try parse(fixture.replacingOccurrences(of: oldCatalog.description, with: ""))
  #expect(blank.bannerHeadline == blank.name)
}

@Test func directAppleDestinations() throws {
  let ad = try parse()
  let parts = try #require(URLComponents(url: ad.appStoreLink, resolvingAgainstBaseURL: false))
  #expect(parts.scheme == "https" && parts.host == "apps.apple.com")
  #expect(parts.path == "/app/id6479357934")
  #expect(parts.queryItems?.first(where: { $0.name == "ct" })?.value == "Ship + & = #")
  #expect(ad.appStoreLink.absoluteString.contains("%2B"))
  #expect(ad.reportURL.path == "/report" && ad.reportURL.query == "id=6479357934")
  let invalid = try parse(fixture.replacingOccurrences(of: "123456", with: "bad"))
  #expect(invalid.appStoreLink.query == nil)
}

@Test func macOnlySelectionAndLinks() async throws {
  let mac = #"""
    {"appStoreID":"1504940162","name":"RocketSim for Xcode Simulator","description":"","genreID":6026,"minimumAge":4,"icon":"https://is1-ssl.mzstatic.com/image/thumb/512x512bb.png","storefront":"us","macOnly":true}
    """#
  let ad = try parse(mac)
  let config = BillboardConfiguration()
  #expect(ad.isMacOnly)
  #expect(ad.appStoreLink.absoluteString == "https://apps.apple.com/app/id1504940162?mt=12")
  let regular = try parse()
  #expect(!regular.isMacOnly && config.allows(regular))
  #expect(regular.appStoreLink.query?.hasSuffix("mt=8") == true)
  let withCampaign = try parse(
    fixture.replacingOccurrences(of: #""campaign":"#, with: #""macOnly":true,"campaign":"#))
  #expect(withCampaign.appStoreLink.query?.hasSuffix("mt=12") == true)
  #expect(withCampaign.appStoreLink.absoluteString.contains("%2B"))
  for malformed in ["null", "1", #""true""#] {
    let invalid = mac.replacingOccurrences(of: "true", with: malformed)
    #expect(try Catalog.parse(feed("\(invalid),\(fixture)")) == [regular])
  }
  #if !os(watchOS)
    #expect(!ad.usesStoreOverlay)
  #endif
  #if os(iOS) || os(visionOS)
    #expect(regular.usesStoreOverlay)
  #endif
  let loader = CatalogLoader { _ in feed(mac) }
  let selected = try await BillboardViewModel.select(config, loader: loader) { _, _ in true }
  #if os(macOS) || targetEnvironment(macCatalyst)
    #expect(config.allows(ad))
    #expect(selected == ad)
    #expect(!BillboardConfiguration(excludedIDs: [ad.id]).allows(ad))
    #expect(!BillboardConfiguration(categories: [.music]).allows(ad))
  #else
    #expect(!config.allows(ad))
    #expect(selected == nil)
    if BillboardConfiguration.canPresent {
      let mixed = CatalogLoader { _ in feed("\(mac),\(fixture)") }
      let pick = try await BillboardViewModel.select(config, loader: mixed) { _, _ in true }
      #expect(pick == regular)
    }
  #endif
}

@Test func combinedFiltersAndRatings() throws {
  let ad = try parse()
  #expect(!BillboardConfiguration(excludedIDs: [ad.id], categories: [.developerTools]).allows(ad))
  #expect(
    BillboardConfiguration(categories: [.music]).selection != BillboardConfiguration().selection)
  #expect(!BillboardConfiguration(categories: [.music]).allows(ad))
  #expect(!BillboardConfiguration(categories: []).allows(ad))
  #expect(BillboardConfiguration(excludedIDs: ["7"], categories: [.developerTools]).allows(ad))
  let older = try parse(
    fixture.replacingOccurrences(of: "\"minimumAge\":4", with: "\"minimumAge\":17"))
  #expect(!BillboardConfiguration().allows(older))
  #expect(!BillboardConfiguration(maximumAgeRating: .sixteenPlus).allows(older))
  #expect(BillboardConfiguration(maximumAgeRating: .eighteenPlus).allows(older))
  #expect(AdCategory(genreID: 6023) == .foodAndDrink)
  #expect(AdCategory(genreID: 900001) == .none)
}

@Test func automaticStyleFollowsCategory() {
  #expect(BillboardConfiguration().style == .automatic)
  #expect(BillboardStyle.automatic.resolved(for: .education) == .airtime)
  #expect(BillboardStyle.automatic.resolved(for: .photoAndVideo) == .nocturne)
  #expect(BillboardStyle.automatic.resolved(for: .none) == .aurora)
  #expect(BillboardStyle.automatic.resolved(for: .developerTools) == .blueprint)
  #expect(BillboardStyle.automatic.resolved(for: .travel) == .ticket)
  #expect(BillboardStyle.automatic.resolved(for: .music) == .aurora)
  #expect(BillboardStyle.automatic.resolved(for: .games) == .pop)
  #expect(BillboardStyle.automatic.resolved(for: .books) == .folio)
  #expect(BillboardStyle.automatic.resolved(for: .sports) == .velocity)
  #expect(
    Set(AdCategory.allCases.map { BillboardStyle.automatic.resolved(for: $0) })
      == Set(BillboardStyle.allCases.filter { $0 != .automatic }))
}

@Test func fixedStyleOverridesEveryCategoryWithoutFiltering() throws {
  let ad = try parse()
  for style in BillboardStyle.allCases where style != .automatic {
    let configuration = BillboardConfiguration(style: style)
    #expect(configuration.allows(ad))
    #expect(configuration.selection == BillboardConfiguration().selection)
    for category in AdCategory.allCases {
      #expect(configuration.style.resolved(for: category) == style)
    }
  }
}

private actor Counter {
  var number = 0
  func hit() { number += 1 }
}
@Test func requestsAreCombinedButNeverReusedAfterCompletion() async throws {
  let counted = Counter()
  let loader = CatalogLoader { _ in
    await counted.hit()
    try await Task.sleep(for: .milliseconds(80))
    return feed(fixture)
  }
  let url = BillboardConfiguration.catalogURL
  let unsafe = try #require(URL(string: "http://example.invalid/ads.json"))
  #expect(try await loader.fetch(unsafe).isEmpty)
  #expect(await counted.number == 0)
  guard BillboardConfiguration.canPresent else {
    #expect(try await loader.fetch(url).isEmpty)
    #expect(await counted.number == 0)
    return
  }
  async let a = loader.fetch(url)
  async let b = loader.fetch(url)
  let results = try await (a, b)
  #expect(results.0 == results.1 && results.0.count == 1)
  #expect(await counted.number == 1)
  _ = try await loader.fetch(url)
  #expect(await counted.number == 2)
}

@Test func noNetworkForEmptySelection() async throws {
  let empty = try await BillboardViewModel.fetchRandomAd(configuration: .init(categories: []))
  #expect(empty == nil)
}

@MainActor
@Test func hostIntegration() throws {
  let ad = try parse()
  let cfg = BillboardConfiguration(excludedIDs: ["1596487035"], style: .nocturne)
  _ = Text("Host").showBillboard(when: .constant(false))
  _ = Text("Host").showBillboard(when: .constant(false), configuration: cfg) { Text("Gold") }
  _ = BillboardView(advert: ad, config: cfg)
  _ = BillboardBanner(configuration: cfg)
  _ = BillboardBannerView(advert: ad, config: cfg, hideDismissButtonAndTimer: true)
  #if !os(watchOS)
    _ = ad.appStoreLink.qrCodeView
    #expect(Artwork.decode(Data("invalid".utf8)) == nil)
  #endif
}

#if os(macOS)
  import AppKit

  @MainActor
  @Test func bannerLayout() throws {
    _ = NSApplication.shared
    let listing = try parse(
      fixture.replacingOccurrences(
        of: "\"name\":", with: "\"title\":\"Build with Xcode, Ship with Helm.\",\"name\":"))
    func measure(
      _ style: BillboardStyle, _ duration: TimeInterval,
      width: CGFloat = 390, type: DynamicTypeSize = .large, persistent: Bool = false
    ) -> CGSize {
      NSHostingView(
        rootView: Banner(
          ad: listing, artwork: nil, style: style, duration: duration, close: persistent ? nil : {}
        ).environment(\.dynamicTypeSize, type).frame(width: width)
      ).fittingSize
    }
    let reference = measure(.blueprint, 15)
    #expect(reference == CGSize(width: 390, height: 80))
    for style in BillboardStyle.allCases where style != .automatic {
      #expect(measure(style, 15) == reference)
      #expect(measure(style, 0) == reference)
      #expect(measure(style, 15, persistent: true) == reference)
    }
    let narrow = measure(.ticket, 15, width: 280, type: .accessibility3)
    #expect(narrow.width == 280 && narrow.height > reference.height)
    #expect(narrow == measure(.pop, 0, width: 280, type: .accessibility3))
  }

  @MainActor
  @Test func categoryDoesNotChangeAdContent() throws {
    _ = NSApplication.shared
    let original = try parse()
    let unknown = try parse(fixture.replacingOccurrences(of: "6026", with: "9999"))
    #expect(original.category != unknown.category)
    // Render with a fixed style so a new category cannot introduce a label in either placement.
    func pixels(for ad: BillboardAd, style: BillboardStyle) throws -> Data {
      let previews = VStack(spacing: 0) {
        Poster(ad: ad, artwork: nil, style: style, allowsMotion: false, close: {}, upgrade: nil)
          .frame(width: 390, height: 710)
        Banner(ad: ad, artwork: nil, style: style, duration: 0, close: {}).frame(width: 390)
      }.environment(\.dynamicTypeSize, .large).environment(\.colorScheme, .light)
      let image = try #require(ImageRenderer(content: previews).cgImage)
      return try #require(image.dataProvider?.data) as Data
    }
    for style in BillboardStyle.allCases where style != .automatic {
      let baseline = try pixels(for: original, style: style)
      let changed = try pixels(for: unknown, style: style)
      // Ignore imperceptible rounding differences in antialiased curves.
      let matches =
        baseline == changed
        || baseline.elementsEqual(changed) {
          abs(Int($0) - Int($1)) <= 2
        }
      #expect(matches, "Visible category in \(style.rawValue)")
    }
  }

  @MainActor
  @Test func renderExamples() async throws {
    let env = ProcessInfo.processInfo.environment
    guard let destination = env["BILLBOARD_RENDER_DIR"], let icon = env["BILLBOARD_RENDER_ICON"]
    else { return }
    let directory = URL(fileURLWithPath: destination, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let data = try Data(contentsOf: URL(fileURLWithPath: icon))
    let artwork = try #require(Artwork.decode(data))
    #expect(artwork.image.width <= 384)
    let ad: BillboardAd
    if let file = env["BILLBOARD_RENDER_AD"] {
      ad = try parse(String(contentsOfFile: file, encoding: .utf8))
    } else {
      #expect(artwork.palette.hue > 0.48 && artwork.palette.hue < 0.7)
      ad = try parse()
    }
    func save(_ view: some View, as name: String, after delay: Duration? = nil) async throws {
      _ = NSApplication.shared
      let host = NSHostingView(
        rootView: view.environment(\.locale, Locale(identifier: "en_US"))
          .environment(\.appearsActive, true)
          .environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .large))
      let window = NSWindow(
        contentRect: CGRect(origin: .zero, size: host.fittingSize), styleMask: [.borderless],
        backing: .buffered, defer: false)
      window.isOpaque = false
      window.backgroundColor = .clear
      window.contentView = host
      host.layoutSubtreeIfNeeded()
      if let delay {
        try await Task.sleep(for: delay)
        host.layoutSubtreeIfNeeded()
      }
      let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
      host.cacheDisplay(in: host.bounds, to: bitmap)
      let png = try #require(bitmap.representation(using: .png, properties: [:]))
      window.contentView = nil
      try png.write(to: directory.appending(path: name + ".png"))
    }
    for style in BillboardStyle.allCases where style != .automatic {
      if let choice = env["BILLBOARD_RENDER_STYLE"], choice != style.rawValue { continue }
      let poster = Poster(
        ad: ad, artwork: artwork, style: style, allowsMotion: true, duration: 15,
        close: {}, upgrade: {})
      try await save(
        poster.frame(width: 470, height: 690), as: style.rawValue + "-mac", after: .seconds(1))
      if ad.isMacOnly {
        try await save(
          poster.frame(width: 820, height: 540), as: style.rawValue + "-wide", after: .seconds(1))
      }
      try await save(
        Banner(ad: ad, artwork: artwork, style: style, duration: 15, close: {})
          .frame(width: 390).padding(8), as: style.rawValue + "-banner", after: .seconds(4.5))
      try await save(
        Banner(ad: ad, artwork: artwork, style: style, duration: 0, close: {})
          .frame(width: 390).padding(8), as: style.rawValue + "-close")
    }
  }

  @Test func liveCatalogSmoke() async throws {
    guard ProcessInfo.processInfo.environment["BILLBOARD_LIVE"] == "1" else { return }
    let ads = try await BillboardViewModel.fetchAllAds()
    #expect(!ads.isEmpty)
    let hero = try #require(ads.first(where: { $0.appStoreID == "6479357934" }))
    #expect(hero.category == .developerTools)
    let art = await ArtStore.shared.fetch(hero.icon)
    #expect(art != nil)
    let hidden = try await BillboardViewModel.fetchRandomAd(
      configuration: .init(excludedIDs: ads.map(\.id)))
    #expect(hidden == nil)
    print("Live catalog decoded \(ads.count) unique ads.")
  }
#endif

@Test func dismissalPolicy() {
  let defaults = BillboardConfiguration()
  #expect(defaults.duration == 15)
  #expect(BillboardConfiguration(advertDuration: 0).duration == 0)
  #expect(BillboardConfiguration(advertDuration: .nan).duration == 15)
  #expect(BillboardConfiguration(advertDuration: .infinity).duration == 15)
  var timer = Countdown(defaults.duration)
  #expect(timer.fraction(elapsed: 0) == 0)
  #expect(timer.fraction(elapsed: 7.5) == 0.5)
  #expect(timer.fraction(elapsed: 21) == 1)
  #expect(Countdown(0).fraction(elapsed: 0) == 1)
  timer.advance(elapsed: 0.35)
  #expect(timer.seconds == 15 && !timer.finished)
  timer.advance(elapsed: 14.95)
  #expect(timer.seconds == 1 && !timer.finished)
  timer.skipForDebug()
  #if DEBUG
    #expect(timer.finished)
  #else
    #expect(!timer.finished)
  #endif
  timer.advance(elapsed: 15)
  #expect(timer.finished && timer.seconds == 0)
  var short = Countdown(1.25)
  short.advance(elapsed: 1.2)
  #expect(!short.finished)
  short.advance(elapsed: 1.27)
  #expect(short.finished)
}

@Test func offlineCancellationAndEligibility() async throws {
  guard BillboardConfiguration.canPresent else { return }
  let valid = CatalogLoader { _ in feed(fixture) }
  let allowed = BillboardConfiguration(categories: [.developerTools])
  let blocked = BillboardConfiguration(excludedIDs: ["6479357934"], categories: [.developerTools])
  let wrong = BillboardConfiguration(categories: [.travel])
  for filter in [blocked, wrong] {
    let match = try await BillboardViewModel.select(filter, loader: valid) { _, _ in
      Issue.record("Excluded ads must never request Apple metadata.")
      return true
    }
    #expect(match == nil)
  }
  let ad = try await BillboardViewModel.select(allowed, loader: valid) { _, age in age == 4 }
  #expect(ad?.appStoreID == "6479357934")
  let unavailable = try await BillboardViewModel.select(allowed, loader: valid) { _, _ in false }
  #expect(unavailable == nil)
  let offline = CatalogLoader { _ in throw URLError(.notConnectedToInternet) }
  await #expect(throws: URLError.self) {
    _ = try await BillboardViewModel.select(allowed, loader: offline) { _, _ in true }
  }
  let pending = Task {
    try await BillboardViewModel.select(allowed, loader: valid) { _, _ in
      try? await Task.sleep(for: .milliseconds(100))
      return true
    }
  }
  try await Task.sleep(for: .milliseconds(10))
  pending.cancel()
  await #expect(throws: CancellationError.self) { try await pending.value }
}
