import Flutter
import UIKit
import XCTest
@testable import Runner

class RunnerTests: XCTestCase {

  private let appGroupId = "group.com.nightelf.365till"
  private let pendingShareKey = "pending_share_url"
  private let pendingSharePayloadKey = "pending_share_payload"

  override func tearDown() {
    let defaults = UserDefaults(suiteName: appGroupId)
    defaults?.removeObject(forKey: pendingShareKey)
    defaults?.removeObject(forKey: pendingSharePayloadKey)
    defaults?.synchronize()
    super.tearDown()
  }

  func testStorePendingShareUrlPreservesExistingTextAndImagePath() throws {
    let defaults = try XCTUnwrap(UserDefaults(suiteName: appGroupId))
    let existingPayload = """
      {
        "url": "https://example.com/article",
        "title": "分享标题",
        "text": "分享标题\\n分享正文",
        "imagePath": "/shared/share_123.jpg"
      }
      """
    defaults.set(existingPayload, forKey: pendingSharePayloadKey)
    defaults.synchronize()

    ShareBridgePlugin.storePendingShareUrl("https://example.com/article")

    let storedRaw = try XCTUnwrap(defaults.string(forKey: pendingSharePayloadKey))
    let storedData = try XCTUnwrap(storedRaw.data(using: .utf8))
    let storedPayload = try XCTUnwrap(
      JSONSerialization.jsonObject(with: storedData) as? [String: String]
    )

    XCTAssertEqual(storedPayload["url"], "https://example.com/article")
    XCTAssertEqual(storedPayload["title"], "分享标题")
    XCTAssertEqual(storedPayload["text"], "分享标题\n分享正文")
    XCTAssertEqual(storedPayload["imagePath"], "/shared/share_123.jpg")
  }

  func testConsumePendingSharePayloadAlsoClearsLegacyUrlFallback() throws {
    let defaults = try XCTUnwrap(UserDefaults(suiteName: appGroupId))
    defaults.set(
      #"{"url":"https://example.com/article","text":"分享正文"}"#,
      forKey: pendingSharePayloadKey
    )
    defaults.set("https://example.com/article", forKey: pendingShareKey)
    defaults.synchronize()

    XCTAssertNotNil(ShareBridgePlugin.consumePendingSharePayload())
    XCTAssertNil(defaults.string(forKey: pendingSharePayloadKey))
    XCTAssertNil(defaults.string(forKey: pendingShareKey))
  }

  func testStorePendingShareUrlDoesNotMergeUnrelatedStalePayload() throws {
    let defaults = try XCTUnwrap(UserDefaults(suiteName: appGroupId))
    defaults.set(
      #"{"url":"https://old.example/article","text":"旧正文","imagePath":"/shared/old.jpg"}"#,
      forKey: pendingSharePayloadKey
    )
    defaults.synchronize()

    ShareBridgePlugin.storePendingShareUrl("https://new.example/article")

    let storedRaw = try XCTUnwrap(defaults.string(forKey: pendingSharePayloadKey))
    let storedData = try XCTUnwrap(storedRaw.data(using: .utf8))
    let storedPayload = try XCTUnwrap(
      JSONSerialization.jsonObject(with: storedData) as? [String: String]
    )

    XCTAssertEqual(storedPayload, ["url": "https://new.example/article"])
  }

  func testShareDeepLinkRoundTripsUrlContainingQueryAndFragment() throws {
    let sharedUrl = "https://example.com/a%2Fb?id=42&utm_source=share#part"

    let openUrl = try XCTUnwrap(ShareDeepLink.makeOpenUrl(sharedUrl: sharedUrl))

    XCTAssertEqual(ShareDeepLink.extractSharedUrl(from: openUrl), sharedUrl)
  }

  func testSharePayloadTextKeepsSystemTitleAndUniqueContent() {
    let resolved = SharePayloadText.resolve(
      titleCandidates: ["", "分享标题"],
      textCandidates: ["分享正文", "分享正文", "补充内容"]
    )

    XCTAssertEqual(resolved.title, "分享标题")
    XCTAssertEqual(resolved.text, "分享正文\n补充内容")
  }

}
