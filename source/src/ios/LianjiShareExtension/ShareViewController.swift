import UIKit
import UniformTypeIdentifiers

private let appGroupId = "group.com.nightelf.365till"
private let pendingShareKey = "pending_share_url"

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
    for provider in providers {
      if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
        provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] item, _ in
          DispatchQueue.main.async {
            if let url = item as? URL {
              self?.deliver(url.absoluteString)
            } else {
              self?.finish()
            }
          }
        }
        return
      }
      if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
        provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] item, _ in
          DispatchQueue.main.async {
            if let text = item as? String {
              self?.deliver(text)
            } else {
              self?.finish()
            }
          }
        }
        return
      }
    }
    finish()
  }

  private func deliver(_ text: String) {
    guard let url = ShareViewController.extractUrl(from: text) else {
      finish()
      return
    }
    storePendingShareUrl(url)
    if let encoded = url.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
       let openUrl = URL(string: "lianji://share?url=\(encoded)") {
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

  private func storePendingShareUrl(_ url: String) {
    guard let defaults = UserDefaults(suiteName: appGroupId) else { return }
    defaults.set(url, forKey: pendingShareKey)
    defaults.synchronize()
  }
}
