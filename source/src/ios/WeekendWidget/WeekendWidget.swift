import SwiftUI
import WidgetKit

extension WeekendSnapshot: TimelineEntry {}

private struct WeekendProvider: TimelineProvider {
  func placeholder(in context: Context) -> WeekendSnapshot {
    WeekendSnapshot(pending: 3, remaining: 3, total: 3)
  }

  private func current() -> WeekendSnapshot {
    guard let folder = FileManager.default.containerURL(
      forSecurityApplicationGroupIdentifier: WeekendSnapshot.group
    ), let data = try? Data(contentsOf: folder.appendingPathComponent(WeekendSnapshot.file)),
    let entry = try? JSONDecoder().decode(WeekendSnapshot.self, from: data)
    else { return WeekendSnapshot() }
    return entry.forDisplay(at: Date())
  }

  func getSnapshot(in context: Context, completion: @escaping (WeekendSnapshot) -> Void) {
    completion(context.isPreview ? placeholder(in: context) : current())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<WeekendSnapshot>) -> Void) {
    let now = current()
    let midnight = Calendar.current.dateInterval(of: .day, for: now.date)!.end
    completion(Timeline(entries: [now, now.forDisplay(at: midnight)], policy: .after(midnight)))
  }
}

private struct LetterView: View {
  let entry: WeekendSnapshot
  @Environment(\.widgetFamily) private var family

  var body: some View {
    let card = WeekendCard(entry: entry, small: family == .systemSmall)
    if #available(iOSApplicationExtension 17.0, iOS 17.0, *) {
      card.containerBackground(for: .widget) { WeekendPaper.stock }
    } else {
      card.padding(14).background(WeekendPaper.stock)
    }
  }
}

struct WeekendCard: View {
  let entry: WeekendSnapshot
  var small = false
  private var complete: Bool { entry.total > 0 && entry.remaining == 0 }
  private var cover: UIImage? { entry.cover.flatMap { UIImage(data: $0) } }

  var body: some View {
    GeometryReader { proxy in
      if small {
        compact
      } else {
        let side = min(proxy.size.height, proxy.size.width * (cover == nil || complete ? 0.33 : 0.43))
        HStack(spacing: 8) {
          VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
              brand
              if !complete, cover != nil { mascot.frame(maxWidth: 80, maxHeight: 53) }
            }
            if complete {
              summary
            } else if cover == nil {
              HStack(spacing: 8) {
                number("待整理", entry.pending, "条", WeekendPaper.ink)
                Rectangle().fill(WeekendPaper.edge).frame(width: 1, height: 48)
                number("今天还剩", entry.remaining, "张", WeekendPaper.clay)
              }
            } else {
              remaining
              Text("待整理 \(entry.pending) 条 · 这周末 \(entry.candidates) 家")
                .font(.subheadline).foregroundColor(WeekendPaper.muted)
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
          .padding(.bottom, 8)
          .background(alignment: .bottom) { paperEdges }
          if !complete, let cover {
            postcard(cover, side: side)
          } else {
            VStack(spacing: 1) {
              mascot
              WeekendPostmark(confirmed: complete).frame(height: side * 0.38)
            }.frame(width: side)
          }
        }
      }
    }
    .lineLimit(1).minimumScaleFactor(0.68)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .foregroundColor(WeekendPaper.ink)
    .accessibilityElement(children: .combine)
    .accessibilityHint("打开链记，查看当前任务")
    .widgetURL(WeekendSnapshot.link)
  }

  private var compact: some View {
    VStack(alignment: .leading, spacing: 4) {
      brand
      Spacer(minLength: 0)
      if complete {
        summary
      } else {
        if let cover {
          Color.clear.frame(height: 36)
            .overlay(Image(uiImage: cover).resizable().scaledToFill())
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .privacySensitive().accessibilityHidden(true)
        }
        Text("待整理 \(entry.pending) 条").font(.subheadline)
        remaining
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }

  private var brand: some View {
    Text("链记").font(WeekendPaper.title(small ? 21 : 25))
      .padding(.trailing, 24)
      .overlay(alignment: .topTrailing) {
        WeekendSun().frame(width: 26).rotationEffect(.degrees(24)).offset(y: -5)
      }
  }

  private var mascot: some View {
    Group {
      if let image = WeekendImage.mascot {
        Image(uiImage: image).resizable().scaledToFit().accessibilityHidden(true)
      }
    }
  }

  private var remaining: some View {
    (Text("今天还剩 ") + Text("\(entry.remaining)").foregroundColor(WeekendPaper.clay)
      .font(.system(size: small ? 23 : 34, weight: .semibold, design: .serif)) + Text(" 张"))
      .font(WeekendPaper.title(small ? 17 : 23))
  }

  private var summary: some View {
    VStack(alignment: .leading, spacing: 4) {
      Label("今天 \(entry.total)/\(entry.total)", systemImage: "checkmark.circle.fill")
        .font(WeekendPaper.title(small ? 18 : 22)).foregroundColor(WeekendPaper.clay)
      Text("这周末 \(entry.candidates) 家").font(.subheadline)
      Text("待整理 \(entry.pending) 条").font(.subheadline)
    }
  }

  private var paperEdges: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.28)).rotationEffect(.degrees(-3))
      RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.71, green: 0.72, blue: 0.56))
        .rotationEffect(.degrees(4)).padding(.leading, 6)
      RoundedRectangle(cornerRadius: 8).fill(WeekendPaper.stock).offset(y: 6)
    }
    .frame(height: 16).offset(y: 13).accessibilityHidden(true)
  }

  private func postcard(_ image: UIImage, side: CGFloat) -> some View {
    Image(uiImage: image).resizable().scaledToFill()
      .frame(width: side - 12, height: side - 12).clipped().padding(6)
      .background(Color.white)
      .overlay(Rectangle().strokeBorder(Color.white, style: StrokeStyle(lineWidth: 2, dash: [4, 4])).padding(-2))
      .shadow(color: WeekendPaper.ink.opacity(0.22), radius: 3, y: 2)
      .rotationEffect(.degrees(-4)).offset(y: -4)
      .privacySensitive().accessibilityHidden(true)
      .overlay(alignment: .bottomTrailing) {
        WeekendPostmark().frame(width: side * 0.61).offset(x: 8, y: 8)
      }
  }

  private func number(_ label: String, _ value: Int, _ unit: String, _ color: Color) -> some View {
    VStack(spacing: 1) {
      Text(label).font(WeekendPaper.title(16))
      (Text("\(value)").font(.system(size: 39, weight: .semibold, design: .serif))
        .foregroundColor(color) + Text(" " + unit).font(WeekendPaper.title(21)))
    }.frame(maxWidth: .infinity)
  }
}

@main
struct WeekendWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WeekendSnapshot.kind, provider: WeekendProvider()) { entry in
      LetterView(entry: entry)
    }
    .configurationDisplayName("链记 · 周末来信")
    .description("看看今天还有几张，轻点继续整理。封面可在链记设置中开启。")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

#if DEBUG
private struct LetterWidgetPreviews: PreviewProvider {
  static var previews: some View {
    Group {
      LetterView(entry: WeekendSnapshot(pending: 3, remaining: 3, total: 3, candidates: 2))
        .previewContext(WidgetPreviewContext(family: .systemMedium))
      LetterView(entry: WeekendSnapshot(pending: 0, remaining: 0, total: 3, candidates: 5))
        .previewContext(WidgetPreviewContext(family: .systemSmall))
    }
  }
}
#endif
