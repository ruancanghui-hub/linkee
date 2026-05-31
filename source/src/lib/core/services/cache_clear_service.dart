import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

/// 可清理缓存统计（不含 Hive 业务数据）
class CacheStats {
  const CacheStats({
    required this.imageCacheBytes,
    required this.tempBytes,
    required this.appCacheBytes,
  });

  final int imageCacheBytes;
  final int tempBytes;
  final int appCacheBytes;

  int get totalBytes => imageCacheBytes + tempBytes + appCacheBytes;

  bool get isEmpty => totalBytes <= 0;
}

/// 清理结果
class CacheClearResult {
  const CacheClearResult({
    required this.freedBytes,
    required this.imageCleared,
    required this.tempFilesDeleted,
    required this.appCacheFilesDeleted,
  });

  final int freedBytes;
  final bool imageCleared;
  final int tempFilesDeleted;
  final int appCacheFilesDeleted;

  bool get success => freedBytes > 0 || imageCleared;
}

/// 链记可清理缓存（图片内存/磁盘临时文件，不触碰 Hive 收藏数据）
class CacheClearService {
  /// 统计当前可清理体积
  Future<CacheStats> estimate() async {
    final imageBytes = PaintingBinding.instance.imageCache.currentSizeBytes;
    final tempBytes = await _dirSize(await _safeTempDir());
    final appCacheBytes = await _dirSize(await _safeAppCacheDir());
    return CacheStats(
      imageCacheBytes: imageBytes,
      tempBytes: tempBytes,
      appCacheBytes: appCacheBytes,
    );
  }

  /// 执行清理
  Future<CacheClearResult> clear() async {
    var freed = 0;
    var imageCleared = false;
    var tempDeleted = 0;
    var appDeleted = 0;

    final imageBefore = PaintingBinding.instance.imageCache.currentSizeBytes;
    final cache = PaintingBinding.instance.imageCache;
    cache.clear();
    cache.clearLiveImages();
    imageCleared = true;
    freed += imageBefore;

    final tempDir = await _safeTempDir();
    if (tempDir != null) {
      tempDeleted = await _clearDirectory(tempDir);
      freed += tempDeleted;
    }

    final appCacheDir = await _safeAppCacheDir();
    if (appCacheDir != null) {
      appDeleted = await _clearDirectory(appCacheDir);
      freed += appDeleted;
    }

    return CacheClearResult(
      freedBytes: freed,
      imageCleared: imageCleared,
      tempFilesDeleted: tempDeleted,
      appCacheFilesDeleted: appDeleted,
    );
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<Directory?> _safeTempDir() async {
    try {
      return await getTemporaryDirectory();
    } catch (_) {
      return null;
    }
  }

  Future<Directory?> _safeAppCacheDir() async {
    try {
      return await getApplicationCacheDirectory();
    } catch (_) {
      return null;
    }
  }

  Future<int> _dirSize(Directory? dir) async {
    if (dir == null || !await dir.exists()) return 0;
    var total = 0;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return total;
  }

  /// 删除目录下文件与子目录内容，保留根目录
  Future<int> _clearDirectory(Directory dir) async {
    if (!await dir.exists()) return 0;
    var freed = 0;
    try {
      await for (final entity in dir.list(followLinks: false)) {
        try {
          if (entity is File) {
            freed += await entity.length();
            await entity.delete();
          } else if (entity is Directory) {
            freed += await _dirSize(entity);
            await entity.delete(recursive: true);
          }
        } catch (_) {}
      }
    } catch (_) {}
    return freed;
  }
}
