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
    @ScaledMetric(relativeTo: .largeTitle) private var heading: CGFloat = 34
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17

    private var palette: Palette { artwork?.palette ?? Palette() }
    private var blueprint: Bool { style == .blueprint }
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
            .foregroundStyle(timerTint)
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
    private var timerTint: Color { style.lightBackground ? .black : .white }

    @ViewBuilder private var dismissControl: some View {
      if ready {
        BillboardDismissButton(action: close)
      } else {
        BillboardCountdownView(
          duration: duration, tint: timerTint, animate: allowsMotion, canDismiss: $canDismiss
        )
        .shadow(color: .black.opacity(style.lightBackground ? 0 : 0.42), radius: 2, y: 1)
      }
    }

    private var page: some View {
      ViewThatFits(in: .vertical) {
        content.fixedSize(horizontal: false, vertical: true)
        ScrollView { content }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      #if os(iOS) || os(visionOS)
        .padding(.bottom, presented ? 122 : 0)
      #endif
      #if os(iOS)
        .background { backdrop }
      #endif
    }

    private var backdrop: some View {
      Backdrop(
        style: style, palette: palette,
        animated: allowsMotion && !reduced && !upgrading && !info
      )
      .ignoresSafeArea()
    }

    private var pop: Bool { style == .pop }
    private var folio: Bool { style == .folio }
    private var velocity: Bool { style == .velocity }
    private var leading: Bool { blueprint || ticket || velocity || folio }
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

    private var content: some View {
      VStack(alignment: leading ? .leading : .center, spacing: 0) {
        masthead
        copy
        if ticket {
          Perforation().stroke(style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
            .foregroundStyle(palette.color(0.49, 0.6)).frame(height: 1)
            .overlay {
              HStack {
                Circle().frame(width: 24, height: 24)
                Spacer()
                Circle().frame(width: 24, height: 24)
              }.padding(.horizontal, -36).foregroundStyle(palette.color(0.46))
            }.padding(.vertical, 27)
        }
        #if os(macOS) || os(tvOS)
          StoreAction(ad: ad, presented: $presented) {
            HStack(spacing: 8) {
              #if os(tvOS)
                Image(systemName: "qrcode")
              #endif
              Text("View on App Store", bundle: .module)
              #if os(macOS)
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
          .background(pop ? .white : ink.opacity(0.12), in: Capsule())
          .padding(.top, ticket ? 0 : 28)
          .frame(maxWidth: .infinity, alignment: leading ? .leading : .center)
        #else
          if ticket {
            HStack {
              Text("App Store", bundle: .module).font(.subheadline.bold())
              Spacer()
              Text("\(ad.minimumAge)+").font(.body.monospaced().bold())
            }.foregroundStyle(palette.color(0.4))
          }
          if !presented {
            StoreAction(ad: ad, presented: $presented) {
              Text("View on App Store", bundle: .module).font(.headline)
                .frame(minHeight: 44)
            }
            #if os(visionOS)
              .buttonStyle(.bordered)
            #else
              .buttonStyle(.glass)
            #endif
            .padding(.top, 20)
          }
        #endif
      }

      .multilineTextAlignment(leading ? .leading : .center)
      .padding(.horizontal, 24)
      .padding(.vertical, ticket ? 28 : 18)
      .foregroundStyle(ink)
      .background {
        if ticket {
          RoundedRectangle(cornerRadius: 32, style: .continuous)
            .fill(palette.color(1, 0.032))
        } else if opaque || contrast == .increased || typeSize.isAccessibilitySize {
          RoundedRectangle(cornerRadius: 28).fill(
            style.lightBackground ? Color.white : palette.color(0.14))
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: ticket ? 32 : 0).inset(by: ticket ? 0 : -28))
      .shadow(color: ticket ? .black.opacity(0.2) : .clear, radius: 18, y: 9)
      .frame(maxWidth: ticket ? 430 : 490)
      .padding(.horizontal, ticket ? 24 : 6)
      .padding(.vertical, 24)
      .frame(maxWidth: .infinity)
    }

    private func icon(_ size: CGFloat) -> some View {
      AppIcon(artwork: artwork, size: size).shadow(color: .black.opacity(0.21), radius: 14, y: 8)
    }

    @ViewBuilder private var masthead: some View {
      switch style {
      case .ticket:
        HStack(alignment: .center, spacing: 14) {
          icon(80)
          VStack(alignment: .leading, spacing: 4) {
            InfoButton(ad: ad, tint: accent, open: $info)
            category
          }
          Spacer(minLength: 0)
        }.padding(.bottom, 24)
      case .pop:
        icon(128)
          .padding(7)
          .background(.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
          .shadow(color: palette.color(0.36).opacity(0.18), radius: 12, y: 8)
          .rotationEffect(.degrees(-7))
          .padding(.bottom, 28)
        metadata.padding(.bottom, 6)
      case .airtime:
        icon(114)
          .background {
            AirtimeMarks().stroke(
              BillboardStyle.vermilion, style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
            )
            .frame(width: 200, height: 150).accessibilityHidden(true)
          }
          .padding(.bottom, 26)
        metadata.padding(.bottom, 6)
      case .nocturne:
        icon(92)
          .background { NocturneFrame().frame(width: 166, height: 186) }
          .padding(.vertical, 50)
        metadata.padding(.bottom, 8)
      case .folio:
        HStack(alignment: .bottom) {
          icon(84)
          Spacer()
          InfoButton(ad: ad, tint: accent, open: $info)
        }
        Rectangle().frame(height: 1.5).padding(.top, 21)
        category.padding(.top, 12).padding(.bottom, 24)
      case .velocity:
        icon(102).padding(.bottom, 26)
        HStack(spacing: 8) {
          InfoButton(ad: ad, tint: accent, open: $info)
          category
        }.padding(.bottom, 2)
      default:
        icon(124).frame(maxWidth: .infinity).padding(.bottom, 27)
        metadata.padding(.bottom, 5)
      }
    }

    private var metadata: some View {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 10) {
          InfoButton(ad: ad, tint: accent, open: $info)
          category
        }
        VStack {
          InfoButton(ad: ad, tint: accent, open: $info)
          category
        }
      }
    }

    private var copy: some View {
      VStack(alignment: leading ? .leading : .center, spacing: 0) {
        style.title(ad.name, size: heading)
          .accessibilityLabel(Text(verbatim: ad.name))
          .textCase(velocity ? .uppercase : nil)
          .tracking(style.tracking)
          .accessibilityAddTraits(.isHeader)
          .fixedSize(horizontal: false, vertical: true)
        if !ad.description.isEmpty {
          Text(ad.description)
            .font(
              .system(
                size: bodySize, weight: pop ? .medium : .regular,
                design: folio ? .serif : pop ? .rounded : .default)
            )
            .foregroundStyle(ink.opacity(style == .nocturne || style == .airtime ? 0.82 : 1))
            .lineSpacing(folio || style == .nocturne ? 4 : 3)
            .padding(.top, folio ? 18 : 13)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      .frame(maxWidth: .infinity, alignment: leading ? .leading : .center)
    }

    private var category: some View {
      Text(ad.category == .none ? "App Store" : ad.category.title)
        .font(style.caption)
        .textCase(blueprint || velocity || folio || style == .nocturne ? .uppercase : nil)
        .tracking(style == .nocturne ? 2.7 : blueprint || folio ? 1.6 : velocity ? 0.9 : 0)
        .foregroundStyle(accent)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  struct Banner: View {
    let ad: BillboardAd
    let artwork: Artwork?
    let style: BillboardStyle
    var duration: TimeInterval = 0
    var allowsMotion = true
    @State private var canDismiss = false
    let close: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var type
    @State private var info = false
    @State private var presented = false

    @ScaledMetric(relativeTo: .headline) private var size: CGFloat = 17
    private var tint: Color {
      let palette = artwork?.palette ?? Palette()
      if style == .nocturne { return BillboardStyle.champagne }
      return style.lightBackground ? palette.color(0.32) : palette.color(1, 0.14)
    }
    var body: some View {
      Group {
        if type.isAccessibilitySize {
          VStack(alignment: .leading, spacing: 8) {
            HStack {
              disclosure
              Spacer()
              dismiss
            }
            link
          }
        } else {
          HStack(spacing: 10) {
            link
            disclosure
            dismiss
          }
        }
      }
      .padding(12)
      .foregroundStyle(style.lightBackground ? Color.black : Color.white)
      .background {
        Backdrop(
          style: style, palette: artwork?.palette ?? Palette(), animated: false, banner: true)
      }
      .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
      .modifier(StorePresenter(ad: ad, presented: $presented, covered: info))
    }

    private var link: some View {
      StoreAction(ad: ad, presented: $presented) {
        HStack(spacing: 12) {
          #if os(tvOS)
            AppIcon(artwork: artwork, size: 120)
          #else
            AppIcon(artwork: artwork, size: 60)
          #endif
          VStack(alignment: .leading, spacing: 4) {
            style.title(ad.name, size: size, compact: true).accessibilityLabel(
              Text(verbatim: ad.name)
            ).textCase(
              style == .velocity ? .uppercase : nil
            )
            .fixedSize(horizontal: false, vertical: true)
            Text(ad.category == .none ? "App Store" : ad.category.title)
              .font(style.caption.smallCaps())
              .foregroundStyle(tint)
          }
          .multilineTextAlignment(.leading)
          Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
    }
    private var disclosure: some View {
      InfoButton(ad: ad, tint: tint, open: $info)
    }
    @ViewBuilder private var dismiss: some View {
      if close != nil && !canDismiss && duration > 0 {
        BillboardCountdownView(
          duration: duration, tint: tint, animate: allowsMotion, canDismiss: $canDismiss)
      } else if let close {
        Button(action: close) {
          Label {
            Text("Dismiss advertisement", bundle: .module)
          } icon: {
            Image(systemName: "xmark.circle.fill")
          }
          .labelStyle(.iconOnly)
          .font(.system(.title2, design: .rounded, weight: .bold))
          .symbolRenderingMode(.hierarchical)
          .imageScale(.large)
          .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain)
      }
    }
  }
#endif
