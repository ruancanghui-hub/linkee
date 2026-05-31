import 'package:till365/core/config/env_config.dart';
import 'package:till365/shared/utils/my_utils.dart';
import 'package:till365/shared/utils/sp_utils.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 事件仓库：已配置 Supabase 时读写云端；否则使用本地 [SharedPreferences]（演示模式可完整走通保存流程）。
class DayEventsRepository {
  static const _kLocalEvents = 'day_events_local_v1';

  /// 与 [localizeRepoLastError] 对应的稳定码（非用户可见文案）。
  static const errNotLoggedInList = 'REPO_ERR_NOT_LOGGED_IN_LIST';
  static const errNotLoggedInWrite = 'REPO_ERR_NOT_LOGGED_IN_WRITE';
  static const errNotLoggedIn = 'REPO_ERR_NOT_LOGGED_IN';
  static const errLocalDupId = 'REPO_ERR_LOCAL_DUP_ID';
  static const errLocalNotFound = 'REPO_ERR_LOCAL_NOT_FOUND';
  static const errDbSchema = 'REPO_ERR_DB_SCHEMA';

  /// 最近一次 insert/update 失败原因（便于 UI 提示）
  String? lastErrorMessage;

  Map<String, dynamic> _eventToMap(DayEvent e) {
    return {
      'id': e.id,
      'title': e.title,
      'date': e.date,
      'category': e.category,
      'type': e.type,
      if (e.color != null) 'color': e.color,
      'is_pinned': e.isPinned ?? false,
      if (e.backgroundImage != null) 'background_image': e.backgroundImage,
      if (e.reminderJson != null) 'reminder_json': e.reminderJson,
      'importance': e.importance,
    };
  }

  Future<List<Map<String, dynamic>>> _loadLocalMaps() async {
    await SpUtils.getInstance();
    final raw = SpUtils.getObjectList(_kLocalEvents);
    if (raw == null || raw.isEmpty) return [];
    return raw.map((m) => Map<String, dynamic>.from(m)).toList();
  }

  Future<void> _saveLocalMaps(List<Map<String, dynamic>> maps) async {
    await SpUtils.getInstance();
    await SpUtils.putObjectList(_kLocalEvents, maps);
  }

  Future<List<DayEvent>> _localList() async {
    try {
      final maps = await _loadLocalMaps();
      return maps.map((m) => DayEvent.fromJson(m)).toList();
    } catch (e, st) {
      MyUtils.log('DayEventsRepository._localList: $e $st');
      return [];
    }
  }

  Future<List<DayEvent>> list() async {
    lastErrorMessage = null;
    if (!EnvConfig.hasSupabaseConfig) {
      return _localList();
    }
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      lastErrorMessage = errNotLoggedInList;
      return [];
    }
    try {
      final rows =
          await Supabase.instance.client
                  .from('events')
                  .select()
                  .eq('user_id', uid)
                  .order('created_at', ascending: false)
              as List<dynamic>;
      return rows
          .map((e) => DayEvent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository.list: $e $st');
      return [];
    }
  }

  Future<DayEvent?> insert(DayEvent event) async {
    lastErrorMessage = null;
    if (!EnvConfig.hasSupabaseConfig) {
      return _localInsert(event);
    }
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      lastErrorMessage = errNotLoggedInWrite;
      return null;
    }
    try {
      final row = {...event.toInsertRow(), 'user_id': uid};
      final data = await Supabase.instance.client
          .from('events')
          .insert(row)
          .select()
          .single();
      return DayEvent.fromJson(Map<String, dynamic>.from(data as Map));
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository.insert: $e $st');
      return null;
    }
  }

  Future<DayEvent?> _localInsert(DayEvent event) async {
    try {
      final maps = await _loadLocalMaps();
      if (maps.any((m) => m['id'] == event.id)) {
        lastErrorMessage = errLocalDupId;
        return null;
      }
      maps.add(_eventToMap(event));
      await _saveLocalMaps(maps);
      return event;
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository._localInsert: $e $st');
      return null;
    }
  }

  Future<bool> delete(String id) async {
    lastErrorMessage = null;
    if (!EnvConfig.hasSupabaseConfig) {
      return _localDelete(id);
    }
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      lastErrorMessage = errNotLoggedIn;
      return false;
    }
    try {
      await Supabase.instance.client
          .from('events')
          .delete()
          .eq('id', id)
          .eq('user_id', uid);
      return true;
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository.delete: $e $st');
      return false;
    }
  }

  Future<bool> _localDelete(String id) async {
    try {
      final maps = await _loadLocalMaps();
      maps.removeWhere((m) => m['id'] == id);
      await _saveLocalMaps(maps);
      return true;
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository._localDelete: $e $st');
      return false;
    }
  }

  Future<DayEvent?> update(DayEvent event) async {
    lastErrorMessage = null;
    if (!EnvConfig.hasSupabaseConfig) {
      return _localUpdate(event);
    }
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      lastErrorMessage = errNotLoggedInWrite;
      return null;
    }
    try {
      final row = {...event.toUpdateRow()};
      final data = await Supabase.instance.client
          .from('events')
          .update(row)
          .eq('id', event.id)
          .eq('user_id', uid)
          .select()
          .single();
      return DayEvent.fromJson(Map<String, dynamic>.from(data as Map));
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository.update: $e $st');
      return null;
    }
  }

  Future<DayEvent?> _localUpdate(DayEvent event) async {
    try {
      final maps = await _loadLocalMaps();
      final i = maps.indexWhere((m) => m['id'] == event.id);
      if (i < 0) {
        lastErrorMessage = errLocalNotFound;
        return null;
      }
      maps[i] = _eventToMap(event);
      await _saveLocalMaps(maps);
      return event;
    } catch (e, st) {
      lastErrorMessage = _fmt(e);
      MyUtils.log('DayEventsRepository._localUpdate: $e $st');
      return null;
    }
  }

  String _fmt(Object e) {
    final s = e.toString();
    if (s.contains('reminder_json') ||
        s.contains('importance') ||
        s.contains('column')) {
      return errDbSchema;
    }
    return s.length > 200 ? '${s.substring(0, 200)}…' : s;
  }
}
