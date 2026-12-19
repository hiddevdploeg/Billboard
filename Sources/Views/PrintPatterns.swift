#if !os(watchOS)
  import SwiftUI

  extension Backdrop {
    // Closely spaced curves suggest the linework of an engraved bookplate.
    func drawFolio(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
      let w = size.width
      let h = size.height
      let paper = Path(CGRect(origin: .zero, size: size))
      ctx.fill(
        paper,
        with: .linearGradient(
          Gradient(colors: [palette.color(1, 0.08), .white, palette.color(0.99, 0.20)]),
          startPoint: .zero, endPoint: .init(x: w, y: h)))
      let line = palette.color(0.55, 0.75).opacity(banner ? 0.16 : 0.28)
      for i in 0..<28 {
        let t = Double(i) / 27
        let offset = sin(time * 0.8 + t * 2) * w * 0.06
        let y = h * (banner ? 0.62 : 0.79) + t * h * 0.25
        var curve = Path()
        curve.move(to: .init(x: -5, y: y))
        curve.addCurve(
          to: .init(x: w + 5, y: y - h * 0.06),
          control1: .init(x: w * 0.42 + offset, y: y + h * (0.28 - 0.48 * t)),
          control2: .init(x: w * 0.69 - offset, y: y + h * (t * 0.34 - 0.36)))
        ctx.stroke(curve, with: .color(line), lineWidth: 0.75)
      }
      guard !banner else { return }
      let center = CGPoint(x: w * 0.84, y: h * 0.09)
      let diameter = min(440, w * 0.88)
      ctx.translateBy(x: center.x, y: center.y)
      ctx.rotate(by: .radians(time * 0.08))
      for _ in 0..<36 {
        let ellipse = Path(
          ellipseIn: CGRect(
            x: -diameter * 0.5, y: -diameter * 0.142, width: diameter, height: diameter * 0.284))
        ctx.stroke(ellipse, with: .color(line.opacity(0.55)), lineWidth: 0.65)
        ctx.rotate(by: .degrees(5))
      }
    }

    // Radial two-colour screen print with large halftone dots near the corners.
    func drawPop(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
      let w = size.width
      let h = size.height
      let center = CGPoint(x: banner ? w * 0.10 : w / 2, y: h * (banner ? 0.48 : 0.34))
      let radius = hypot(w, h)
      let page = Path(CGRect(origin: .zero, size: size))
      ctx.fill(page, with: .color(palette.color(1, banner ? 0.12 : 0.53)))
      for index in 0..<19 {
        let angle = Double(index) * 2 * .pi / 19 + time * 0.09
        var ray = Path()
        ray.move(to: center)
        for edge in [angle, angle + 0.14] {
          ray.addLine(
            to: CGPoint(x: center.x + cos(edge) * radius, y: center.y + sin(edge) * radius))
        }
        ray.closeSubpath()
        ctx.fill(
          ray,
          with: .color(palette.color(banner ? 0.98 : 0.91, banner ? 0.24 : 0.91, offset: 0.055)))
      }
      if banner { return }
      let gap = max(10, w / 62)
      var dots = Path()
      for row in 0...Int(h / gap) {
        let y = CGFloat(row) * gap
        let x0 = row.isMultiple(of: 2) ? 0 : gap * 0.5
        for x in stride(from: x0, to: w, by: gap) {
          let distance = hypot(x - center.x, y - center.y)
          let r = min(2.8, max(0, (distance / w - 0.18) * 5.2))
          if r > 0.3 {
            dots.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
          }
        }
      }
      ctx.fill(dots, with: .color(.black.opacity(0.16)))
    }

    // Short parallel streaks slide into a sloping band, leaving clear space for the headline.
    func drawVelocity(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
      let w = size.width
      let h = size.height
      let page = Path(CGRect(origin: .zero, size: size))
      ctx.fill(page, with: .color(palette.color(0.115, 0.57)))
      let base = banner ? h * 0.82 : h * 0.38
      let slope = banner ? 0.12 : 0.34
      let scale = min(w, h) * 0.25
      for i in 0..<29 {
        let n = Double(i)
        let y = base - scale * n / 29
        let drift = time * Double(5 + i % 6) * 0.025
        let left = w * (0.12 + Double((i * 7) % 13) / 24 + drift)
        let thickness = (i == 8 || i == 18) ? scale * 0.11 : scale * 0.014
        var stripe = Path()
        stripe.move(to: .init(x: left, y: y - left * slope))
        stripe.addLine(to: .init(x: w, y: y - w * slope))
        stripe.addLine(to: .init(x: w, y: y - w * slope + thickness))
        stripe.addLine(to: .init(x: left - 2, y: y - left * slope + thickness))
        stripe.closeSubpath()
        ctx.fill(
          stripe,
          with: .linearGradient(
            Gradient(colors: [
              .clear, palette.color(1, 0.84, offset: -0.05), palette.color(1, 0.45),
            ]), startPoint: .init(x: left, y: 0), endPoint: .init(x: w, y: 0)))
      }
      if banner {
        ctx.fill(page, with: .color(.black.opacity(0.66)))
      } else {
        for i in 0..<3 {
          let y = h * 0.94 + CGFloat(i) * 22
          var stripe = Path()
          stripe.move(to: .init(x: 0, y: y))
          stripe.addLine(to: .init(x: w, y: y - w * slope))
          ctx.stroke(
            stripe, with: .color(palette.color(0.55, 1, offset: 0.03).opacity(0.76)), lineWidth: 14)
        }
      }
    }
  }

  struct Burst: Shape {
    func path(in rect: CGRect) -> Path {
      var path = Path()
      for i in 0..<32 {
        let angle = Double(i) * Double.pi / 16
        let r = min(rect.width, rect.height) * (i.isMultiple(of: 2) ? 0.5 : 0.38)
        let p = CGPoint(x: rect.midX + cos(angle) * r, y: rect.midY + sin(angle) * r)
        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
      }
      path.closeSubpath()
      return path
    }
  }
#endif
