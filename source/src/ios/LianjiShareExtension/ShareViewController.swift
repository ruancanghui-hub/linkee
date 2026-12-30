import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// The share sheet stays in the source app. Only an atomic inbox write earns a receipt.
final class ShareViewController: UIViewController {
  private var sheet: UIHostingController<Receipt>?

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .clear
    let host = UIHostingController(rootView: Receipt())
    host.view.backgroundColor = .clear
    host.view.frame = view.bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addChild(host)
    view.addSubview(host.view)
    host.didMove(toParent: self)
    sheet = host
    handleShare()
  }

  private func handleShare() {
    sheet?.rootView = Receipt()
    let items = extensionContext?.inputItems.compactMap { $0 as? NSExtensionItem } ?? []
    let providers = items.flatMap { $0.attachments ?? [] }
    let group = DispatchGroup()
    let serial = DispatchQueue(label: "com.nightelf.lianji.share.load")
    var links = [Int: [String]]()
    var texts = [Int: String]()
    var images = [Int: String]()
    var imageFailed = false

    for (index, provider) in providers.enumerated() {
      if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
        group.enter()
        provider.loadItem(forTypeIdentifier: UTType.url.identifier) { item, _ in
          defer { group.leave() }
          if let text = item as? String {
            let urls = WeekendLink.all(in: text)
            serial.sync { links[index] = urls }
          } else if let link = WeekendLink.fromProvider(item) {
            serial.sync { links[index] = [link] }
          }
        }
      }
      if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
        group.enter()
        provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) { item, _ in
          defer { group.leave() }
          let text = (item as? String) ?? (item as? NSAttributedString)?.string
            ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
          if let text { serial.sync { texts[index] = text } }
        }
      }
      if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
        group.enter()
        provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
          defer { group.leave() }
          do {
            guard let url, let folder = FileManager.default.containerURL(
              forSecurityApplicationGroupIdentifier: WeekendSnapshot.group
            ) else { throw CocoaError(.fileNoSuchFile) }
            let dir = folder.appendingPathComponent("shared", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent(UUID().uuidString).appendingPathExtension(url.pathExtension)
            try FileManager.default.copyItem(at: url, to: dest)
            serial.sync { images[index] = dest.path }
          } catch {
            serial.sync { imageFailed = true }
          }
        }
      }
    }

    group.notify(queue: serial) { [weak self] in
      let resolved = SharePayloadText.resolve(
        titleCandidates: items.map { $0.attributedTitle?.string },
        textCandidates: items.map { $0.attributedContentText?.string } + texts.keys.sorted().map { texts[$0] }
      )
      let urls = links.keys.sorted().flatMap { links[$0] ?? [] }
      let paths = images.keys.sorted().compactMap { images[$0] }
      let entry = [
        "title": resolved.title, "text": resolved.text, "url": urls.first, "imagePath": paths.first
      ].compactMapValues { $0 }
      var receipt: Receipt
      do {
        guard !entry.isEmpty, !imageFailed else { throw CocoaError(.fileReadUnknown) }
        let saved = try WeekendInbox().enqueue(
          entry, extraURLs: Array(urls.dropFirst()), extraImages: Array(paths.dropFirst())
        )
        let preview = WeekendImage.thumbnail(paths.first, pixels: 288)
        if saved.duplicate, let first = paths.first { try? FileManager.default.removeItem(atPath: first) }
        let link = saved.link
        let title = saved.added + saved.duplicates > 1
          ? "新存 \(saved.added) 条 · 已有 \(saved.duplicates) 条"
          : resolved.title ?? resolved.text ?? link ?? "图片"
        let detail = link.flatMap { URL(string: $0)?.host } ?? "待补资料 · 可在收藏中补入网址"
        receipt = Receipt(
          heading: saved.added == 0 ? "已经存过了" : "已暂存",
          count: saved.count, title: title, detail: detail, link: link,
          duplicate: saved.duplicate, preview: preview
        )
      } catch {
        for path in paths { try? FileManager.default.removeItem(atPath: path) }
        receipt = Receipt(heading: "暂存失败", detail: "未能保存分享内容，请重试。", failed: true)
      }
      DispatchQueue.main.async {
        receipt.retry = { [weak self] in self?.handleShare() }
        receipt.close = { [weak self] in self?.extensionContext?.completeRequest(returningItems: nil) }
        self?.sheet?.rootView = receipt
        UIAccessibility.post(notification: .announcement, argument: receipt.heading)
      }
    }
  }
}

struct Receipt: View {
  var heading = ""
  var count = 0
  var title = ""
  var detail = ""
  var link: String?
  var duplicate = false
  var preview: UIImage?
  var failed = false
  var retry: () -> Void = {}
  var close: () -> Void = {}
  @State private var expanded = false
  @Environment(\.verticalSizeClass) private var verticalSize

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var stamped = false

  private var source: String {
    guard let host = link.flatMap({ URL(string: $0)?.host?.lowercased() }) else { return detail }
    let platforms = [
      ("xiaohongshu.com", "小红书"), ("xhslink.com", "小红书"),
      ("dianping.com", "大众点评"), ("bilibili.com", "B站"), ("b23.tv", "B站"),
      ("douyin.com", "抖音"), ("mp.weixin.qq.com", "公众号")
    ]
    return platforms.first { host == $0.0 || host.hasSuffix("." + $0.0) }?.1 ?? detail
  }

  var body: some View {
    GeometryReader { proxy in
      ScrollView(showsIndicators: false) {
        content.frame(minHeight: proxy.size.height, alignment: .bottom)
      }
      .background(alignment: .bottom) {
        WeekendPaper.stock.frame(height: 45).ignoresSafeArea(edges: .bottom)
      }
    }
    .background(Color.black.opacity(0.24).ignoresSafeArea())
  }

  private var content: some View {
    VStack(spacing: 14) {
      Capsule().fill(WeekendPaper.edge)
        .frame(width: 38, height: 5)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 12).onEnded { drag in
          if !heading.isEmpty, drag.translation.height > 48 { close() }
        })
        .padding(.vertical, -18)
        .accessibilityHidden(true)
      if heading.isEmpty {
        ProgressView("正在暂存…").padding(40)
      } else {
        if !failed && verticalSize != .compact && !typeSize.isAccessibilitySize {
          illustration
        }
        Text(heading)
          .font(WeekendPaper.title(36, relativeTo: .largeTitle))
          .multilineTextAlignment(.center)
          .accessibilityAddTraits(.isHeader)
        if failed {
          Text(detail).multilineTextAlignment(.center)
          Button(action: retry) {
            Label("重试", systemImage: "arrow.clockwise")
              .frame(minWidth: 120, minHeight: 48)
              .background(WeekendPaper.clay).foregroundColor(.white)
              .clipShape(RoundedRectangle(cornerRadius: 14))
          }
        } else {
          Image(systemName: "leaf.fill")
            .font(.body).foregroundColor(Color(red: 0.44, green: 0.47, blue: 0.24))
            .rotationEffect(.degrees(20)).accessibilityHidden(true)
          Text("待整理 \(count) 条")
            .font(.title3).foregroundColor(WeekendPaper.muted)
          item.padding(.vertical, 10)
        }
        Button(action: close) {
          Text("返回原应用").frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .foregroundColor(WeekendPaper.muted)
      }
    }
    .buttonStyle(.plain).foregroundColor(WeekendPaper.ink).tint(WeekendPaper.clay)
    .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 16)
    .frame(maxWidth: .infinity)
    .background {
      RoundedRectangle(cornerRadius: 30, style: .continuous)
        .fill(WeekendPaper.stock)
        .padding(.bottom, -40)
        .ignoresSafeArea(edges: .bottom)
    }
  }

  @ViewBuilder private var illustration: some View {
    if let image = WeekendImage.mascot {
      Image(uiImage: image).resizable().scaledToFit()
        .frame(height: 148)
        .overlay(alignment: .topLeading) {
          WeekendSun().frame(width: 36).rotationEffect(.degrees(-42)).offset(y: 7)
        }
        .overlay(alignment: .bottomTrailing) {
          WeekendPostmark(confirmed: !duplicate).frame(width: 90)
            .offset(x: 51, y: 11)
            .opacity(stamped || reduceMotion ? 1 : 0)
            .scaleEffect(stamped || reduceMotion ? 1 : 1.24)
            .onAppear {
              if !reduceMotion {
                withAnimation(.easeOut(duration: 0.19)) { stamped = true }
              }
            }
        }
        .accessibilityHidden(true)
    }
  }

  private var item: some View {
    VStack(alignment: .leading, spacing: 10) {
      if typeSize.isAccessibilitySize {
        description
        if duplicate { disclosure }
      } else {
        HStack(spacing: 14) {
          if let preview {
            Image(uiImage: preview).resizable().scaledToFill()
              .frame(width: duplicate ? 64 : 88, height: duplicate ? 64 : 88)
              .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
              .accessibilityHidden(true)
          } else {
            Image(systemName: link == nil ? "doc.text" : "link")
              .font(.title2).foregroundColor(WeekendPaper.clay)
              .frame(width: 58, height: 58)
              .background(WeekendPaper.edge.opacity(0.3)).cornerRadius(12)
              .accessibilityHidden(true)
          }
          description
          if duplicate { disclosure }
        }
      }
      if expanded, let link {
        Divider()
        Text(link).font(.footnote).textSelection(.enabled)
        Text("回到链记后可在收藏中查看原条目。")
          .font(.footnote).foregroundColor(WeekendPaper.muted)
      }
    }
    .padding(13)
    .background {
      RoundedRectangle(cornerRadius: 19, style: .continuous)
        .fill(WeekendPaper.stock)
        .shadow(color: WeekendPaper.ink.opacity(0.12), radius: 9, y: 5)
        .overlay {
          RoundedRectangle(cornerRadius: 19, style: .continuous)
            .stroke(WeekendPaper.edge.opacity(0.58), lineWidth: 0.75)
        }
    }
  }

  private var description: some View {
    VStack(alignment: .leading, spacing: 7) {
      Text(title).font(WeekendPaper.title(19)).lineLimit(typeSize.isAccessibilitySize ? nil : 3)
      Text(source).font(.subheadline).foregroundColor(WeekendPaper.muted)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }

  private var disclosure: some View {
    Button {
      withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) { expanded.toggle() }
    } label: {
      Text(expanded ? "收起" : "查看").frame(minWidth: 48, minHeight: 48)
    }.foregroundColor(WeekendPaper.clay)
  }
}

#if DEBUG
private struct ReceiptPreviews: PreviewProvider {
  static var previews: some View {
    Group {
      Receipt(heading: "已暂存", count: 1, title: "松灯小馆 · 河畔店", detail: "小红书")
      Receipt(heading: "暂存失败", detail: "未能保存分享内容，请重试。", failed: true)
    }
  }
}
#endif
