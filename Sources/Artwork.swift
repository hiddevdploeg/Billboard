#if !os(watchOS)
  import SwiftUI
  import ImageIO

  /// A hue and saturation derived from small color clusters in the app icon.
  /// Lightness is controlled separately, so a pale icon never produces white-on-white type.
  struct Palette: Sendable {
    var hue: Double = 0.605
    var saturation: Double = 0.78
    func color(_ brightness: Double, _ strength: Double = 1, offset: Double = 0) -> Color {
      Color(
        hue: (hue + offset + 1).truncatingRemainder(dividingBy: 1),
        saturation: min(1, saturation * strength), brightness: brightness)
    }

    static func sample(_ image: CGImage) -> Palette {
      let n = 36
      guard let space = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
          data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
          space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            | CGBitmapInfo.byteOrder32Big.rawValue)
      else { return Palette() }
      context.draw(image, in: CGRect(x: 0, y: 0, width: n, height: n))
      var buckets = [(weight: Double, r: Double, g: Double, b: Double)](
        repeating: (0, 0, 0, 0), count: 512)
      guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { return Palette() }
      for i in stride(from: 0, to: n * n * 4, by: 4) where pixels[i + 3] >= 170 {
        let r = Double(pixels[i])
        let g = Double(pixels[i + 1])
        let b = Double(pixels[i + 2])
        let range = max(r, g, b) - min(r, g, b)
        guard range > 15 else { continue }
        let index = (Int(r) / 32) * 64 + (Int(g) / 32) * 8 + Int(b) / 32
        let x = i / 4 % n
        let y = i / 4 / n
        let edge = min(x, n - 1 - x, y, n - 1 - y) < 6
        let weight = (edge ? 1.6 : 1.0) * range
        buckets[index].weight += weight
        buckets[index].r += r * weight
        buckets[index].g += g * weight
        buckets[index].b += b * weight
      }
      guard let p = buckets.max(by: { $0.weight < $1.weight }), p.weight > 0 else {
        return Palette()
      }
      let r = p.r / p.weight
      let g = p.g / p.weight
      let b = p.b / p.weight
      let high = max(r, g, b)
      let d = high - min(r, g, b)
      guard d > 10 else { return Palette() }
      let angle = high == r ? (g - b) / d : high == g ? 2 + (b - r) / d : 4 + (r - g) / d
      return Palette(
        hue: (angle / 6 + 1).truncatingRemainder(dividingBy: 1),
        saturation: min(0.96, max(0.6, d / high)))
    }
  }

  struct Artwork: Sendable {
    let image: CGImage
    let palette: Palette
    init(image: CGImage) {
      self.image = image
      palette = Palette.sample(image)
    }

    static func decode(_ data: Data) -> Artwork? {
      guard let source = CGImageSourceCreateWithData(data as CFData, nil),
        let type = CGImageSourceGetType(source),
        ["public.png", "public.jpeg", "public.heic", "org.webmproject.webp"].contains(
          type as String),
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
        let w = properties[kCGImagePropertyPixelWidth] as? Int,
        let h = properties[kCGImagePropertyPixelHeight] as? Int,
        (1...4096).contains(w), (1...4096).contains(h)
      else { return nil }
      let options: [CFString: Any] = [
        kCGImageSourceThumbnailMaxPixelSize: 384,
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceShouldCacheImmediately: true,
      ]
      guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
      else { return nil }
      return Artwork(image: image)
    }
  }

  actor ArtStore {
    static let shared = ArtStore()
    private var cache: [URL: Artwork] = [:]
    private var pending: [URL: Task<Artwork?, Never>] = [:]
    func fetch(_ url: URL) async -> Artwork? {
      guard BillboardConfiguration.canPresent, url.isAppleArtwork else { return nil }
      if let art = cache[url] { return art }
      if let task = pending[url] { return await task.value }
      let task = Task<Artwork?, Never> {
        guard let data = try? await Transport.data(url, limit: 2_000_000) else { return nil }
        return Artwork.decode(data)
      }
      pending[url] = task
      let art = await task.value
      pending[url] = nil
      if cache.count >= 12, let key = cache.keys.first { cache.removeValue(forKey: key) }
      cache[url] = art
      return art
    }
  }

  struct AppIcon: View {
    let artwork: Artwork?
    let size: CGFloat
    var body: some View {
      Group {
        if let artwork {
          Image(decorative: artwork.image, scale: 1).resizable().scaledToFit()
        } else {
          Image(systemName: "app.dashed").resizable().scaledToFit().padding(size / 5)
        }
      }
      .frame(width: size, height: size)
      .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
      .accessibilityHidden(true)
    }
  }
#endif
