import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:till365/core/date/lunar_helper.dart';
import 'package:till365/widgets/lunar_date_picker_dialog.dart';

/// 日期计算（需求文档 2.2.2）：间隔/推算均支持公历或农历选日，结果区展示公历+农历。

/// 计算两个日期之间的天数。
/// [includeEnds] 为 true 时将首日也计入（结果包含起始日和结束日）。
int dateIntervalDays(DateTime a, DateTime b, {bool includeEnds = true}) {
  final x = DateTime(a.year, a.month, a.day);
  final y = DateTime(b.year, b.month, b.day);
  var d = y.difference(x).inDays.abs();
  if (includeEnds) d += 1;
  return d;
}

/// 将 [base] 日期偏移 [days] 天，正数向后、负数向前。
/// 输入无效时返回 null。
///
/// [forward] 为 true 时向后（加），false 时向前（减）。
/// 注意：当用户输入负数但选择向前模式时，实际结果仍为减；
/// 本函数通过取绝对值确保 forward=false 时始终向前偏移。
DateTime? dateTryShift(DateTime base, String daysStr, {required bool forward}) {
  final trimmed = daysStr.trim();
  if (trimmed.isEmpty) return null;
  final n = int.tryParse(trimmed);
  if (n == null) return null;
  final d = DateTime(base.year, base.month, base.day);
  if (forward) {
    return d.add(Duration(days: n));
  } else {
    // forward=false 时取绝对值，确保始终向前偏移。
    // 这样即使用户输入负数（如 "-7"），结果也是 base - 7 天。
    return d.subtract(Duration(days: n.abs()));
  }
}
class DateCalculatorPage extends StatefulWidget {
  const DateCalculatorPage({super.key});

  @override
  State<DateCalculatorPage> createState() => _DateCalculatorPageState();
}

class _DateCalculatorPageState extends State<DateCalculatorPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  DateTime _a = DateTime.now();
  DateTime _b = DateTime.now();
  bool _lunarA = false;
  bool _lunarB = false;
  bool _includeEnds = true;
  int? _intervalResult;

  DateTime _base = DateTime.now();
  bool _lunarBase = false;
  final _nCtrl = TextEditingController(text: '7');
  bool _forward = true;
  DateTime? _shiftResult;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _nCtrl.dispose();
    super.dispose();
  }

  int _intervalDays() => dateIntervalDays(_a, _b, includeEnds: _includeEnds);

  DateTime? _tryShift() => dateTryShift(_base, _nCtrl.text, forward: _forward);

  Future<void> _pickDate(bool isA) async {
    final cur = isA ? _a : _b;
    final useLunar = isA ? _lunarA : _lunarB;
    DateTime? next;
    if (useLunar) {
      next = await showLunarDatePickerDialog(context, initialDate: cur);
    } else {
      next = await showDatePicker(
        context: context,
        initialDate: cur,
        firstDate: DateTime(1),
        lastDate: DateTime(9999),
      );
    }
    if (next == null) return;
    final picked = next;
    setState(() {
      if (isA) {
        _a = picked;
      } else {
        _b = picked;
      }
    });
  }

  Future<void> _pickBase() async {
    DateTime? next;
    if (_lunarBase) {
      next = await showLunarDatePickerDialog(context, initialDate: _base);
    } else {
      next = await showDatePicker(
        context: context,
        initialDate: _base,
        firstDate: DateTime(1),
        lastDate: DateTime(9999),
      );
    }
    if (next == null) return;
    final picked = next;
    setState(() => _base = picked);
  }

  @override
  Widget build(BuildContext context) {
    final td = TDTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: td.bgColorPage,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TDNavBar(
            useDefaultBack: false,
            leftBarItems: fdNavBarBackItems(context),
            title: l10n.dateCalcTitle,
            titleColor: td.textColorPrimary,
            backgroundColor: td.bgColorPage,
          ),
          Material(
            color: td.bgColorPage,
            child: TabBar(
              controller: _tabs,
              labelColor: td.brandNormalColor,
              unselectedLabelColor: td.textColorPlaceholder,
              indicatorColor: td.brandNormalColor,
              tabs: [
                Tab(text: l10n.dateCalcTabInterval),
                Tab(text: l10n.dateCalcTabShift),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_intervalTab(td, l10n), _shiftTab(td, l10n)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _intervalTab(TDThemeData td, AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TDCell(
          title: l10n.dateCalcStartLunarPicker,
          arrow: false,
          noteWidget: TDSwitch(
            isOn: _lunarA,
            onChanged: (v) {
              setState(() => _lunarA = v);
              return true;
            },
          ),
        ),
        TDCell(
          title: l10n.dateCalcStart,
          description: DateFormat('yyyy-MM-dd').format(_a),
          arrow: true,
          onClick: (_) => _pickDate(true),
        ),
        TDCell(
          title: l10n.dateCalcEndLunarPicker,
          arrow: false,
          noteWidget: TDSwitch(
            isOn: _lunarB,
            onChanged: (v) {
              setState(() => _lunarB = v);
              return true;
            },
          ),
        ),
        TDCell(
          title: l10n.dateCalcEnd,
          description: DateFormat('yyyy-MM-dd').format(_b),
          arrow: true,
          onClick: (_) => _pickDate(false),
        ),
        TDCell(
          title: l10n.dateCalcInclusive,
          arrow: false,
          noteWidget: TDSwitch(
            isOn: _includeEnds,
            onChanged: (v) {
              setState(() => _includeEnds = v);
              return true;
            },
          ),
        ),
        const SizedBox(height: 16),
        TDButton(
          text: l10n.dateCalcCompute,
          type: TDButtonType.fill,
          theme: TDButtonTheme.primary,
          isBlock: true,
          onTap: () {
            setState(() => _intervalResult = _intervalDays());
          },
        ),
        if (_intervalResult != null) ...[
          const SizedBox(height: 20),
          _resultCard(
            td,
            children: [
              Text(
                l10n.dateCalcIntervalDays(_intervalResult!),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: td.textColorPrimary,
                ),
              ),
              TDDivider(margin: const EdgeInsets.symmetric(vertical: 12)),
              Text(
                l10n.dateCalcStartLine(
                  DateFormat(
                    'yyyy-MM-dd EEEE',
                    AppLocaleHolder.intlDateFormatLocale,
                  ).format(_a),
                ),
                style: TextStyle(color: td.textColorPrimary),
              ),
              Text(
                l10n.dateCalcLunarLine(
                  lunarLabelForSolar(DateTime(_a.year, _a.month, _a.day)),
                ),
                style: TextStyle(color: td.textColorPlaceholder, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.dateCalcEndLine(
                  DateFormat(
                    'yyyy-MM-dd EEEE',
                    AppLocaleHolder.intlDateFormatLocale,
                  ).format(_b),
                ),
                style: TextStyle(color: td.textColorPrimary),
              ),
              Text(
                l10n.dateCalcLunarLine(
                  lunarLabelForSolar(DateTime(_b.year, _b.month, _b.day)),
                ),
                style: TextStyle(color: td.textColorPlaceholder, fontSize: 13),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _shiftTab(TDThemeData td, AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TDCell(
          title: l10n.dateCalcBaseLunarPicker,
          arrow: false,
          noteWidget: TDSwitch(
            isOn: _lunarBase,
            onChanged: (v) {
              setState(() => _lunarBase = v);
              return true;
            },
          ),
        ),
        TDCell(
          title: l10n.dateCalcBase,
          description: DateFormat('yyyy-MM-dd').format(_base),
          arrow: true,
          onClick: (_) => _pickBase(),
        ),
        const SizedBox(height: 8),
        TDInput(
          type: TDInputType.normal,
          controller: _nCtrl,
          leftLabel: l10n.dateCalcDaysLabel,
          hintText: l10n.dateCalcDaysHint,
          inputType: TextInputType.number,
          additionInfo: '',
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(l10n.dateCalcBefore)),
            ButtonSegment(value: true, label: Text(l10n.dateCalcAfter)),
          ],
          selected: {_forward},
          onSelectionChanged: (s) => setState(() => _forward = s.first),
        ),
        const SizedBox(height: 16),
        TDButton(
          text: l10n.dateCalcCompute,
          type: TDButtonType.fill,
          theme: TDButtonTheme.primary,
          isBlock: true,
          onTap: () {
            final r = _tryShift();
            if (r == null) {
              TDToast.showText(l10n.dateCalcInvalidDays, context: context);
              return;
            }
            setState(() => _shiftResult = r);
          },
        ),
        if (_shiftResult != null) ...[
          const SizedBox(height: 20),
          Builder(
            builder: (context) {
              final r = _shiftResult!;
              final baseLunar = lunarLabelForSolar(
                DateTime(_base.year, _base.month, _base.day),
              );
              final resultLunar = lunarLabelForSolar(
                DateTime(r.year, r.month, r.day),
              );
              return _resultCard(
                td,
                children: [
                  Text(
                    l10n.dateCalcResult,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: td.textColorPrimary,
                    ),
                  ),
                  TDDivider(margin: const EdgeInsets.symmetric(vertical: 12)),
                  Text(
                    l10n.dateCalcBaseLine(
                      DateFormat(
                        'yyyy-MM-dd EEEE',
                        AppLocaleHolder.intlDateFormatLocale,
                      ).format(_base),
                    ),
                    style: TextStyle(color: td.textColorPrimary),
                  ),
                  Text(
                    l10n.dateCalcLunarLine(baseLunar),
                    style: TextStyle(
                      color: td.textColorPlaceholder,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.dateCalcGregorianLine(
                      DateFormat(
                        'yyyy-MM-dd EEEE',
                        AppLocaleHolder.intlDateFormatLocale,
                      ).format(r),
                    ),
                    style: TextStyle(color: td.textColorPrimary),
                  ),
                  Text(
                    l10n.dateCalcLunarLine(resultLunar),
                    style: TextStyle(
                      color: td.textColorPlaceholder,
                      fontSize: 13,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _resultCard(TDThemeData td, {required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: td.bgColorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}
