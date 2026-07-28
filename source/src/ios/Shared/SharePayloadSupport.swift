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
