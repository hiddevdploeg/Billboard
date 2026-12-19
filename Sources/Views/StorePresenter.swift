#if !os(watchOS)
  import SwiftUI
  import StoreKit

  #if os(iOS) || os(visionOS)
    extension BillboardAd {
      /// Uses the same Apple provider and campaign tokens as the direct link.
      func storeConfiguration() -> SKOverlay.AppConfiguration {
        let value = SKOverlay.AppConfiguration(appIdentifier: appStoreID, position: .bottom)
        value.userDismissible = true
        value.providerToken = providerToken
        value.campaignToken = campaignToken
        return value
      }
    }
  #endif

  /// SwiftUI owns the window scene, presentation lifetime and dismissal.
  struct StorePresenter: ViewModifier {
    let ad: BillboardAd
    @Binding var presented: Bool
    let covered: Bool
    @State private var visible = false
    func body(content: Content) -> some View {
      #if os(iOS) || os(visionOS)
        content
          .appStoreOverlay(isPresented: $visible) { ad.storeConfiguration() }
          .onAppear { visible = presented && !covered }
          .onChange(of: presented) { _, requested in visible = requested && !covered }
          .onChange(of: covered) { _, covered in visible = presented && !covered }
          .onChange(of: visible) { _, shown in
            // An explicit StoreKit dismissal stays dismissed. Opening a sheet is temporary.
            if !shown && !covered { presented = false }
          }
          .onDisappear { visible = false }
      #else
        content
      #endif
    }
  }

  struct StoreAction<Label: View>: View {
    let ad: BillboardAd
    @Binding var presented: Bool
    @ViewBuilder var label: () -> Label
    var body: some View {
      #if os(iOS) || os(visionOS)
        Button {
          presented = true
        } label: {
          label()
        }
        .accessibilityLabel(Text("Show \(ad.name) in the App Store", bundle: .module))
      #else
        Destination(url: ad.appStoreLink) { label() }
          .accessibilityLabel(Text("View \(ad.name) on the App Store", bundle: .module))
      #endif
    }
  }
#endif
