// 参考实现：复制到 Widget Extension 目标中的 Swift 文件（见同目录 README.md）。
// kind 必须为 "Till365Widget"，与 Flutter `HomeWidget.updateWidget(iOSName:)` 一致。

import SwiftUI
import WidgetKit

private let kAppGroup = "group.com.nightelf.365till"

struct Till365Entry: TimelineEntry {
  let date: Date
  let title: String
  let dayLabel: String
  let stale: Bool
  let hasEvent: Bool
  let eventId: String
}

struct Till365WidgetEntryView: View {
  var entry: Till365Entry

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(entry.title)
        .font(.headline)
        .lineLimit(2)
      if entry.hasEvent {
        Text(entry.dayLabel)
          .font(.system(size: 28, weight: .heavy, design: .default))
          .italic()
      }
      if entry.stale {
        Text("May be outdated")
          .font(.caption2)
          .foregroundColor(.secondary)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(12)
  }
}

struct Till365Provider: TimelineProvider {
  func placeholder(in context: Context) -> Till365Entry {
    Till365Entry(
      date: Date(),
      title: "365 Till",
      dayLabel: "—",
      stale: false,
      hasEvent: false,
      eventId: "",
    )
  }

  func getSnapshot(in context: Context, completion: @escaping (Till365Entry) -> Void) {
    completion(Self.readEntry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Till365Entry>) -> Void) {
    let entry = Self.readEntry()
    let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
    completion(Timeline(entries: [entry], policy: .after(next)))
  }

  private static func readEntry() -> Till365Entry {
    let ud = UserDefaults(suiteName: kAppGroup) ?? .standard
    let has = ud.bool(forKey: "has_event")
    let title = ud.string(forKey: "title") ?? "365 Till"
    let day = ud.string(forKey: "day_label") ?? ""
    let stale = ud.bool(forKey: "stale")
    let eid = ud.string(forKey: "event_id") ?? ""
    return Till365Entry(
      date: Date(),
      title: title,
      dayLabel: day,
      stale: stale,
      hasEvent: has,
      eventId: eid,
    )
  }
}

private func till365WidgetLink(_ entry: Till365Entry) -> URL? {
  if entry.hasEvent, !entry.eventId.isEmpty {
    return URL(string: "till365://event?id=\(entry.eventId)")
  }
  return URL(string: "till365://today")
}

@main
struct Till365Widget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "Till365Widget", provider: Till365Provider()) { entry in
      Till365WidgetEntryView(entry: entry)
        .widgetURL(till365WidgetLink(entry))
    }
    .configurationDisplayName("365 Till")
    .description("Today countdown at a glance.")
  }
}
