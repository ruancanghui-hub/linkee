import ImageIO
import SwiftUI
import UIKit

enum WeekendImage {
  static let mascot = thumbnail(Bundle.main.path(forResource: "mascot", ofType: "png"), pixels: 420)

  /// Limit memory use in extensions, honor orientation and discard original metadata.
  static func thumbnail(_ path: String?, pixels: Int) -> UIImage? {
    guard let path, let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil)
    else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: pixels,
      kCGImageSourceCreateThumbnailWithTransform: true
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return nil }
    return UIImage(cgImage: image)
  }
}

/// Stationery shared by the extensions. No link, host-app asset or network lookup
/// is needed to draw the paper, the sun or the cancellation mark.
enum WeekendPaper {
  static let ink = Color(red: 0.25, green: 0.145, blue: 0.08)
  static let muted = Color(red: 0.435, green: 0.32, blue: 0.245)
  static let clay = Color(red: 0.70, green: 0.225, blue: 0.08)
  static let seal = Color(red: 0.85, green: 0.36, blue: 0.17)
  static let edge = Color(red: 0.89, green: 0.76, blue: 0.65)
  static let stock = LinearGradient(
    colors: [Color(red: 1, green: 0.98, blue: 0.95), Color(red: 0.99, green: 0.934, blue: 0.87)],
    startPoint: .topLeading, endPoint: .bottomTrailing
  )

  static func title(_ size: CGFloat, relativeTo style: Font.TextStyle = .headline) -> Font {
    if UIFont(name: "STSongti-SC-Bold", size: size) != nil {
      return .custom("STSongti-SC-Bold", size: size, relativeTo: style)
    }
    return .system(size: size, weight: .semibold, design: .serif)
  }
}

struct WeekendSun: View {
  var body: some View {
    Canvas { context, size in
      let r = size.width * 0.23
      let center = CGPoint(x: size.width / 2, y: size.height * 0.8)
      var rays = Path()
      rays.addArc(center: center, radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
      for i in 0...6 {
        let angle = CGFloat(i) * .pi / 6
        let vector = CGPoint(x: cos(angle), y: -sin(angle))
        rays.move(to: CGPoint(x: center.x + vector.x * r * 1.46, y: center.y + vector.y * r * 1.46))
        rays.addLine(to: CGPoint(x: center.x + vector.x * r * 2, y: center.y + vector.y * r * 2))
      }
      context.stroke(rays, with: .color(.orange), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
    }
    .aspectRatio(1.4, contentMode: .fit).accessibilityHidden(true)
  }
}

struct WeekendPostmark: View {
  var confirmed = false

  var body: some View {
    Canvas { context, size in
      let side = min(size.height, size.width * 0.64)
      context.scaleBy(x: side / 60, y: side / 60)
      let dye = GraphicsContext.Shading.color(WeekendPaper.seal.opacity(0.88))
      let outer = CGRect(x: 1, y: 1, width: 58, height: 58)
      context.fill(Path(ellipseIn: outer), with: .color(Color.white.opacity(0.63)))
      context.stroke(Path(ellipseIn: outer), with: dye, lineWidth: 1.3)
      context.stroke(Path(ellipseIn: outer.insetBy(dx: 4, dy: 4)), with: dye,
                     style: StrokeStyle(lineWidth: 1, dash: [6, 1, 2, 1]))
      var waves = Path()
      for y in [CGFloat(20), 30, 40] {
        waves.move(to: CGPoint(x: 62, y: y))
        waves.addCurve(to: CGPoint(x: 93, y: y - 1),
                       control1: CGPoint(x: 75, y: y - 9),
                       control2: CGPoint(x: 80, y: y + 7))
      }
      context.stroke(waves, with: dye, style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
      let symbol = Image(systemName: confirmed ? "checkmark" : "sunset.fill")
      var imprint = context.resolve(symbol)
      imprint.shading = dye
      let box = confirmed ? CGRect(x: 16, y: 18, width: 28, height: 24)
                          : CGRect(x: 12, y: 15, width: 36, height: 30)
      context.draw(imprint, in: box)
    }
    .aspectRatio(1.6, contentMode: .fit).accessibilityHidden(true)
  }
}
