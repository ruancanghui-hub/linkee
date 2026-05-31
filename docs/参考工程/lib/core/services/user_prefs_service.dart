import 'package:shared_preferences/shared_preferences.dart';
import 'package:till365/core/prefs/widget_display_mode.dart';

/// 本地偏好：日期显示顺序、通知总开关（与需求文档第三节一致）
class UserPrefsService {
  static const _kDateOrder = 'prefs_date_display_order';
  static const _kNotifyMaster = 'prefs_notify_master';

  /// `en` / `zh`；未设置时由 UI 使用默认 [Locale('en')]。
  static const _kAppLocale = 'prefs_app_locale';
  static const _kLegalConsentAccepted = 'prefs_legal_consent_accepted';

  /// 今日聚合是否展示全部分类；`false` 时与首页当前分类筛选一致（筛选为「全部」时等同展示全部）。
  static const _kTodaySummaryShowAllBooks =
      'prefs_today_summary_show_all_books';
  static const _kWidgetDisplayMode = 'prefs_widget_display_mode';
  static const _kDailyDigestEnabled = 'prefs_daily_digest_enabled';

  /// 自午夜起的分钟数 0..1439，默认 9:00。
  static const _kDailyDigestMinuteOfDay = 'prefs_daily_digest_minute_of_day';
  static const _kWidgetShowNotes = 'prefs_widget_show_notes';

  /// `solar` 公历优先，`lunar` 农历优先
  static const String dateOrderSolarFirst = 'solar';
  static const String dateOrderLunarFirst = 'lunar';

  Future<String> getDateDisplayOrder() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kDateOrder) ?? dateOrderSolarFirst;
  }

  Future<void> setDateDisplayOrder(String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kDateOrder, v);
  }

  Future<bool> getNotifyMasterEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kNotifyMaster) ?? true;
  }

  Future<void> setNotifyMasterEnabled(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kNotifyMaster, v);
  }

  /// `en` 或 `zh`；`null` 表示未保存，应用层默认英文。
  Future<String?> getAppLocaleTag() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kAppLocale);
  }

  Future<void> setAppLocaleTag(String tag) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kAppLocale, tag);
  }

  /// 是否已同意《用户协议》与《隐私政策》；新安装默认为 `false`。
  Future<bool> getLegalConsentAccepted() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kLegalConsentAccepted) ?? false;
  }

  Future<void> setLegalConsentAccepted(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kLegalConsentAccepted, v);
  }

  /// 默认 `true`：今日页展示全部分类；`false` 时与首页分类筛选联动。
  Future<bool> getTodaySummaryShowAllBooks() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kTodaySummaryShowAllBooks) ?? true;
  }

  Future<void> setTodaySummaryShowAllBooks(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kTodaySummaryShowAllBooks, v);
  }

  Future<WidgetDisplayMode> getWidgetDisplayMode() async {
    final p = await SharedPreferences.getInstance();
    return parseWidgetDisplayMode(p.getString(_kWidgetDisplayMode));
  }

  Future<void> setWidgetDisplayMode(WidgetDisplayMode mode) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kWidgetDisplayMode, mode.storageValue);
  }

  Future<bool> getDailyDigestEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kDailyDigestEnabled) ?? false;
  }

  Future<void> setDailyDigestEnabled(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kDailyDigestEnabled, v);
  }

  Future<int> getDailyDigestMinuteOfDay() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getInt(_kDailyDigestMinuteOfDay);
    if (v == null || v < 0 || v > 1439) return 9 * 60;
    return v;
  }

  Future<void> setDailyDigestMinuteOfDay(int minutes) async {
    final clamped = minutes.clamp(0, 1439);
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kDailyDigestMinuteOfDay, clamped);
  }

  /// 预留：当前事件模型无「备注」字段，默认 `false`；小组件侧可读此开关以备后续。
  Future<bool> getWidgetShowNotes() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kWidgetShowNotes) ?? false;
  }

  Future<void> setWidgetShowNotes(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kWidgetShowNotes, v);
  }
}
