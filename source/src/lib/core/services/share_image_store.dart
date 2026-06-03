import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// 将系统分享得到的临时图片复制到应用文档目录，避免路径失效。
class ShareImageStore {
  static const _subdir = 'fragment_covers';

  Future<String?> persistIfNeeded(String? sourcePath) async {
    final trimmed = sourcePath?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    final source = File(trimmed);
    if (!await source.exists()) return null;

    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_subdir');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final ext = _safeExt(trimmed);
    final dest = File('${dir.path}/${const Uuid().v4()}.$ext');
    await source.copy(dest.path);
    return dest.path;
  }

  String _safeExt(String path) {
    final dot = path.lastIndexOf('.');
    if (dot <= 0 || dot >= path.length - 1) return 'jpg';
    final ext = path.substring(dot + 1).toLowerCase();
    const allowed = {'jpg', 'jpeg', 'png', 'webp', 'heic'};
    if (allowed.contains(ext)) return ext;
    return 'jpg';
  }
}
