import Flutter
import UIKit
import WidgetKit

private let appGroupId = "group.com.nightelf.365till"
private let pendingShareKey = "pending_share_url"
private let pendingSharePayloadKey = "pending_share_payload"

/// iOS 分享桥：App Group + MethodChannel，供 Share Extension 与主 App 传递 URL。
final class ShareBridgePlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.nightelf.lianji/share",
      binaryMessenger: registrar.messenger()
    )
    let instance = ShareBridgePlugin()
    instance.channel = channel
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addSceneDelegate(instance)
  }

  static func register(engineBridge: FlutterImplicitEngineBridge) {
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ShareBridgePlugin") {
      register(with: registrar)
    }
  }

  private var widgetTapped = false
  private var channel: FlutterMethodChannel?
  private let work = DispatchQueue(label: "com.nightelf.lianji.weekend")

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    self.scene(scene, openURLContexts: connectionOptions?.urlContexts ?? [])
  }

  func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) -> Bool {
    guard contexts.contains(where: { $0.url == WeekendSnapshot.link }) else { return false }
    widgetTapped = true
    // An active scene can receive a URL without a resume notification.
    // Keep the one-shot flag as the source of truth, including at cold launch.
    channel?.invokeMethod("weekendWidgetOpened", arguments: nil)
    return true
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "consumePendingSharePayload":
      result(ShareBridgePlugin.consumePendingSharePayload())
    case "consumePendingShareUrl":
      result(ShareBridgePlugin.consumePendingShareUrl())
    case "takeWidgetTap":
      let tapped = widgetTapped
      widgetTapped = false
      result(tapped)
    case "weekendWidgetInstalled":
      WidgetCenter.shared.getCurrentConfigurations { response in
        let installed = try? response.get().contains { $0.kind == WeekendSnapshot.kind }
        DispatchQueue.main.async { result(installed) }
      }
    case "weekendWidgetRefresh":
      WidgetCenter.shared.reloadTimelines(ofKind: WeekendSnapshot.kind)
      result(nil)
    case "weekendPending", "weekendAck", "weekendSync":
      work.async {
        do {
          let inbox = try WeekendInbox()
          if call.method == "weekendPending" {
            let items = try inbox.pending()
            DispatchQueue.main.async { result(items) }
            return
          } else if call.method == "weekendAck", let id = call.arguments as? String {
            try inbox.acknowledge(id)
          } else if let args = call.arguments as? [String: Any],
                    let pending = args["pending"] as? Int, let remaining = args["remaining"] as? Int,
                    let total = args["total"] as? Int, let candidates = args["candidates"] as? Int,
                    let urls = args["urls"] as? [String] {
            let snapshot = WeekendSnapshot(
              pending: pending, remaining: remaining, total: total, candidates: candidates,
              cover: WeekendImage.thumbnail(args["coverPath"] as? String, pixels: 360)?
                .jpegData(compressionQuality: 0.85)
            )
            try inbox.sync(
              snapshot: snapshot, urls: urls,
              confirmedIDs: Set(args["confirmedIDs"] as? [String] ?? [])
            )
          } else {
            throw CocoaError(.coderInvalidValue)
          }
          DispatchQueue.main.async { result(nil) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "weekend_inbox", message: "暂存资料同步失败，请重试", details: nil))
          }
        }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func storePendingShareUrl(_ url: String) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    let normalizedUrl = url.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !normalizedUrl.isEmpty else { return }

    defaults.set(normalizedUrl, forKey: pendingShareKey)

    // 兼容旧版分享扩展的 lianji://share?url= 唤起方式。
    // 这里必须合并 URL，不能把已写入的标题/正文和图片路径覆盖掉。
    var payload: [String: String] = [:]
    if let raw = defaults.string(forKey: pendingSharePayloadKey),
       let data = raw.data(using: .utf8),
       let existing = try? JSONSerialization.jsonObject(with: data) as? [String: String],
       existing["url"]?.trimmingCharacters(in: .whitespacesAndNewlines) == normalizedUrl {
      payload = existing
    }
    payload["url"] = normalizedUrl

    if let data = try? JSONSerialization.data(withJSONObject: payload, options: []),
       let raw = String(data: data, encoding: .utf8) {
      defaults.set(raw, forKey: pendingSharePayloadKey)
    }
    defaults.synchronize()
  }

  static func storePendingSharePayload(
    url: String?,
    title: String? = nil,
    text: String?,
    imagePath: String?
  ) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    var payload: [String: String] = [:]
    if let value = url, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      payload["url"] = value.trimmingCharacters(in: .whitespacesAndNewlines)
      defaults.set(value, forKey: pendingShareKey)
    }
    if let value = title, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      payload["title"] = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    if let value = text, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      payload["text"] = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    if let value = imagePath, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      payload["imagePath"] = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    if payload.isEmpty { return }
    if let data = try? JSONSerialization.data(withJSONObject: payload, options: []),
       let raw = String(data: data, encoding: .utf8) {
      defaults.set(raw, forKey: pendingSharePayloadKey)
      defaults.synchronize()
    }
  }

  static func consumePendingSharePayload() -> String? {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return nil }
    let value = defaults.string(forKey: pendingSharePayloadKey)
    if value != nil {
      defaults.removeObject(forKey: pendingSharePayloadKey)
      defaults.removeObject(forKey: pendingShareKey)
      defaults.synchronize()
    }
    return value
  }

  static func consumePendingShareUrl() -> String? {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return nil }
    let value = defaults.string(forKey: pendingShareKey)
    if value != nil {
      defaults.removeObject(forKey: pendingShareKey)
      defaults.synchronize()
    }
    return value
  }

  static func extractShareUrl(from url: URL) -> String? {
    ShareDeepLink.extractSharedUrl(from: url)
  }
}
