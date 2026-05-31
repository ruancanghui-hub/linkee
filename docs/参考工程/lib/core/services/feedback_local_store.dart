import 'dart:convert';

import 'package:till365/shared/utils/sp_utils.dart';

/// 本地持久化的用户反馈记录（无后端时）
class FeedbackLocalStore {
  static const _key = 'feedback_submissions_v1';

  static Future<void> ensureReady() => SpUtils.getInstance();

  static Future<void> append({
    required String id,
    required String category,
    required String content,
    required DateTime createdAt,
  }) async {
    await ensureReady();
    final list = await loadAll();
    list.add({
      'id': id,
      'category': category,
      'content': content,
      'createdAt': createdAt.toUtc().toIso8601String(),
    });
    await SpUtils.putString(_key, jsonEncode(list));
  }

  static Future<List<Map<String, dynamic>>> loadAll() async {
    await ensureReady();
    final raw = SpUtils.getString(_key, defValue: '');
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }
}
