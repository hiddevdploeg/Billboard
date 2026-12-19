import SwiftUI

extension View {
  public func showBillboard(
    when requested: Binding<Bool>, configuration: BillboardConfiguration = .init()
  ) -> some View {
    modifier(
      BillboardPresentation<EmptyView>(
        requested: requested, configuration: configuration, paywall: nil))
  }

  public func showBillboard<Paywall: View>(
    when requested: Binding<Bool>, configuration: BillboardConfiguration = .init(),
    @ViewBuilder paywall: @escaping () -> Paywall
  ) -> some View {
    modifier(
      BillboardPresentation(requested: requested, configuration: configuration, paywall: paywall))
  }
}

struct PresentationRequest: Equatable {
  var requested: Bool
  let selection: BillboardConfiguration.Selection
}

@MainActor
struct BillboardPresentation<Paywall: View>: ViewModifier {
  @Binding var requested: Bool
  let configuration: BillboardConfiguration
  let paywall: (() -> Paywall)?
  @State private var selected: BillboardAd?

  @ViewBuilder private func poster(ad: BillboardAd) -> some View {
    if let paywall {
      BillboardView(advert: ad, config: configuration, paywall: paywall)
    } else {
      BillboardView(advert: ad, config: configuration)
    }
  }

  func body(content: Content) -> some View {
    let request = PresentationRequest(requested: requested, selection: configuration.selection)
    content
      #if os(macOS)
        .sheet(item: $selected, onDismiss: { requested = false }) { ad in poster(ad: ad) }
      #elseif !os(watchOS)
        .fullScreenCover(item: $selected, onDismiss: { requested = false }) { ad in poster(ad: ad) }
      #endif
      .task(id: request) {
        guard requested else {
          selected = nil
          return
        }
        guard selected == nil else {
          if let selected, !configuration.allows(selected) {
            self.selected = nil
            requested = false
          }
          return
        }
        let value = try? await BillboardViewModel.fetchRandomAd(configuration: configuration)
        guard !Task.isCancelled, requested else { return }
        guard let value else {
          requested = false
          return
        }
        selected = value
      }
      .onDisappear {
        // A full screen presentation can make its own presenter disappear.
        if selected == nil { requested = false }
      }
  }
}
