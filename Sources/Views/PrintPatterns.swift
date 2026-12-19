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

    // A few floating bubbles at the edges leave room for the icon and title.
    func drawPop(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
      let w = size.width
      let h = size.height
      let page = Path(CGRect(origin: .zero, size: size))
      ctx.fill(
        page,
        with: .linearGradient(
          Gradient(colors: [
            palette.color(1, 0.21), palette.color(1, 0.06), palette.color(1, 0.23, offset: 0.08),
          ]),
          startPoint: .zero, endPoint: .init(x: w * 0.3, y: h)))
      let bubbles: [(Double, Double, Double)] =
        banner
        ? [(0.01, 0.05, 0.32), (0.91, 1.18, 0.42)]
        : [
          (-0.05, 0.31, 0.24), (0.23, 0.19, 0.044), (0.83, 0.27, 0.082),
          (1.05, 0.12, 0.15), (0.92, 0.86, 0.16), (0.03, 0.94, 0.21), (0.14, 0.745, 0.052),
        ]
      for (index, (x, y, scale)) in bubbles.enumerated() {
        let offset = Double(index) * 2.3
        let radius = scale * min(w, h)
        let cx = w * x + sin(time * 0.69 + offset) * radius * 0.22
        let cy = h * y - time * radius * 0.13
        let circle = Path(
          ellipseIn: CGRect(x: cx - radius, y: cy - radius, width: 2 * radius, height: 2 * radius))
        let tone = cos(offset) * 0.12
        ctx.fill(
          circle,
          with: .radialGradient(
            Gradient(colors: [
              .white, palette.color(1, 0.22, offset: tone), palette.color(0.96, 0.48, offset: tone),
              palette.color(1, 0.13, offset: tone),
            ]), center: .init(x: cx - radius * 0.35, y: cy - radius * 0.44), startRadius: 0,
            endRadius: radius * 1.6))
        ctx.stroke(circle, with: .color(.white.opacity(0.72)), lineWidth: 1)
      }
    }

    func drawAirtime(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
      let page = Path(CGRect(origin: .zero, size: size))
      ctx.fill(page, with: .color(Color(red: 0.98, green: 0.975, blue: 0.96)))
      let x = size.width * (banner ? 0.1 : 0.5 + sin(time * 0.72) * 0.15)
      let y = size.height * (banner ? 0.5 : 0.32)
      ctx.fill(
        page,
        with: .radialGradient(
          Gradient(colors: [palette.color(1, 0.6).opacity(0.21), .clear]),
          center: CGPoint(x: x, y: y), startRadius: 0,
          endRadius: min(size.width, size.height) * 0.62))
    }

    func drawNocturne(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
      let page = Path(CGRect(origin: .zero, size: size))
      ctx.fill(page, with: .color(Color(red: 0.038, green: 0.041, blue: 0.061)))
      let light = CGPoint(
        x: size.width * (banner ? 0.08 : 0.5 + sin(time * 0.37) * 0.32),
        y: size.height * (banner ? 0.5 : 0.26))
      ctx.fill(
        page,
        with: .radialGradient(
          Gradient(colors: [
            palette.color(0.40, 0.72), palette.color(0.17, 0.46), .clear,
          ]), center: light, startRadius: 0, endRadius: max(size.width, size.height) * 0.56))
      if banner {
        let border = Path(
          roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4), cornerRadius: 17)
        ctx.stroke(border, with: .color(BillboardStyle.champagne.opacity(0.50)), lineWidth: 0.7)
      }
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

#endif
