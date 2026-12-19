#if !os(watchOS)
  import SwiftUI

  struct Poster: View {
    let ad: BillboardAd
    let artwork: Artwork?
    let style: BillboardStyle
    let allowsMotion: Bool
    var duration: TimeInterval = 0
    var haptics = false
    @State private var canDismiss = false
    var upgrading = false
    let close: () -> Void
    let upgrade: (() -> Void)?
    @State private var info = false
    @State private var presented = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var typeSize
    #if os(tvOS)
      @ScaledMetric(relativeTo: .title2) private var heading: CGFloat = 44
    #else
      @ScaledMetric(relativeTo: .title2) private var heading: CGFloat = 26
    #endif

    private var palette: Palette { artwork?.palette ?? Palette() }
    private var ticket: Bool { style == .ticket }

    var body: some View {
      Group {
        #if os(iOS)
          NavigationStack {
            page
              .navigationBarTitleDisplayMode(.inline)
              .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                  dismissControl
                }
                .sharedBackgroundVisibility(ready ? .automatic : .hidden)
                if let upgrade {
                  ToolbarItem(placement: .confirmationAction) {
                    Button(action: upgrade) {
                      Text("Remove Ads", bundle: .module)
                        .font(.system(.footnote, design: .rounded, weight: .bold))
                    }.controlSize(.small)
                  }
                }
              }
          }
        #else
          VStack(spacing: 0) {
            HStack(spacing: 12) {
              dismissControl
              Spacer()
              if let upgrade {
                Button(action: upgrade) {
                  Text("Remove Ads", bundle: .module).font(
                    .system(.footnote, design: .rounded, weight: .bold))
                }
                .buttonBorderShape(.capsule)
              }
            }
            #if os(visionOS)
              .buttonStyle(.bordered)
            #else
              .buttonStyle(.glass)
            #endif
            .environment(\.colorScheme, style.lightBackground ? .light : .dark)
            .foregroundStyle(backdropTint)
            .controlSize(.large)
            .padding(.horizontal, 20).padding(.top, 16)
            .background {
              if ticket {
                LinearGradient(
                  colors: [.black.opacity(0.65), .black.opacity(0.40), .clear], startPoint: .top,
                  endPoint: .bottom
                ).padding(.bottom, -32).ignoresSafeArea()
              }
            }
            page
          }
          .background { backdrop }
        #endif
      }
      .modifier(StorePresenter(ad: ad, presented: $presented, covered: info || upgrading))
      .interactiveDismissDisabled(!ready)
      .accessibilityAction(.escape) { if ready { close() } }
      #if os(iOS)
        .sensoryFeedback(.selection, trigger: canDismiss) { _, new in new && haptics }
      #endif
      #if os(macOS)
        .frame(minWidth: 340, idealWidth: 470, minHeight: 400, idealHeight: 690)
      #endif
    }

    private var ready: Bool { canDismiss || duration == 0 }
    private var backdropTint: Color { style.lightBackground ? .black : .white }

    @ViewBuilder private var dismissControl: some View {
      if ready {
        BillboardDismissButton(action: close)
      } else {
        BillboardCountdownView(
          duration: duration, tint: backdropTint, animate: allowsMotion, canDismiss: $canDismiss
        )
        .shadow(color: .black.opacity(style.lightBackground ? 0 : 0.42), radius: 2, y: 1)
      }
    }

    private var page: some View {
      GeometryReader { bounds in
        let wide = bounds.size.width >= 680 && !typeSize.isAccessibilitySize
        // Keep the disclosure above StoreKit. When space is tight it scrolls with the ad.
        let layout = VStack(spacing: 0) {
          content(wide: wide)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxHeight: .infinity)
          privacyNotice
        }
        ViewThatFits(in: .vertical) {
          layout
          ScrollView { layout }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
      .clipped()
      .padding(.bottom, ad.usesStoreOverlay && presented ? 122 : 0)
      #if os(iOS)
        .background { backdrop }
      #endif
    }

    private var privacyNotice: some View {
      HStack(spacing: 5) {
        Image(systemName: "hand.raised.fill").accessibilityHidden(true)
        Text("This ad respects your privacy.", bundle: .module)
          .multilineTextAlignment(.center)
      }
      .font(.system(.caption, design: .rounded, weight: .medium))
      .foregroundStyle(backdropTint.opacity(contrast == .increased || opaque ? 1 : 0.68))
      .fixedSize(horizontal: false, vertical: true)
      .padding(.horizontal, 20)
      .padding(.bottom, 12)
    }

    private var backdrop: some View {
      Backdrop(
        style: style, palette: palette,
        animated: allowsMotion && !reduced && !upgrading && !info
      )
      .overlay {
        // The ribbons and speed lines can cross the caption in bright icon colors.
        if ticket || style == .velocity {
          LinearGradient(
            colors: [.clear, .black.opacity(ticket ? 0.55 : 0.34)],
            startPoint: UnitPoint(x: 0.5, y: 0.5), endPoint: UnitPoint(x: 0.5, y: 0.74))
        }
      }
      .ignoresSafeArea()
    }

    private var ink: Color {
      switch style {
      case .airtime: Color(red: 0.13, green: 0.12, blue: 0.11)
      case .nocturne: Color(red: 1, green: 0.97, blue: 0.91)
      default: style.lightPaper ? palette.color(0.15, 0.68) : .white
      }
    }
    private var accent: Color {
      style == .nocturne
        ? BillboardStyle.champagne : style.lightPaper ? palette.color(0.36) : palette.color(1, 0.13)
    }

    // The 1.x layout pairs artwork with a single block of copy. Keep the same
    // reading order and controls across designs, including when text grows.
    private func content(wide: Bool) -> some View {
      let layout =
        wide
        ? AnyLayout(HStackLayout(spacing: 40))
        : AnyLayout(VStackLayout(spacing: 18))
      return layout {
        #if os(tvOS)
          copy(alignment: .leading)
          illustration
        #elseif os(macOS) || targetEnvironment(macCatalyst)
          illustration
          // Keep the text and icon together as the Mac window expands.
          copy(alignment: wide ? .leading : .center)
            .frame(maxWidth: wide ? 460 : nil)
        #else
          illustration
          copy(alignment: .center)
        #endif
      }
      .padding(.horizontal, 24)
      .padding(.vertical, ticket ? 28 : 18)
      .foregroundStyle(ink)
      .background {
        if ticket {
          RoundedRectangle(cornerRadius: 32, style: .continuous)
            .fill(palette.color(1, 0.032))
            .shadow(color: .black.opacity(0.2), radius: 18, y: 9)
        } else if opaque || contrast == .increased || typeSize.isAccessibilitySize {
          RoundedRectangle(cornerRadius: 28).fill(
            style.lightBackground ? Color.white : palette.color(0.14))
        }
      }
      .frame(maxWidth: wide ? 940 : ticket ? 430 : 490)
      .padding(.horizontal, ticket ? 24 : 6)
      .padding(.vertical, 24)
      .frame(maxWidth: .infinity)
    }

    private func icon(_ size: CGFloat) -> some View {
      AppIcon(artwork: artwork, size: size).shadow(color: .black.opacity(0.21), radius: 14, y: 8)
    }

    @ViewBuilder private var illustration: some View {
      switch style {
      case .pop:
        icon(128)
          .padding(7)
          .background(.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
          .shadow(color: palette.color(0.36).opacity(0.18), radius: 12, y: 8)
          .rotationEffect(.degrees(-7))
      case .airtime:
        icon(114)
          .background {
            AirtimeMarks().stroke(
              BillboardStyle.vermilion, style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
            )
            .frame(width: 200, height: 150).accessibilityHidden(true)
          }
          .padding(.vertical, 10)
      case .nocturne:
        icon(92)
          .background { NocturneFrame().frame(width: 166, height: 186) }
          .frame(width: 166, height: 186)
      case .ticket:
        icon(104)
      default:
        icon(124)
      }
    }

    private var perforation: some View {
      Perforation()
        .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
        .foregroundStyle(palette.color(0.49, 0.6))
        .frame(height: 1)
        .accessibilityHidden(true)
    }

    private func copy(alignment: HorizontalAlignment) -> some View {
      VStack(alignment: alignment, spacing: 0) {
        HStack(spacing: 6) {
          if ticket && alignment == .center { perforation }
          InfoButton(ad: ad, tint: accent, open: $info)
          if ticket { perforation }
        }
        style.title(ad.posterHeadline, size: heading)
          .accessibilityLabel(Text(verbatim: ad.posterHeadline))
          .accessibilityValue(Text(verbatim: ad.posterHeadline == ad.name ? "" : ad.name))
          .textCase(style == .velocity ? .uppercase : nil)
          .tracking(style.tracking)
          .accessibilityAddTraits(.isHeader)
          .fixedSize(horizontal: false, vertical: true)
        if !ad.description.isEmpty && ad.description != ad.posterHeadline {
          Text(verbatim: ad.description)
            .font(.system(.body, design: style == .folio ? .serif : .rounded))
            .foregroundStyle(ink.opacity(style == .nocturne || style == .airtime ? 0.82 : 1))
            .lineSpacing(2)
            .padding(.top, 6)
            .fixedSize(horizontal: false, vertical: true)
        }
        storeAction
      }
      .multilineTextAlignment(alignment == .leading ? .leading : .center)
      .frame(maxWidth: 640, alignment: Alignment(horizontal: alignment, vertical: .center))
    }

    @ViewBuilder private var storeAction: some View {
      if !ad.usesStoreOverlay {
        StoreAction(ad: ad, presented: $presented) {
          HStack(spacing: 8) {
            #if os(tvOS)
              Image(systemName: "qrcode")
            #endif
            ad.storeLinkLabel
            #if os(macOS) || targetEnvironment(macCatalyst)
              Image(systemName: "arrow.up.right")
            #endif
          }
          .font(.headline)
          .foregroundStyle(ink)
          .padding(.horizontal, 12)
          .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 7)
        .background(style == .pop ? .white : ink.opacity(0.12), in: Capsule())
        .padding(.top, 24)
      } else if !presented {
        StoreAction(ad: ad, presented: $presented) {
          ad.storeLinkLabel.font(.headline)
            .frame(minHeight: 44)
        }
        #if os(visionOS)
          .buttonStyle(.bordered)
        #else
          .buttonStyle(.glass)
        #endif
        .padding(.top, 20)
      }
    }
  }
#endif
