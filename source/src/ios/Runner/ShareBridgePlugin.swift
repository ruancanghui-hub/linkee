import Flutter
import UIKit

private let appGroupId = "group.com.nightelf.365till"
private let pendingShareKey = "pending_share_url"
private let pendingSharePayloadKey = "pending_share_payload"

/// iOS 分享桥：App Group + MethodChannel，供 Share Extension 与主 App 传递 URL。
final class ShareBridgePlugin: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.nightelf.lianji/share",
      binaryMessenger: registrar.messenger()
    )
    let instance = ShareBridgePlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  static func register(engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "com.nightelf.lianji/share",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "consumePendingSharePayload":
        result(ShareBridgePlugin.consumePendingSharePayload())
      case "consumePendingShareUrl":
        result(ShareBridgePlugin.consumePendingShareUrl())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "consumePendingSharePayload":
      result(ShareBridgePlugin.consumePendingSharePayload())
    case "consumePendingShareUrl":
      result(ShareBridgePlugin.consumePendingShareUrl())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func storePendingShareUrl(_ url: String) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    defaults.set(url, forKey: pendingShareKey)
    let payload: [String: String] = ["url": url]
    if let data = try? JSONSerialization.data(withJSONObject: payload, options: []),
       let raw = String(data: data, encoding: .utf8) {
      defaults.set(raw, forKey: pendingSharePayloadKey)
    }
    defaults.synchronize()
  }

  static func storePendingSharePayload(url: String?, text: String?, imagePath: String?) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    var payload: [String: String] = [:]
    if let value = url, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      payload["url"] = value.trimmingCharacters(in: .whitespacesAndNewlines)
      defaults.set(value, forKey: pendingShareKey)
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
    if url.scheme == "lianji", url.host == "share" {
      if let q = url.queryParameters["url"], !q.isEmpty {
        return q.removingPercentEncoding ?? q
      }
    }
    return nil
  }
}

private extension URL {
  var queryParameters: [String: String] {
    guard let components = URLComponents(url: self, resolvingAgainstBaseURL: false),
          let items = components.queryItems else { return [:] }
    var dict: [String: String] = [:]
    for item in items {
      if let v = item.value { dict[item.name] = v }
    }
    return dict
  }
}
