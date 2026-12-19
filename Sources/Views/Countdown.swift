import SwiftUI

struct Countdown: Equatable {
  let duration: TimeInterval
  private(set) var seconds: Int
  private(set) var finished: Bool

  init(_ duration: TimeInterval) {
    self.duration = duration.isFinite ? min(60, max(0, duration)) : 15
    seconds = Int(ceil(self.duration))
    finished = seconds == 0
  }
  func fraction(elapsed: TimeInterval) -> CGFloat {
    duration > 0 ? min(1, max(0, elapsed / duration)) : 1
  }

  mutating func advance(elapsed: TimeInterval) {
    guard !finished else { return }
    seconds = Int(ceil(max(0, duration - elapsed)))
    finished = seconds == 0
  }
  mutating func skipForDebug() {
    #if DEBUG
      seconds = 0
      finished = true
    #endif
  }
}

#if !os(watchOS)
  /// Uses a monotonic deadline, so delayed frames never lengthen the countdown.
  struct BillboardCountdownView: View {
    @Binding var canDismiss: Bool
    let duration: TimeInterval
    let tint: Color
    let animate: Bool
    let inline: Bool
    @State private var clock: Countdown
    @State private var start = ContinuousClock.now
    @Environment(\.accessibilityReduceMotion) private var reduced
    @ScaledMetric(relativeTo: .caption) private var dimension: CGFloat = 32

    init(
      duration: TimeInterval, tint: Color, animate: Bool, canDismiss: Binding<Bool>,
      inline: Bool = false
    ) {
      self.inline = inline
      self.duration = duration
      self.tint = tint
      self.animate = animate
      _canDismiss = canDismiss
      _clock = State(initialValue: Countdown(duration))
    }

    var body: some View {
      Group {
        #if DEBUG
          Button {
            clock.skipForDebug()
            canDismiss = clock.finished
          } label: {
            ring
          }
          .buttonStyle(.plain)
          .accessibilityHint(Text("Skip countdown in Debug", bundle: .module))
        #else
          ring
        #endif
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(remainingTime)
      .task(id: duration) {
        clock = Countdown(duration)
        start = .now
        while !clock.finished && !Task.isCancelled {
          let next = clock.duration - Double(clock.seconds - 1)
          do {
            try await Task.sleep(until: start.advanced(by: .seconds(next)), clock: .continuous)
          } catch { return }
          clock.advance(elapsed: elapsed)
        }
        if !Task.isCancelled { canDismiss = true }
      }
    }

    private var remainingTime: Text {
      clock.seconds == 1
        ? Text("Close available in 1 second", bundle: .module)
        : Text("Close available in \(clock.seconds) seconds", bundle: .module)
    }

    private var elapsed: TimeInterval {
      let parts = start.duration(to: .now).components
      return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    private var ring: some View {
      #if os(tvOS)
        let d: CGFloat = 64
      #else
        let d = inline ? min(40, max(26, dimension - 6)) : min(52, max(32, dimension))
      #endif
      return ZStack {
        Circle().stroke(tint.opacity(0.22), lineWidth: 4)
        if !reduced && animate {
          // Toolbar items can suppress implicit animations. Draw the arc from the same
          // monotonic time as the number so resuming the app cannot desynchronize them.
          TimelineView(.animation(minimumInterval: 1.0 / 24)) { _ in
            Circle().trim(from: 0, to: clock.fraction(elapsed: elapsed))
              .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
              .rotationEffect(.degrees(-90))
          }.accessibilityHidden(true)
        }
        Text(String(clock.seconds))
          .accessibilityLabel(remainingTime)
          .font(.system(.caption, design: .rounded, weight: .heavy).monospacedDigit())
          .foregroundStyle(tint)
          .minimumScaleFactor(0.5).lineLimit(1)
      }
      .frame(width: d, height: d)
      .frame(minWidth: 44, minHeight: 44)
      .contentShape(Rectangle())
    }
  }
#endif
