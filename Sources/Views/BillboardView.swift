import SwiftUI

/// Use in a sheet or full screen cover if your host already owns the selected ad.
public struct BillboardView<Content: View>: View {
  let advert: BillboardAd
  let config: BillboardConfiguration
  let paywall: (() -> Content)?
  @Environment(\.dismiss) private var dismiss
  @State private var upgrading = false
  #if !os(watchOS)
    @State private var art: Artwork?
  #endif

  public init(
    advert: BillboardAd, config: BillboardConfiguration = .init(),
    @ViewBuilder paywall: @escaping () -> Content
  ) {
    self.advert = advert
    self.config = config
    self.paywall = paywall
  }
  public init(advert: BillboardAd, config: BillboardConfiguration = .init())
  where Content == EmptyView {
    self.advert = advert
    self.config = config
    self.paywall = nil
  }

  public var body: some View {
    #if os(watchOS)
      EmptyView()
    #else
      if BillboardConfiguration.canPresent && config.allows(advert) {
        Poster(
          ad: advert, artwork: art, style: config.style.resolved(for: advert.category),
          allowsMotion: config.allowsMotion, duration: config.duration,
          haptics: config.allowHaptics, upgrading: upgrading, close: { dismiss() },
          upgrade: paywall == nil ? nil : { upgrading = true }
        )
        .id(advert.id)
        .sheet(isPresented: $upgrading) { paywall?() }
        .task(id: advert.icon) {
          art = nil
          let value = await ArtStore.shared.fetch(advert.icon)
          if !Task.isCancelled { art = value }
        }
      } else {
        Color.clear.onAppear { dismiss() }
      }
    #endif
  }
}

/// For hosts which fetch the ad themselves. Set hideDismissButtonAndTimer for a persistent placement.
public struct BillboardBannerView: View {
  let advert: BillboardAd
  let config: BillboardConfiguration
  let includeShadow: Bool
  let persistent: Bool
  @State private var dismissed: String?
  #if !os(watchOS)
    @State private var art: Artwork?
  #endif

  public init(
    advert: BillboardAd, config: BillboardConfiguration = .init(), includeShadow: Bool = true,
    hideDismissButtonAndTimer: Bool = false
  ) {
    self.advert = advert
    self.config = config
    self.includeShadow = includeShadow
    persistent = hideDismissButtonAndTimer
  }
  public var body: some View {
    #if os(watchOS)
      EmptyView()
    #else
      if BillboardConfiguration.canPresent && config.allows(advert) && dismissed != advert.id {
        Banner(
          ad: advert, artwork: art, style: config.style.resolved(for: advert.category),
          duration: config.duration, allowsMotion: config.allowsMotion,
          close: persistent ? nil : { dismissed = advert.id }
        )
        .id(advert.id)
        .shadow(color: .black.opacity(includeShadow ? 0.12 : 0), radius: 8, y: 4)
        .task(id: advert.icon) {
          art = nil
          let value = await ArtStore.shared.fetch(advert.icon)
          if !Task.isCancelled { art = value }
        }
      }
    #endif
  }
}

/// Self-loading inline ad. An empty or failed request reserves no layout space.
public struct BillboardBanner: View {
  let configuration: BillboardConfiguration
  @State private var selected: BillboardAd?
  public init(configuration: BillboardConfiguration = .init()) {
    self.configuration = configuration
  }

  public var body: some View {
    Group {
      if let selected {
        BillboardBannerView(advert: selected, config: configuration)
      } else {
        Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
      }
    }
    .task(id: configuration.selection) {
      selected = nil
      let next = try? await BillboardViewModel.fetchRandomAd(configuration: configuration)
      if !Task.isCancelled { selected = next }
    }
  }
}
