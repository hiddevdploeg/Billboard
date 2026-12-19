#if !os(watchOS)
  import SwiftUI

  /// One inline layout for every style. Only the backdrop and its contrasting ink vary.
  struct Banner: View {
    let ad: BillboardAd
    let artwork: Artwork?
    let style: BillboardStyle
    let duration: TimeInterval
    var allowsMotion = true
    let close: (() -> Void)?

    @State private var canDismiss = false
    @State private var info = false
    @State private var presented = false
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.colorSchemeContrast) private var contrast

    #if os(tvOS)
      private let iconSize: CGFloat = 120
      private let gap: CGFloat = 20
      private let titleFont = Font.system(.footnote, design: .rounded, weight: .bold)
      private let nameFont = Font.system(.caption2, design: .rounded, weight: .medium)
      private let closeSize: CGFloat = 64
    #else
      private let iconSize: CGFloat = 60
      private let gap: CGFloat = 10
      @ScaledMetric(relativeTo: .footnote) private var titleSize: CGFloat = 13
      @ScaledMetric(relativeTo: .caption2) private var nameSize: CGFloat = 11
      private var titleFont: Font { .system(size: titleSize, weight: .bold, design: .rounded) }
      private var nameFont: Font { .system(size: nameSize, weight: .medium, design: .rounded) }
      private let closeSize: CGFloat = 30
    #endif

    private var ink: Color { style.lightBackground ? .black : .white }

    var body: some View {
      HStack(spacing: gap) {
        listing
        dismiss
          .padding(.trailing, 4)
      }
      .padding(10)
      .foregroundStyle(ink)
      .background {
        Backdrop(
          style: style, palette: artwork?.palette ?? Palette(), animated: false, banner: true
        )
        .overlay {
          if contrast == .increased {
            (style.lightBackground ? Color.white : Color.black).opacity(0.5)
          }
        }
      }
      .clipShape(.rect(cornerRadius: iconSize * 0.28))
      .modifier(StorePresenter(ad: ad, presented: $presented, covered: info))
    }

    private var listing: some View {
      let layout =
        type.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: gap))
        : AnyLayout(HStackLayout(spacing: gap))
      return layout {
        AppIcon(artwork: artwork, size: iconSize).allowsHitTesting(false)
        VStack(alignment: .leading, spacing: 0) {
          InfoButton(ad: ad, tint: ink, open: $info, inline: true)
            // Keep a 44-point target above the headline without adding a full toolbar row.
            .padding(.top, type.isAccessibilitySize ? 0 : -23)
          copy
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      // The store and disclosure are sibling controls, never buttons inside a button.
      .background {
        StoreAction(ad: ad, presented: $presented) {
          Color.clear.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(verbatim: ad.bannerHeadline))
      }
    }

    private var copy: some View {
      let headline = ad.bannerHeadline
      let name = ad.bannerName
      let lines = ad.title == headline ? 1 : 2
      return VStack(alignment: .leading, spacing: 3) {
        Text(verbatim: headline)
          .font(titleFont)
          .lineLimit(type.isAccessibilitySize ? nil : lines)
          .minimumScaleFactor(type.isAccessibilitySize ? 1 : 0.8)
        if headline != ad.name && headline != name {
          Text(verbatim: name)
            .font(nameFont.smallCaps())
            .foregroundStyle(ink.opacity(contrast == .increased ? 1 : 0.82))
            .lineLimit(type.isAccessibilitySize ? nil : 1)
        }
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }

    @ViewBuilder private var dismiss: some View {
      if let close {
        if canDismiss || duration == 0 {
          Button(action: close) {
            Label {
              Text("Dismiss advertisement", bundle: .module)
            } icon: {
              Image(systemName: "xmark.circle.fill")
                .resizable().scaledToFit().frame(width: closeSize, height: closeSize)
            }
            .labelStyle(.iconOnly)
            .fontWeight(.bold)
            .symbolRenderingMode(.hierarchical)
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
          }
          .buttonStyle(.plain)
        } else {
          BillboardCountdownView(
            duration: duration, tint: ink, animate: allowsMotion, canDismiss: $canDismiss,
            inline: true)
        }
      }
    }
  }
#endif
