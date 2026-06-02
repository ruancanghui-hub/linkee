import UIKit
import UniformTypeIdentifiers

private let appGroupId = "group.com.nightelf.365till"
private let pendingShareKey = "pending_share_url"
private let pendingSharePayloadKey = "pending_share_payload"

/// 链记 Share Extension：接收链接写入 App Group 并唤起主 App。
class ShareViewController: UIViewController {
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    handleShare()
  }

  private func handleShare() {
    guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem else {
      finish()
      return
    }

    let providers = extensionItem.attachments ?? []
    if providers.isEmpty {
      finish()
      return
    }

    let group = DispatchGroup()
    let lock = NSLock()
    var capturedUrl: String?
    var capturedText: String?
    var capturedImagePath: String?

    for provider in providers {
      if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
        group.enter()
        provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { item, _ in
          defer { group.leave() }
          if let value = item as? URL {
            lock.lock()
            if capturedUrl == nil {
              capturedUrl = value.absoluteString
            }
            lock.unlock()
          }
        }
      }

      if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
        group.enter()
        provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, _ in
          defer { group.leave() }
          if let value = item as? String, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lock.lock()
            if capturedText == nil {
              capturedText = value
            }
            if capturedUrl == nil, let extracted = ShareViewController.extractUrl(from: value) {
              capturedUrl = extracted
            }
            lock.unlock()
          }
        }
      }

      if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
        group.enter()
        provider.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { [weak self] item, _ in
          defer { group.leave() }
          guard let self else { return }
          let copied = self.persistImage(item)
          if let copiedPath = copied {
            lock.lock()
            if capturedImagePath == nil {
              capturedImagePath = copiedPath
            }
            lock.unlock()
          }
        }
      }
    }

    group.notify(queue: .main) { [weak self] in
      self?.deliver(url: capturedUrl, text: capturedText, imagePath: capturedImagePath)
    }
  }

  private func deliver(url: String?, text: String?, imagePath: String?) {
    let normalizedUrl: String?
    if let value = url?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
      normalizedUrl = value
    } else if let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      normalizedUrl = ShareViewController.extractUrl(from: text)
    } else {
      normalizedUrl = nil
    }
    let normalizedText = text?.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedImage = imagePath?.trimmingCharacters(in: .whitespacesAndNewlines)

    if normalizedUrl == nil &&
        (normalizedText == nil || normalizedText!.isEmpty) &&
        (normalizedImage == nil || normalizedImage!.isEmpty) {
      finish()
      return
    }

    storePendingPayload(url: normalizedUrl, text: normalizedText, imagePath: normalizedImage)
    if let normalizedUrl,
       let encoded = normalizedUrl.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
       let openUrl = URL(string: "lianji://share?url=\(encoded)") {
      openHostApp(openUrl)
    } else if let openUrl = URL(string: "lianji://share") {
      openHostApp(openUrl)
    }
    finish()
  }

  private static func extractUrl(from text: String) -> String? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
      return trimmed
    }
    let pattern = "https?://[^\\s<>\"{}|\\\\^`\\[\\]]+"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
    let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
    guard let match = regex.firstMatch(in: trimmed, options: [], range: range),
          let r = Range(match.range, in: trimmed) else { return nil }
    return String(trimmed[r])
  }

  private func openHostApp(_ url: URL) {
    var responder: UIResponder? = self
    while let current = responder {
      if let application = current as? UIApplication {
        application.open(url, options: [:], completionHandler: nil)
        return
      }
      responder = current.next
    }
    // Extension 内 UIApplication 不可用时的 fallback
    let selector = sel_registerName("openURL:")
    var r: UIResponder? = self
    while let current = r {
      if current.responds(to: selector) {
        current.perform(selector, with: url)
        return
      }
      r = current.next
    }
  }

  private func finish() {
    extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
  }

  private func persistImage(_ item: NSSecureCoding?) -> String? {
    if let fileUrl = item as? URL {
      return copyImageToSharedContainer(from: fileUrl)
    }
    if let image = item as? UIImage {
      return writeImageDataToSharedContainer(data: image.jpegData(compressionQuality: 0.92))
    }
    return nil
  }

  private func copyImageToSharedContainer(from fileUrl: URL) -> String? {
    guard fileUrl.isFileURL else { return nil }
    do {
      let data = try Data(contentsOf: fileUrl)
      return writeImageDataToSharedContainer(data: data)
    } catch {
      return nil
    }
  }

  private func writeImageDataToSharedContainer(data: Data?) -> String? {
    guard let data else { return nil }
    guard let groupUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
      return nil
    }
    let sharedDir = groupUrl.appendingPathComponent("shared", isDirectory: true)
    do {
      try FileManager.default.createDirectory(
        at: sharedDir,
        withIntermediateDirectories: true,
        attributes: nil
      )
      let filename = "share_\(Int(Date().timeIntervalSince1970 * 1000)).jpg"
      let target = sharedDir.appendingPathComponent(filename)
      try data.write(to: target, options: .atomic)
      return target.path
    } catch {
      return nil
    }
  }

  private func storePendingPayload(url: String?, text: String?, imagePath: String?) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    var payload: [String: String] = [:]
    if let url, !url.isEmpty {
      payload["url"] = url
      defaults.set(url, forKey: pendingShareKey)
    }
    if let text, !text.isEmpty { payload["text"] = text }
    if let imagePath, !imagePath.isEmpty { payload["imagePath"] = imagePath }
    guard !payload.isEmpty else { return }
    if let data = try? JSONSerialization.data(withJSONObject: payload, options: []),
       let raw = String(data: data, encoding: .utf8) {
      defaults.set(raw, forKey: pendingSharePayloadKey)
    }
    defaults.synchronize()
  }
}
