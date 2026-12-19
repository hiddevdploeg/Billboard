#if !os(watchOS)
  import SwiftUI

  /// Only the decorative layer is redrawn. All controls and copy are outside the timeline.
  struct Backdrop: View {
    let style: BillboardStyle
    let palette: Palette
    let animated: Bool
    var banner = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    @State private var started = Date.now
    @State private var settled = false
    private let animationLength: TimeInterval = 4.5

    var body: some View {
      Group {
        if animated && !reduced && phase == .active && !settled {
          TimelineView(.animation(minimumInterval: 1.0 / 24)) { tick in
            let fraction = min(1, max(0, tick.date.timeIntervalSince(started) / animationLength))
            // Ease into the same resting composition that Reduce Motion uses.
            artwork(-5 * pow(1 - fraction, 2))
          }
          .task {
            do { try await Task.sleep(for: .seconds(animationLength)) } catch { return }
            settled = true
          }
        } else {
          artwork(0)
        }
      }
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }

    func artwork(_ time: Double) -> some View {
      Canvas { ctx, size in
        let w = size.width
        let h = size.height
        let bounds = Path(CGRect(origin: .zero, size: size))
        let focus = CGPoint(x: w / 2, y: h * (banner ? 0.5 : 0.32))
        let pulse = sin(time * 0.45)
        let radius = min(w, h)
        switch style {
        case .folio:
          drawFolio(in: &ctx, size: size, time: time)
        case .pop:
          drawPop(in: &ctx, size: size, time: time)
        case .airtime:
          drawAirtime(in: &ctx, size: size, time: time)
        case .nocturne:
          drawNocturne(in: &ctx, size: size, time: time)
        case .velocity:
          drawVelocity(in: &ctx, size: size, time: time)
        case .blueprint:
          ctx.fill(
            bounds,
            with: .radialGradient(
              Gradient(colors: [palette.color(0.54), palette.color(0.21)]), center: focus,
              startRadius: 0, endRadius: max(w, h) * 0.75))
          let step: CGFloat = banner ? 16 : 28
          var grid = Path()
          for x in stride(from: focus.x.truncatingRemainder(dividingBy: step), to: w, by: step) {
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: h))
          }
          for y in stride(from: focus.y.truncatingRemainder(dividingBy: step), to: h, by: step) {
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: w, y: y))
          }
          ctx.stroke(grid, with: .color(.white.opacity(0.125)), lineWidth: 0.65)
          let r = min(155, radius * 0.32) * (1 + 0.04 * pulse)
          for multiple in [0.76, 1, 1.34] {
            let d = r * multiple
            let path = Path(
              ellipseIn: CGRect(x: focus.x - d, y: focus.y - d, width: d * 2, height: d * 2))
            ctx.stroke(
              path, with: .color(.white.opacity(0.23)),
              style: StrokeStyle(
                lineWidth: 0.9, dash: multiple == 1 ? [] : [3, 5], dashPhase: time * 4))
          }
          for i in 0..<4 {
            let x = focus.x + (i % 2 == 0 ? -r : r)
            let y = focus.y + (i < 2 ? -r : r)
            var cross = Path()
            cross.move(to: .init(x: x - 6, y: y))
            cross.addLine(to: .init(x: x + 6, y: y))
            cross.move(to: .init(x: x, y: y - 6))
            cross.addLine(to: .init(x: x, y: y + 6))
            ctx.stroke(cross, with: .color(.white.opacity(0.58)), lineWidth: 1)
          }
        case .ticket:
          ctx.fill(bounds, with: .color(palette.color(0.37)))
          for i in 0..<10 {
            let n = Double(i)
            let y = h * (n * 0.126 - 0.12)
            let offset = sin(time * 0.42 + n * 0.49) * h * 0.14
            var ribbon = Path()
            ribbon.move(to: .init(x: 0, y: y))
            ribbon.addCurve(
              to: .init(x: w, y: y - h * 0.12),
              control1: .init(x: w * 0.46, y: y + offset + h * 0.3),
              control2: .init(x: w * 0.63, y: y - offset - h * 0.32))
            ribbon.addLine(to: .init(x: w, y: h + 3))
            ribbon.addLine(to: .init(x: 0, y: h + 3))
            ribbon.closeSubpath()
            let value = 0.66 + cos(n * 0.94) * 0.26
            ctx.fill(
              ribbon,
              with: .linearGradient(
                Gradient(colors: [
                  palette.color(value, 0.84, offset: 0.074),
                  palette.color(value, 1, offset: -0.085),
                ]), startPoint: .zero, endPoint: .init(x: w, y: y)))
          }
        case .aurora, .automatic:
          ctx.fill(bounds, with: .color(palette.color(0.135, 0.9)))
          let glow = CGPoint(x: focus.x + pulse * w * 0.22, y: focus.y)
          ctx.fill(
            bounds,
            with: .radialGradient(
              Gradient(colors: [palette.color(0.9), palette.color(0.55, 1, offset: 0.07), .clear]),
              center: glow, startRadius: 0, endRadius: radius * 0.75))
          for i in 0..<60 {
            let x = w * Double((i * 227 + 13) % 101) / 101
            let y = h * Double((i * 117 + 51) % 103) / 103
            let s = CGFloat(i % 4 == 0 ? 2 : 1)
            let opacity = 0.35 + 0.28 * sin(Double(i) + time * 0.82)
            ctx.fill(
              Path(ellipseIn: .init(x: x, y: y, width: s, height: s)),
              with: .color(.white.opacity(opacity)))
          }
          for i in 0..<5 {
            let n = Double(i)
            let y = focus.y + radius * (n * 0.067 - 0.16)
            let a = sin(time * 0.47 + n * 0.6) * radius * 0.15
            var wave = Path()
            wave.move(to: .init(x: 0, y: y + radius * 0.04 + a))
            wave.addCurve(
              to: .init(x: w, y: y - radius * 0.08 - a),
              control1: .init(x: w * 0.35, y: y - radius * 0.4 + a),
              control2: .init(x: w * 0.66, y: y + radius * 0.48 - a))
            ctx.stroke(wave, with: .color(.white.opacity(0.32)), lineWidth: 0.7)
            wave.addLine(to: .init(x: w, y: h))
            wave.addLine(to: .init(x: 0, y: h))
            wave.closeSubpath()
            let highlight = palette.color(1, 0.64, offset: n * 0.057 - 0.085).opacity(0.75)
            ctx.fill(
              wave,
              with: .linearGradient(
                Gradient(colors: [highlight, .clear]),
                startPoint: .init(x: 0, y: y - radius * 0.09),
                endPoint: .init(x: 0, y: y + radius * 0.22)))
          }
        }
        guard style == .blueprint || style == .ticket || style == .aurora || style == .automatic
        else { return }
        if banner {
          ctx.fill(bounds, with: .color(.black.opacity(style == .blueprint ? 0.25 : 0.59)))
        } else {
          // Keep even bright yellow ticket artwork dark enough beneath a white countdown.
          let top = Gradient.Stop(color: .black.opacity(0.55), location: 0)
          let toolbar = Gradient.Stop(
            color: .black.opacity(0.55), location: style == .ticket ? 0.14 : 0)
          ctx.fill(
            bounds,
            with: .linearGradient(
              Gradient(stops: [
                top, toolbar, .init(color: .clear, location: 0.30),
                .init(color: .black.opacity(style == .ticket ? 0.14 : 0.61), location: 0.59),
                .init(color: .black.opacity(0.42), location: 1),
              ]), startPoint: .zero, endPoint: .init(x: 0, y: h)))
        }
      }
    }
  }

  struct Perforation: Shape {
    func path(in rect: CGRect) -> Path {
      var p = Path()
      p.move(to: CGPoint(x: rect.minX, y: rect.midY))
      p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
      return p
    }
  }
#endif
