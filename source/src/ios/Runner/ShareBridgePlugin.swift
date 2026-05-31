import Flutter
import UIKit

private let appGroupId = "group.com.nightelf.365till"
private let pendingShareKey = "pending_share_url"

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
      case "consumePendingShareUrl":
        result(ShareBridgePlugin.consumePendingShareUrl())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "consumePendingShareUrl":
      result(ShareBridgePlugin.consumePendingShareUrl())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func storePendingShareUrl(_ url: String) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    defaults.set(url, forKey: pendingShareKey)
    defaults.synchronize()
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
