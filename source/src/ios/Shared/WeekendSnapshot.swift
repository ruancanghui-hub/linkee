import Foundation

/// The widget reads only this snapshot. No URLs, share text or file paths.
struct WeekendSnapshot: Codable, Equatable {
  static let group = "group.com.nightelf.365till"
  static let kind = "WeekendLetter"
  static let file = "weekend-widget.json"
  static let link = URL(string: "lianji://weekend")!

  var date = Date()
  var pending = 0
  var remaining = 0
  var total = 0
  var candidates = 0
  var cover: Data?

  /// Before the first app visit of a new day, estimate the next draw.
  /// A completed, nonempty draw stays closed until the next local midnight.
  func forDisplay(at now: Date, extra: Int = 0) -> Self {
    var result = self
    result.pending += extra
    let calendar = Calendar.current
    if !calendar.isDate(date, inSameDayAs: now) || total == 0 {
      result.remaining = min(3, result.pending)
      result.total = result.remaining
      result.cover = nil
    }
    var week = calendar
    week.firstWeekday = 2
    if !week.isDate(date, equalTo: now, toGranularity: .weekOfYear) {
      result.candidates = 0
    }
    result.date = now
    return result
  }
}
