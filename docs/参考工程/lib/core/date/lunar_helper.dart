import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:lunar/lunar.dart';

/// 公历日转农历展示字符串（依赖 `lunar` 包）。
/// 中文界面用库默认「X年X月X日」；英文界面用数字月日避免整段仍为中文。
String lunarLabelForSolar(DateTime localDate) {
  final solar = Solar.fromDate(localDate);
  final lunar = solar.getLunar();
  if (AppLocaleHolder.value.languageCode == 'zh') {
    return lunar.toString();
  }
  final leap = lunar.getMonth() < 0;
  final month = lunar.getMonth().abs();
  final leapNote = leap ? ' (leap month)' : '';
  return 'Lunar ${lunar.getYear()}-$month-${lunar.getDay()}$leapNote';
}
