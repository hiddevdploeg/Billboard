#if !os(watchOS)
  import SwiftUI
  import CoreImage.CIFilterBuiltins

  extension URL {
    @MainActor public var qrCodeView: some View { QRCodeView(url: self) }
  }
  public struct QRCodeView: View {
    public let url: URL
    public init(url: URL) { self.url = url }

    private var qrImage: CGImage? {
      let filter = CIFilter.qrCodeGenerator()
      filter.message = Data(url.absoluteString.utf8)
      filter.correctionLevel = "M"
      guard let output = filter.outputImage else { return nil }
      return CIContext().createCGImage(output, from: output.extent)
    }
    public var body: some View {
      if let image = qrImage {
        Image(decorative: image, scale: 1).interpolation(.none).resizable().scaledToFit()
          .padding(32).background(.white).accessibilityElement()
          .accessibilityLabel("QR code for \(url.host ?? "link")")
          .accessibilityValue(url.absoluteString)
      } else {
        Text(url.absoluteString)
      }
    }
  }

  struct Destination<Label: View>: View {
    let url: URL
    @ViewBuilder var label: () -> Label
    #if os(tvOS)
      @State private var scan = false
    #endif

    var body: some View {
      #if os(tvOS)
        Button {
          scan = true
        } label: {
          label()
        }
        .sheet(isPresented: $scan) {
          VStack(spacing: 28) {
            Text("Scan with your phone", bundle: .module).font(.title)
            url.qrCodeView.frame(width: 360, height: 360)
            Text(url.absoluteString).font(.caption)
            Button(String(localized: "Close", bundle: .module)) { scan = false }
          }.padding()
        }
      #else
        Link(destination: url) { label() }
      #endif
    }
  }

  /// A compact label matching Billboard 1.x. Give the interactive surface a larger hit area.
  struct BillboardAdInfoLabel: View {
    let tint: Color
    @ScaledMetric(relativeTo: .caption2) private var size: CGFloat = 10
    var body: some View {
      Text("AD")
        #if os(tvOS)
          .font(.system(.caption, design: .rounded, weight: .heavy).smallCaps())
          .padding(.vertical, 6).padding(.horizontal, 12)
        #else
          .font(.system(size: size, weight: .heavy, design: .rounded))
          .offset(x: 0.5)
          .frame(minWidth: max(26, size * 2.6), minHeight: max(16, size * 1.6))
        #endif
        .fixedSize()
        .foregroundStyle(tint)
        .background(tint.quinary, in: .capsule)
        .accessibilityLabel(Text("Advertisement", bundle: .module))
    }
  }

  struct BillboardDismissButton: View {
    let action: () -> Void
    var body: some View {
      Button(role: .close, action: action)
        .buttonBorderShape(.circle)
        #if !os(tvOS)
          .controlSize(.large)
        #endif
        .labelStyle(.iconOnly)
        .accessibilityLabel(Text("Close ad", bundle: .module))
        .accessibilitySortPriority(2)
        #if os(macOS)
          .keyboardShortcut(.cancelAction)
        #endif
    }
  }

  struct InfoButton: View {
    let ad: BillboardAd
    let tint: Color
    @Binding var open: Bool
    var inline = false
    @ScaledMetric(relativeTo: .caption2) private var badgeSize: CGFloat = 8.5
    var body: some View {
      Button {
        open = true
      } label: {
        if inline {
          Text("AD")
            #if os(tvOS)
              .font(.system(.caption, design: .rounded, weight: .heavy))
            #else
              .font(.system(size: badgeSize, weight: .heavy, design: .rounded))
            #endif
            .foregroundStyle(tint)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(tint.opacity(0.16), in: .rect(cornerRadius: 4))
            .padding(.bottom, 4)
            .frame(minWidth: 44, minHeight: 44, alignment: .bottomLeading)
            .contentShape(Rectangle())
        } else {
          HStack(spacing: 5) {
            BillboardAdInfoLabel(tint: tint)
            Image(systemName: "info.circle").font(.footnote.bold()).foregroundStyle(tint)
          }
          .frame(minWidth: 44, minHeight: 44)
          .contentShape(Rectangle())
        }
      }
      .buttonStyle(.plain)
      .accessibilityLabel(Text("Advertisement. Why this ad and how to report it", bundle: .module))
      .sheet(isPresented: $open) {
        ScrollView {
          VStack(alignment: .leading, spacing: 20) {
            Button {
              open = false
            } label: {
              Text("Close", bundle: .module).foregroundStyle(Color.accentColor).frame(minHeight: 44)
            }
            Text("About this ad", bundle: .module).font(.title.bold()).accessibilityAddTraits(
              .isHeader)
            Text(ad.name).font(.headline)
            Text(
              "Billboard picks an indie app at random on your device. This app can limit which categories, age ratings and listings appear. Your activity does not influence the choice.",
              bundle: .module)
            Text(
              "Billboard does not record views or taps. Apple serves the icon and the store listing. The developer may see campaign results in App Store Connect.",
              bundle: .module)
            Text("App Store rating \(ad.minimumAge)+", bundle: .module)
            Destination(url: ad.appStoreLink) {
              Text("View on App Store", bundle: .module).foregroundStyle(Color.accentColor).frame(
                minHeight: 44)
            }
            Destination(url: ad.reportURL) {
              Label {
                Text("Report this ad", bundle: .module)
              } icon: {
                Image(systemName: "flag")
              }
              .foregroundStyle(Color.accentColor)
              .frame(minHeight: 44)
            }
          }.frame(maxWidth: 540, alignment: .leading).padding(28)
        }
        .foregroundStyle(Color.primary)
        .tint(.accentColor)
        .buttonStyle(.automatic)
        #if os(macOS)
          .frame(minWidth: 360, minHeight: 460)
        #endif
      }
    }
  }
#endif
