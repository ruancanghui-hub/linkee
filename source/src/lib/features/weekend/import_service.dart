import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:html/parser.dart' show parse;
import 'package:path_provider/path_provider.dart';
import 'package:synchronized/synchronized.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import '../../infra/repositories/impl/hive_fragment_repository.dart';
import '../../infra/storage/hive_constants.dart';
import 'native_bridge.dart';
import 'store.dart';

const _oldSamples = {
  'https://www.bilibili.com/video/BVdemo1',
  'https://www.xiaohongshu.com/explore/demo2',
  'https://www.xiachufang.com/recipe/demo3',
};

Future<List<Fragment>> _legacy() async {
  if (!Hive.isBoxOpen(HiveBoxNames.fragments)) return [];
  return HiveFragmentRepository().getAll();
}

/// A native receipt or a legacy ID is remembered even after its clip is purged.
/// A fresh, explicit share of the same URL has its own receipt.
class WeekendImports {
  WeekendImports(
    this.store, {
    this.readLegacy = _legacy,
    this.pending = WeekendNative.pending,
    this.ack = WeekendNative.ack,
    this.readPublic,
  });

  final WeekendStore store;
  final Future<List<Fragment>> Function() readLegacy;
  final Future<List<Map<String, String>>> Function() pending;
  final Future<void> Function(String) ack;
  final Future<Uint8List> Function(Uri, {required bool image})? readPublic;
  // A store listener may call sync while refresh is still acknowledging receipts.
  // Serializing both avoids counting unlinked images twice in the widget snapshot.
  final _native = Lock();
  // Durable local receipts awaiting native acknowledgment. A widget sync can
  // finish an interrupted batch atomically without counting text/photos twice.
  final _unconfirmed = <String>{};
  final _attempted = <(String, String)>{};
  bool _disposed = false;
  int _generation = 0;
  HttpClient? _active;
  Clip? duplicate;

  Future<int> refresh() => _native.synchronized(() async {
    duplicate = null;
    if (_disposed || store.demoMode) return 0;
    final legacy = await readLegacy();
    final batch = await pending();
    if (_disposed) return 0;
    final seen = store.importedIds.toSet();
    final before = store.clips.length;
    for (final item in legacy.reversed) {
      final key = 'legacy:${item.id}';
      if (_oldSamples.contains(item.url) || !seen.add(key)) continue;
      store.importedIds.add(key);
      if (store.byUrl(item.url) != null) continue;
      final clip = store.ingest(
        id: key,
        url: item.url,
        title: item.title,
        legacy: true,
        created: item.createdAt,
        note: item.note ?? '',
        image: item.localCoverPath ?? '',
      );
      clip.opened = item.openCount;
      if (item.learnStatus != LearnStatus.unlearned) clip.state = 'archive';
    }

    for (final row in batch) {
      final id = row['id']!;
      if (!seen.add(id)) continue;
      store.importedIds.add(id);
      final url = row['url'] ?? '';
      final existing = store.byUrl(url);
      if (existing != null || row['duplicate'] == 'true') {
        duplicate = existing;
        continue;
      }
      final title = row['title'] ?? '';
      final text = row['text'] ?? '';
      final companion = url.isEmpty ? '' : text.replaceAll(url, '').trim();
      store.ingest(
        id: id,
        url: url,
        image: row['imagePath'] ?? '',
        title: isSafeName(title) ? title : companion,
        note: [
          if (!isSafeName(title) && title.isNotEmpty && title != url) title,
          if (text.isNotEmpty && text != url) text,
        ].join('\n'),
        created: DateTime.tryParse(row['createdAt'] ?? '')?.toLocal(),
      );
    }
    final added = store.clips.length - before;
    // Deal once, after the entire batch. Never acknowledge a failed local write.
    store.deal();
    await store.save();
    _unconfirmed.addAll(batch.map((row) => row['id']!));
    for (final row in batch) {
      await ack(row['id']!);
      _unconfirmed.remove(row['id']);
    }
    return added;
  });

  Future<void> sync() => _native.synchronized(() async {
    if (_disposed || store.demoMode) return;
    final cover = store.showCover ? store.current?.image ?? '' : '';
    // Both shared photos and downloaded OG previews are already local files.
    // The native bridge resamples them before writing its private widget snapshot.
    try {
      await WeekendNative.sync(
        pending: store.pending,
        remaining: store.queue.length,
        total: store.total,
        candidates: store.candidates.length,
        urls: store.clips.map((c) => c.url),
        confirmedIDs: _unconfirmed,
        showCover: store.showCover,
        coverPath: cover.startsWith('/') ? cover : null,
      );
      _unconfirmed.clear();
    } on PlatformException {
      // Widget refresh is best effort. The next lifecycle refresh retries it.
    } on MissingPluginException {
      // The same collection is usable without the iOS extension.
    }
  });

  bool get _enabled => !_disposed && !store.demoMode && store.enrich;

  void enrichPending() {
    if (!_enabled) {
      _generation++;
      _active?.close(force: true);
      _attempted.clear();
      return;
    }
    final generation = _generation;
    for (final clip in store.clips) {
      if (!clip.pending || clip.legacy || clip.url.isEmpty) continue;
      if (clip.image.isNotEmpty && (clip.edited || clip.title != clip.source)) {
        continue;
      }
      final key = (clip.id, clip.url);
      if (_attempted.add(key)) {
        unawaited(
          _enrichment.synchronized(() => _enrich(clip, key.$2, generation)),
        );
      }
    }
  }

  final _enrichment = Lock();

  Future<void> _enrich(Clip clip, String url, int generation) async {
    bool current() =>
        _enabled &&
        generation == _generation &&
        clip.pending &&
        clip.url == url &&
        identical(store.clip(clip.id), clip);
    final page = Uri.tryParse(url);
    if (!current() || page == null || !_public(page)) return;
    final oldTitle = clip.title;
    final fetch = readPublic ?? _download;
    File? cached;
    try {
      final data = await fetch(page, image: false);
      if (!current()) return;
      final html = parse(utf8.decode(data, allowMalformed: true));
      String meta(String name) =>
          html
              .querySelector('meta[property="og:$name"]')
              ?.attributes['content']
              ?.trim() ??
          '';
      final title = meta('title');
      final image = meta('image');
      if (image.isNotEmpty && clip.image.isEmpty) {
        try {
          final uri = page.resolve(image);
          if (_public(uri)) {
            final bytes = await fetch(uri, image: true);
            if (!current()) return;
            final dir = await getApplicationSupportDirectory();
            final file = File('${dir.path}/weekend-${const Uuid().v4()}.img');
            cached = file;
            await file.writeAsBytes(bytes, flush: true);
          }
        } catch (_) {
          await _discard(cached);
          cached = null;
        }
      }
      if (!current()) return;
      final place = store.owner(clip);
      var changed = false;
      if (!clip.edited &&
          clip.title == oldTitle &&
          oldTitle == clip.source &&
          isSafeName(title)) {
        clip.title = title;
        if (place != null &&
            place.name == oldTitle &&
            place.clipIds.length == 1) {
          place.name = title;
        }
        changed = true;
      }
      if (cached != null && clip.image.isEmpty) {
        clip.image = cached.path;
        if (place != null && place.image.isEmpty) place.image = cached.path;
        changed = true;
      }
      if (changed) await store.save();
      if (clip.image == cached?.path) cached = null;
    } catch (_) {
      // Network failures never invalidate the original or its source fallback.
    } finally {
      await _discard(cached);
    }
  }

  Future<void> _discard(File? file) async {
    try {
      await file?.delete();
    } on FileSystemException {
      /* Already removed. */
    }
  }

  static bool _public(Uri uri) =>
      uri.scheme == 'https' &&
      uri.port == 443 &&
      uri.userInfo.isEmpty &&
      uri.host.contains('.') &&
      !uri.host.endsWith('.local') &&
      InternetAddress.tryParse(uri.host) == null &&
      !RegExp(
        r'(?:^|&)(?:token|password|access_token|secret|key)=',
        caseSensitive: false,
      ).hasMatch(uri.query);

  /// No cookies, credentials, referer, redirects or server-side metadata proxy.
  /// Pin the socket to the validated DNS answer to avoid reaching LAN addresses.
  Future<Uint8List> _download(Uri uri, {required bool image}) async {
    final client = HttpClient()..findProxy = (_) => 'DIRECT';
    _active = client;
    client.connectionFactory = (url, _, _) async {
      final addresses = await InternetAddress.lookup(url.host);
      final address = addresses.firstWhere((a) {
        if (a.isLoopback || a.isLinkLocal || a.isMulticast) return false;
        final b = a.rawAddress;
        if (b.length == 16) return (b.first & 0xe0) == 0x20;
        return ![0, 10, 127].contains(b.first) &&
            b.first < 224 &&
            !(b.first == 192 && b[1] == 168) &&
            !(b.first == 172 && b[1] >= 16 && b[1] <= 31) &&
            !(b.first == 100 && b[1] >= 64 && b[1] <= 127);
      });
      if (!_enabled) throw const SocketException('cancelled');
      return Socket.startConnect(address, url.port);
    };
    Future<Uint8List> read() async {
      final request = await client.getUrl(uri);
      request.followRedirects = false;
      final response = await request.close();
      final type = response.headers.contentType?.mimeType ?? '';
      if (response.statusCode != 200 ||
          !(image
              ? const {'image/png', 'image/jpeg', 'image/webp'}.contains(type)
              : type == 'text/html')) {
        throw const FormatException();
      }
      final bytes = BytesBuilder(copy: false);
      const maxHead = 256 * 1024;
      await for (final chunk in response) {
        bytes.add(chunk);
        if (!image && bytes.length >= maxHead) break;
        if (bytes.length > 4 * 1024 * 1024) throw const FormatException();
      }
      return bytes.takeBytes();
    }

    try {
      return await read().timeout(const Duration(seconds: 5));
    } finally {
      client.close(force: true);
      _active = null;
    }
  }

  void dispose() {
    _disposed = true;
    _active?.close(force: true);
  }
}
