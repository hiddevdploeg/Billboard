#if !os(watchOS)
  import SwiftUI

  struct AirtimeMarks: Shape {
    func path(in rect: CGRect) -> Path {
      var path = Path()
      for line in [
        (0.02, 0.74, 0.10, 0.7), (0.10, 0.86, 0.14, 0.79),
        (0.86, 0.18, 0.90, 0.08), (0.91, 0.26, 0.99, 0.22), (0.92, 0.36, 0.98, 0.38),
      ] {
        path.move(to: CGPoint(x: rect.width * line.0, y: rect.height * line.1))
        path.addLine(to: CGPoint(x: rect.width * line.2, y: rect.height * line.3))
      }
      return path
    }
  }

  struct NocturneFrame: View {
    var body: some View {
      let gold = BillboardStyle.champagne
      ZStack {
        ForEach([0, 5], id: \.self) { inset in
          Capsule().inset(by: CGFloat(inset))
            .stroke(
              LinearGradient(
                colors: [gold.opacity(0.28), gold, gold.opacity(0.30)], startPoint: .topLeading,
                endPoint: .bottomTrailing), lineWidth: inset == 0 ? 0.85 : 0.5)
        }
        VStack {
          diamond
          Spacer()
          diamond
        }.padding(.vertical, -3)
      }.accessibilityHidden(true)
    }

    private var diamond: some View {
      Rectangle().fill(BillboardStyle.champagne).frame(width: 10, height: 10)
        .rotationEffect(.degrees(45)).scaleEffect(x: 0.68, y: 1)
    }
  }
#endif
