import Billboard
import SwiftUI

@main
struct BillboardSample: App {
  var body: some Scene { WindowGroup { SampleView() } }
}

struct SampleView: View {
  @State private var showAd = false
  @State private var helm: BillboardAd?
  @State private var style = BillboardStyle.automatic
  @State private var excludes: [String] = []
  @State private var loading = true
  @State private var withPaywall = true
  @State private var openedPreview = false

  private var configuration: BillboardConfiguration {
    BillboardConfiguration(excludedIDs: excludes, style: style)
  }

  var body: some View {
    #if os(watchOS)
      Text("No ads on Apple Watch")
    #else
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text("Billboard").font(.largeTitle.bold())
          Text("See how the same app looks in each design.")
          if let helm {
            BillboardBannerView(
              advert: helm, config: configuration, hideDismissButtonAndTimer: true)
          } else {
            Text(
              loading
                ? "Loading Helm…"
                : "Helm is unavailable. Check your connection and reopen the sample.")
          }
          Toggle("Offer Remove Ads", isOn: $withPaywall)
          ForEach(BillboardStyle.allCases, id: \.rawValue) { item in
            Button {
              style = item
              showAd = true
            } label: {
              Text(item.rawValue.capitalized).frame(maxWidth: .infinity, minHeight: 36)
            }.buttonStyle(.bordered).disabled(helm == nil)
          }
        }.padding(24).frame(maxWidth: 560)
      }
      .task {
        // This demo pins one eligible example. Normal integrations can omit this block.
        defer { loading = false }
        guard let catalog = try? await BillboardViewModel.fetchAllAds(), !Task.isCancelled else {
          return
        }
        let id = "6479357934"
        excludes = catalog.filter { $0.id != id }.map(\.id)
        helm = catalog.first { $0.id == id }
        // Launch a reproducible design preview in Xcode with e.g. --style=pop.
        let arguments = ProcessInfo.processInfo.arguments
        if !openedPreview, helm != nil,
          let item = BillboardStyle.allCases.first(where: {
            arguments.contains("--style=" + $0.rawValue)
          })
        {
          openedPreview = true
          style = item
          showAd = true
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
