import Billboard
import SwiftUI

@main
struct BillboardSample: App {
  var body: some Scene { WindowGroup { SampleView() } }
}

struct SampleView: View {
  @State private var showAd = false
  @State private var catalog: [BillboardAd] = []
  @State private var appID = "6479357934"
  @State private var style = BillboardStyle.automatic
  @State private var loading = true
  @State private var withPaywall = true
  @State private var openedPreview = false
  @State private var bannerID = UUID()

  private var selected: BillboardAd? {
    catalog.first { $0.id == appID }
  }

  private var configuration: BillboardConfiguration {
    // The sample keeps one app selected for comparison. Real hosts can omit excludedIDs.
    BillboardConfiguration(excludedIDs: catalog.filter { $0.id != appID }.map(\.id), style: style)
  }

  var body: some View {
    #if os(watchOS)
      Text("No ads on Apple Watch")
    #else
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text("Billboard").font(.largeTitle.bold())
          if let selected {
            Picker("App", selection: $appID) {
              ForEach(catalog) { ad in
                Text(ad.name).tag(ad.id)
              }
            }
            Picker("Style", selection: $style) {
              Text("Automatic by category").tag(BillboardStyle.automatic)
              ForEach(BillboardStyle.allCases.filter { $0 != .automatic }, id: \.self) { item in
                Text(item.rawValue.capitalized).tag(item)
              }
            }
            Text(
              style == .automatic
                ? "\(selected.category.title) uses \(style.resolved(for: selected.category).rawValue.capitalized)."
                : "All categories use \(style.rawValue.capitalized)."
            )
            .font(.subheadline).foregroundStyle(.secondary)
            BillboardBannerView(advert: selected, config: configuration)
              .id(bannerID)
            Button("Restart banner") { bannerID = UUID() }
            Toggle("Offer Remove Ads", isOn: $withPaywall)
            Button {
              showAd = true
            } label: {
              Text("Show full screen").frame(maxWidth: .infinity, minHeight: 36)
            }.buttonStyle(.borderedProminent)
          } else if loading {
            ProgressView("Loading apps…")
          } else {
            Text("No example available. Check your connection and reopen the sample.")
          }
        }.padding(24).frame(maxWidth: 560)
      }
      .task {
        guard catalog.isEmpty else { return }
        defer { loading = false }
        guard let ads = try? await BillboardViewModel.fetchAllAds(), !Task.isCancelled else {
          return
        }
        let arguments = ProcessInfo.processInfo.arguments
        // The picker only includes the sample's default 4+ audience.
        catalog = ads.filter { $0.minimumAge <= BillboardAgeRating.fourPlus.rawValue }
          .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        if let requestedID = arguments.first(where: { $0.hasPrefix("--app-id=") }) {
          appID = String(requestedID.dropFirst("--app-id=".count))
        } else if selected == nil, let first = catalog.first {
          appID = first.id
        }
        // Use --style=automatic alone, or pass e.g. --style=airtime --app-id=6755610665.
        if !openedPreview, selected != nil,
          let item = BillboardStyle.allCases.first(where: {
            arguments.contains("--style=" + $0.rawValue)
          })
        {
          openedPreview = true
          style = item
          showAd = !arguments.contains("--inline")
        }
      }
      .modifier(SampleAd(showAd: $showAd, configuration: configuration, withPaywall: withPaywall))
    #endif
  }
}

struct SampleAd: ViewModifier {
  @Binding var showAd: Bool
  let configuration: BillboardConfiguration
  let withPaywall: Bool

  func body(content: Content) -> some View {
    if withPaywall {
      content.showBillboard(when: $showAd, configuration: configuration) { SampleUpgrade() }
    } else {
      content.showBillboard(when: $showAd, configuration: configuration)
    }
  }
}

struct SampleUpgrade: View {
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    VStack(spacing: 20) {
      Text("Example paywall").font(.title.bold())
      Text("Your app handles upgrades. This sample makes no purchases.")
      Button("Done") { dismiss() }
    }.padding(30)
  }
}
