import CryptoKit
import Foundation
import WidgetKit

/// A queue entry is removed only after Flutter has persisted the corresponding item.
/// Atomic replacement keeps the previous queue intact even if iOS kills an extension.
struct WeekendInbox {
  typealias Payload = [String: String]
  private struct State: Codable {
    var queue: [Payload] = []
    var saved = Set<String>()
    var snapshot = WeekendSnapshot()

    func display(at now: Date) -> WeekendSnapshot {
      let extra = queue.filter { item in
        guard let url = item["url"] else { return true }
        return item["duplicate"] == nil && !saved.contains(digest(url))
      }.count
      return snapshot.forDisplay(at: now, extra: extra)
    }
  }

  private let folder: URL
  private var database: URL { folder.appendingPathComponent("weekend-inbox.json") }

  init(folder: URL? = FileManager.default.containerURL(
    forSecurityApplicationGroupIdentifier: WeekendSnapshot.group
  )) throws {
    guard let folder else { throw CocoaError(.fileNoSuchFile) }
    self.folder = folder
  }

  private static func digest(_ url: String) -> String {
    Data(SHA256.hash(data: Data(url.utf8))).base64EncodedString()
  }

  private func read() throws -> State {
    guard FileManager.default.fileExists(atPath: database.path) else { return State() }
    return try JSONDecoder().decode(State.self, from: Data(contentsOf: database))
  }

  /// Serializes read-modify-write across the host and concurrent share processes.
  private func update<T>(_ change: (inout State) throws -> T) throws -> T {
    let lock = open(folder.appendingPathComponent("weekend.lock").path, O_RDWR | O_CREAT, 0o600)
    guard lock >= 0 else { throw CocoaError(.fileWriteUnknown) }
    defer { close(lock) }
    guard flock(lock, LOCK_EX) == 0 else { throw CocoaError(.fileWriteUnknown) }
    defer { flock(lock, LOCK_UN) }
    var state = try read()
    let result = try change(&state)
    try JSONEncoder().encode(state).write(to: database, options: .atomic)
    // Widget refresh is best effort. A full widget cache must not roll back a saved share.
    let target = folder.appendingPathComponent(WeekendSnapshot.file)
    let display = state.display(at: Date())
    // A batch of acknowledgments normally leaves the visible counts unchanged.
    if let old = try? JSONDecoder().decode(WeekendSnapshot.self, from: Data(contentsOf: target)),
       Calendar.current.isDate(old.date, inSameDayAs: display.date),
       old.forDisplay(at: display.date) == display {
      return result
    }
    do {
      try JSONEncoder().encode(display).write(to: target, options: .atomic)
    } catch {
      // Never keep an old photo on disk when the user turned covers off.
      try? FileManager.default.removeItem(at: target)
    }
    WidgetCenter.shared.reloadTimelines(ofKind: WeekendSnapshot.kind)
    return result
  }

  func pending() throws -> [Payload] { try read().queue }

  struct SaveResult {
    let count: Int
    let added: Int
    let duplicates: Int
    let link: String?
    let duplicate: Bool
  }

  func enqueue(_ payload: Payload, extraURLs: [String] = [], extraImages: [String] = []) throws -> SaveResult {
    // One source may supply the same URL as an attachment, in its text and in its title.
    let provided = [payload["url"]].compactMap { $0 } + extraURLs
    let candidates = provided + WeekendLink.all(in: payload["text"]) + WeekendLink.all(in: payload["title"])
    var seen = Set<String>()
    let urls = candidates.filter { seen.insert($0).inserted }
    return try update { state in
      let now = Date()
      let formatter = ISO8601DateFormatter()
      formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
      let timestamp = formatter.string(from: now)
      func append(_ item: Payload) {
        var entry = item
        entry["id"] = UUID().uuidString
        entry["createdAt"] = timestamp
        state.queue.append(entry)
      }

      // A previous locator may outlive a purge. Only originals establish a duplicate.
      state.queue.removeAll { $0["duplicate"] != nil && seen.contains($0["url"] ?? "") }
      let queued = Set(state.queue.compactMap { $0["url"] })
      var firstNew: String?
      var duplicates = 0
      if urls.isEmpty { append(payload) }
      for url in urls {
        if queued.contains(url) || state.saved.contains(Self.digest(url)) {
          duplicates += 1
          append(["url": url, "duplicate": "true"])
        } else if firstNew == nil {
          // Store shared notes and the first image exactly once, even if the first URL was old.
          firstNew = url
          var entry = payload
          entry["url"] = url
          append(entry)
        } else {
          append(["url": url])
        }
      }
      for path in extraImages { append(["imagePath": path]) }
      return SaveResult(
        count: state.display(at: now).pending, added: max(1, urls.count) - duplicates + extraImages.count,
        duplicates: duplicates, link: firstNew ?? urls.first, duplicate: firstNew == nil && !urls.isEmpty
      )
    }
  }

  func acknowledge(_ id: String) throws {
    try update { state in
      guard let index = state.queue.firstIndex(where: { $0["id"] == id }) else { return }
      let before = state.display(at: Date())
      let item = state.queue.remove(at: index)
      if let url = item["url"], item["duplicate"] == nil {
        state.saved.insert(Self.digest(url))
      }
      // Keep the current pending count stable between ack and the next host snapshot.
      state.snapshot.pending += before.pending - state.display(at: Date()).pending
    }
  }

  func sync(snapshot: WeekendSnapshot, urls: [String], confirmedIDs: Set<String> = []) throws {
    try update { state in
      // A receipt can fail after the host committed a photo or plain text.
      // Remove only that committed batch, together with its corrected count.
      if !confirmedIDs.isEmpty {
        state.queue.removeAll { item in item["id"].map(confirmedIDs.contains) ?? false }
      }
      state.saved = Set(urls.map(Self.digest))
      state.snapshot = snapshot
    }
  }
}
