import Foundation

enum ShareDeepLink {
  static func makeOpenUrl(sharedUrl: String?) -> URL? {
    var components = URLComponents()
    components.scheme = "lianji"
    components.host = "share"

    if let value = normalized(sharedUrl) {
      components.queryItems = [URLQueryItem(name: "url", value: value)]
    }
    return components.url
  }

  static func extractSharedUrl(from url: URL) -> String? {
    guard url.scheme == "lianji", url.host == "share" else { return nil }
    guard let value = URLComponents(
      url: url,
      resolvingAgainstBaseURL: false
    )?.queryItems?.first(where: { $0.name == "url" })?.value else {
      return nil
    }
    return normalized(value)
  }

  private static func normalized(_ value: String?) -> String? {
    guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
          !trimmed.isEmpty else {
      return nil
    }
    return trimmed
  }
}

enum SharePayloadText {
  static func resolve(
    titleCandidates: [String?],
    textCandidates: [String?]
  ) -> (title: String?, text: String?) {
    let title = titleCandidates.lazy.compactMap(normalized).first
    var seen = Set<String>()
    var textParts: [String] = []

    for candidate in textCandidates {
      guard let value = normalized(candidate),
            value != title,
            seen.insert(value).inserted else {
        continue
      }
      textParts.append(value)
    }

    return (
      title: title,
      text: textParts.isEmpty ? nil : textParts.joined(separator: "\n")
    )
  }

  private static func normalized(_ value: String?) -> String? {
    guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
          !trimmed.isEmpty else {
      return nil
    }
    return trimmed
  }
}

enum WeekendLink {
  /// NSItemProvider can return the public.url representation as raw bytes.
  static func fromProvider(_ item: NSSecureCoding?) -> String? {
    if let url = item as? URL {
      guard ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
            let host = url.host, !host.isEmpty else { return nil }
      return url.absoluteString
    }
    if let data = item as? Data {
      guard let text = String(data: data, encoding: .utf8) else { return nil }
      let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
      return first(in: value) == value ? value : nil
    }
    return first(in: item as? String)
  }

  static func first(in value: String?) -> String? {
    all(in: value).first
  }

  // Keep balanced brackets in array parameters and IPv6 hosts, but not a closing wrapper.
  private static let web = try! NSRegularExpression(
    pattern: #"(?i)https?://(?:[^\s<>"{}|\\^\x60\[\]，。、“”‘’（）【】《》「」『』！？；：]|\[[^\s\[\]]*\])+"#
  )

  /// Preserve query, fragment and case exactly as shared. Only web links are actionable.
  static func all(in value: String?) -> [String] {
    guard let text = value else { return [] }
    let range = NSRange(text.startIndex..., in: text)
    return web.matches(in: text, range: range).compactMap { match in
      guard let bounds = Range(match.range, in: text) else { return nil }
      let url = text[bounds]
      // Older iOS versions reject unescaped query brackets when parsing the full URL.
      let base = url.prefix { $0 != "?" && $0 != "#" }
      guard let host = URLComponents(string: String(base))?.host, !host.isEmpty else { return nil }
      return String(url)
    }
  }
}
