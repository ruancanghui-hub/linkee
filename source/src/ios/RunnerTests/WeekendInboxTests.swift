import UniformTypeIdentifiers
import XCTest
@testable import Runner

final class WeekendInboxTests: XCTestCase {
  private var folder: URL!
  private var inbox: WeekendInbox!

  override func setUpWithError() throws {
    folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    inbox = try WeekendInbox(folder: folder)
  }

  override func tearDownWithError() throws {
    try FileManager.default.removeItem(at: folder)
  }

  private func widget() throws -> WeekendSnapshot {
    let data = try Data(contentsOf: folder.appendingPathComponent(WeekendSnapshot.file))
    return try JSONDecoder().decode(WeekendSnapshot.self, from: data)
  }

  func testPendingSurvivesRelaunchAndDeduplicatesExactUrlsOnly() throws {
    let first = "https://example.org/a%2Fb?x=1&src=post#one"
    let second = "https://example.org/a%2Fb?x=1&src=post#two"
    XCTAssertEqual(try inbox.enqueue(["url": first]).count, 1)
    XCTAssertEqual(try inbox.enqueue(["url": second]).count, 2)
    let repeated = try inbox.enqueue(["url": first, "text": "private"])
    XCTAssertTrue(repeated.duplicate)
    XCTAssertEqual(repeated.count, 2)
    let reopened = try WeekendInbox(folder: folder)
    let queue = try reopened.pending()
    XCTAssertEqual(queue.compactMap { $0["url"] }, [first, second, first])
    XCTAssertEqual(queue.last?["duplicate"], "true")
    XCTAssertNil(queue.last?["text"])
    XCTAssertEqual(try reopened.pending(), queue)
    let id = try XCTUnwrap(queue.first?["id"])
    try reopened.acknowledge(id)
    try reopened.acknowledge(id)
    XCTAssertEqual(try reopened.pending(), Array(queue.dropFirst()))
    XCTAssertEqual(try widget().pending, 2)
    XCTAssertTrue(try reopened.enqueue(["url": first]).duplicate)
  }

  func testTextAndImagesRemainLocalAndCanBeRetried() throws {
    XCTAssertEqual(try inbox.enqueue(["text": "口令"], extraImages: ["1.png", "2.jpg"]).count, 3)
    let queue = try inbox.pending()
    XCTAssertEqual(queue.first?["text"], "口令")
    XCTAssertEqual(queue.compactMap { $0["imagePath"] }, ["1.png", "2.jpg"])
    let data = try Data(contentsOf: folder.appendingPathComponent(WeekendSnapshot.file))
    let json = String(decoding: data, as: UTF8.self)
    XCTAssertFalse(json.contains("口令"))
    XCTAssertFalse(json.contains("1.png"))
    XCTAssertNil(try widget().cover)
  }

  func testExistingFirstLinkDoesNotDiscardNewLinkOrCopyPhotoTwice() throws {
    let old = "https://example.org/old"
    let new = "https://example.org/new?shop[]=2&src=a%2Fb#one"
    try inbox.sync(snapshot: WeekendSnapshot(pending: 1, remaining: 1, total: 1), urls: [old])
    let text = "原有：\(old)；新店「\(new)」。\n\(new)"
    let receipt = try inbox.enqueue(["url": old, "text": text, "imagePath": "cover.jpg"])
    XCTAssertFalse(receipt.duplicate)
    XCTAssertEqual(receipt.link, new)
    XCTAssertEqual(receipt.added, 1)
    XCTAssertEqual(receipt.duplicates, 1)
    XCTAssertEqual(receipt.count, 2)
    let rows = try inbox.pending()
    XCTAssertEqual(rows.compactMap { $0["url"] }, [old, new])
    XCTAssertEqual(rows.first?["duplicate"], "true")
    XCTAssertNil(rows.first?["text"])
    XCTAssertEqual(rows.last?["text"], text)
    XCTAssertEqual(rows.compactMap { $0["imagePath"] }, ["cover.jpg"])
    XCTAssertEqual(try widget().pending, 2)
    XCTAssertEqual(try widget().remaining, 1)
  }

  func testNewLinksAreSavedOnceAcrossTextTitleAndProviderAndRetriedAsDuplicates() throws {
    let a = "https://example.org/a?id=1#one"
    let b = "https://example.org/a?id=1#two"
    let payload = ["text": "【\(a)】、\(b)？\n\(a)", "title": b, "imagePath": "one.jpg"]
    let receipt = try inbox.enqueue(payload, extraImages: ["two.jpg"])
    XCTAssertEqual(receipt.added, 3)
    XCTAssertEqual(receipt.duplicates, 0)
    XCTAssertEqual(receipt.count, 3)
    let rows = try inbox.pending()
    XCTAssertEqual(rows.compactMap { $0["url"] }, [a, b])
    XCTAssertEqual(rows.compactMap { $0["imagePath"] }, ["one.jpg", "two.jpg"])
    XCTAssertEqual(Set(rows.compactMap { $0["id"] }).count, 3)
    for _ in 0..<2 {
      let repeated = try inbox.enqueue(["url": a, "text": "\(a)，\(b)"], extraURLs: [a, b])
      XCTAssertTrue(repeated.duplicate)
      XCTAssertEqual(repeated.added, 0)
      XCTAssertEqual(repeated.duplicates, 2)
      XCTAssertEqual(repeated.count, 3)
      XCTAssertEqual(try inbox.pending().count, 5)
    }
    XCTAssertEqual(try widget().remaining, 3)
  }

  func testStaleDuplicateDoesNotBlockNewShareAfterPurge() throws {
    let url = "https://example.org/purged"
    for acknowledgeBeforeReshare in [false, true] {
      try inbox.sync(snapshot: WeekendSnapshot(), urls: [url])
      XCTAssertTrue(try inbox.enqueue(["url": url]).duplicate)
      let locator = try XCTUnwrap(inbox.pending().first?["id"])
      try inbox.sync(snapshot: WeekendSnapshot(), urls: [])
      if acknowledgeBeforeReshare { try inbox.acknowledge(locator) }
      let fresh = try inbox.enqueue(["url": url, "text": "新分享"])
      XCTAssertFalse(fresh.duplicate)
      XCTAssertEqual(fresh.count, 1)
      let queue = try inbox.pending()
      XCTAssertEqual(queue.count, 1)
      XCTAssertEqual(queue.first?["text"], "新分享")
      try inbox.acknowledge(try XCTUnwrap(queue.first?["id"]))
    }
  }

  func testSyncConfirmsOnlyPersistedTextWhenAcknowledgmentWasInterrupted() throws {
    _ = try inbox.enqueue(["text": "a"])
    _ = try inbox.enqueue(["text": "b"])
    let rows = try inbox.pending()
    let a = try XCTUnwrap(rows.first?["id"])
    try inbox.sync(
      snapshot: WeekendSnapshot(pending: 1, remaining: 1, total: 1), urls: [], confirmedIDs: [a]
    )
    XCTAssertEqual(try inbox.pending(), Array(rows.dropFirst()))
    XCTAssertEqual(try widget().pending, 2)
    try inbox.acknowledge(a)
    XCTAssertEqual(try widget().pending, 2)
    XCTAssertEqual(try inbox.pending().compactMap { $0["text"] }, ["b"])
  }

  func testFailedWriteDoesNotOverwriteUnreadableQueue() throws {
    let file = folder.appendingPathComponent("weekend-inbox.json")
    let old = Data("interrupted".utf8)
    try old.write(to: file)
    XCTAssertThrowsError(try inbox.enqueue(["url": "https://example.org"]))
    XCTAssertEqual(try Data(contentsOf: file), old)
  }

  func testCompletedDayStaysClosedUntilMidnightAndCoverCanBeRemoved() throws {
    let url = "https://example.org"
    let snapshot = WeekendSnapshot(pending: 7, remaining: 0, total: 3, candidates: 2, cover: Data([1]))
    try inbox.sync(snapshot: snapshot, urls: [url])
    XCTAssertTrue(try inbox.enqueue(["url": url]).duplicate)
    XCTAssertEqual(try inbox.enqueue(["text": "新口令"]).count, 8)
    let current = try widget()
    XCTAssertEqual(current.remaining, 0)
    XCTAssertEqual(current.cover, snapshot.cover)
    let tomorrow = current.forDisplay(at: try XCTUnwrap(Calendar.current.dateInterval(of: .day, for: Date())).end)
    XCTAssertEqual(tomorrow.remaining, 3)
    XCTAssertNil(tomorrow.cover)
    try inbox.sync(snapshot: WeekendSnapshot(), urls: [])
    XCTAssertNil(try widget().cover)
  }

  func testTextExtractionPreservesQueryAndRejectsLocalAndCustomSchemes() {
    let url = "https://a.example/path%2Fx?x=1&y=2#part"
    XCTAssertEqual(WeekendLink.first(in: "到这里 \(url)，打开看看"), url)
    XCTAssertEqual(WeekendLink.first(in: "\(url) 分享口令"), url)
    XCTAssertNil(WeekendLink.first(in: "file:///tmp/a"))
    XCTAssertNil(WeekendLink.first(in: "lianji://weekend"))
    XCTAssertNil(WeekendLink.first(in: "http://"))
  }

  func testTextArrayParametersSurviveDeduplicationBeforeFirstAppLaunch() throws {
    let urls = ["https://example.org/shop?id[]=1#one", "https://example.org/shop?id[]=2#two"]
    for url in urls {
      let link = try XCTUnwrap(WeekendLink.first(in: "查看 [\(url)]"))
      XCTAssertEqual(link, url)
      XCTAssertFalse(try inbox.enqueue(["url": link]).duplicate)
    }
    XCTAssertTrue(try inbox.enqueue(["url": urls[0]]).duplicate)
    XCTAssertEqual(try widget().pending, 2)
    XCTAssertEqual(try widget().remaining, 2)
    XCTAssertNil(try widget().cover)
  }

  func testURLProviderCanSupplyBytesInsteadOfNSURL() throws {
    let url = try XCTUnwrap(URL(string: "https://example.org/a%2Fb?id=42&src=post#one"))
    let provider = NSItemProvider()
    let type = UTType.url.identifier
    provider.registerDataRepresentation(forTypeIdentifier: type, visibility: .all) { done in
      done(url.dataRepresentation, nil)
      return nil
    }
    let loaded = expectation(description: "read public.url")
    provider.loadItem(forTypeIdentifier: type, options: nil) { item, error in
      XCTAssertNil(error)
      XCTAssertEqual(WeekendLink.fromProvider(item), url.absoluteString)
      loaded.fulfill()
    }
    wait(for: [loaded], timeout: 5)
    XCTAssertEqual(WeekendLink.fromProvider(url as NSURL), url.absoluteString)
    XCTAssertEqual(WeekendLink.fromProvider(url.absoluteString as NSString), url.absoluteString)
    XCTAssertNil(WeekendLink.fromProvider(Data("file:///tmp/a".utf8) as NSData))
    XCTAssertNil(WeekendLink.fromProvider(Data("lianji://weekend".utf8) as NSData))
  }

  func testMondayClearsLastWeeksSelectionWithoutReopeningSunday() throws {
    let calendar = Calendar(identifier: .gregorian)
    let sunday = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 27)))
    let monday = try XCTUnwrap(calendar.dateInterval(of: .day, for: sunday)).end
    let done = WeekendSnapshot(date: sunday, pending: 2, remaining: 0, total: 3, candidates: 1)
    let before = done.forDisplay(at: monday.addingTimeInterval(-1))
    XCTAssertEqual(before.candidates, 1)
    XCTAssertEqual(before.remaining, 0)
    let after = before.forDisplay(at: monday)
    XCTAssertEqual(after.candidates, 0)
    XCTAssertEqual(after.remaining, 2)
    XCTAssertEqual(after.total, 2)
  }

  func testSimultaneousSavesDoNotLoseShares() throws {
    DispatchQueue.concurrentPerform(iterations: 12) { index in
      do { _ = try self.inbox.enqueue(["url": "https://example.org/\(index)"]) }
      catch { XCTFail("Save failed: \(error)") }
    }
    XCTAssertEqual(try inbox.pending().count, 12)
    XCTAssertEqual(try widget().pending, 12)
    XCTAssertEqual(try widget().remaining, 3)
  }
}
