#if !os(watchOS)
  import SwiftUI

  /// One family of type choices per design. Scale relative to a text style at each call site.
  extension BillboardStyle {
    var lightPaper: Bool { self == .folio || self == .pop || self == .ticket }
    var tracking: CGFloat {
      switch self {
      case .blueprint: -0.9
      case .folio: -1.25
      case .velocity: -0.3
      case .ticket: -0.6
      case .pop: -1.0
      default: -0.7
      }
    }

    func headline(size: CGFloat, compact: Bool = false) -> Font {
      switch self {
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

    var caption: Font {
      switch self {
      case .folio: .system(.caption, design: .serif, weight: .semibold)
      case .blueprint, .ticket: .system(.caption, design: .monospaced, weight: .semibold)
      case .velocity: .system(.caption, weight: .heavy).width(.expanded).italic()
      case .aurora, .automatic, .pop: .system(.subheadline, design: .rounded, weight: .bold)
      }
    }
  }
#endif
