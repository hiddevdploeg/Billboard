#if !os(watchOS)
  import SwiftUI

  /// One family of type choices per design. Scale relative to a text style at each call site.
  extension BillboardStyle {
    var lightPaper: Bool { self == .folio || self == .pop || self == .ticket || self == .airtime }
    var lightBackground: Bool { lightPaper && self != .ticket }

    static var vermilion: Color { Color(red: 0.78, green: 0.21, blue: 0.075) }
    static var champagne: Color { Color(red: 0.93, green: 0.83, blue: 0.65) }
    var tracking: CGFloat {
      switch self {
      case .blueprint: -0.9
      case .folio: -1.25
      case .airtime: -1.7
      case .nocturne: -0.65
      case .velocity: -0.3
      case .ticket: -0.6
      case .pop: -1.0
      default: -0.7
      }
    }

    func headline(size: CGFloat, compact: Bool = false) -> Font {
      switch self {
      case .airtime:
        .system(size: size * (compact ? 1.02 : 1.32), weight: .heavy)
      case .nocturne:
        .system(
          size: size * (compact ? 1.08 : 1.19), weight: compact ? .medium : .light, design: .serif)
      case .folio:
        .system(size: size * (compact ? 1.1 : 1.21), weight: .medium, design: .serif).italic()
      case .pop:
        .system(size: size * (compact ? 0.96 : 0.94), weight: .black).width(.expanded)
      case .velocity:
        .system(size: size * (compact ? 1.16 : 1.32), weight: .black).width(.compressed).italic()
      case .ticket:
        .system(size: size * (compact ? 1.02 : 1.10), weight: .heavy).width(.condensed)
      case .blueprint:
        .system(size: size, weight: .semibold).width(.standard)
      case .aurora, .automatic:
        .system(size: size, weight: .heavy, design: .rounded)
      }
    }

    /// The website pairs a bold sans headline with a vermilion serif accent.
    /// Keep the App Store title intact for VoiceOver and for names without word breaks.
    func title(_ name: String, size: CGFloat, compact: Bool = false) -> Text {
      let font = headline(size: size, compact: compact)
      guard self == .airtime,
        let split = name.range(of: ": ")?.upperBound ?? name.range(of: " for ")?.upperBound
          ?? name.lastIndex(of: " ").map({ name.index(after: $0) }),
        split < name.endIndex
      else { return Text(verbatim: name).font(font) }
      let first = Text(verbatim: String(name[..<split].dropLast())).font(font)
      let second = Text(verbatim: String(name[split...]))
        .font(
          .system(size: size * (compact ? 1.03 : 1.24), weight: .medium, design: .serif).italic()
        )
        .foregroundStyle(Self.vermilion)
      return compact ? Text("\(first) \(second)") : Text("\(first)\n\(second)")
    }

    var caption: Font {
      switch self {
      case .nocturne: .system(.caption2, weight: .medium).width(.expanded)
      case .airtime: .system(.subheadline, weight: .semibold)
      case .folio: .system(.caption, design: .serif, weight: .semibold)
      case .blueprint, .ticket: .system(.caption, design: .monospaced, weight: .semibold)
      case .velocity: .system(.caption, weight: .heavy).width(.expanded).italic()
      case .aurora, .automatic, .pop: .system(.subheadline, design: .rounded, weight: .bold)
      }
    }
  }
#endif
