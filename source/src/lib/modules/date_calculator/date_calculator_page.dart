import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:lianji/core/locale/app_locale_holder.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/shared/ui/fd_nav_bar_back.dart';
import 'package:lianji/core/date/lunar_helper.dart';
import 'package:lianji/widgets/lunar_date_picker_dialog.dart';

/// 日期计算（需求文档 2.2.2）：间隔/推算均支持公历或农历选日，结果区展示公历+农历。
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

  int _intervalDays() {
    final x = DateTime(_a.year, _a.month, _a.day);
    final y = DateTime(_b.year, _b.month, _b.day);
    var d = y.difference(x).inDays.abs();
    if (_includeEnds) d += 1;
    return d;
  }

  DateTime _shifted() {
    final n = int.tryParse(_nCtrl.text) ?? 0;
    final base = DateTime(_base.year, _base.month, _base.day);
    return _forward
        ? base.add(Duration(days: n))
        : base.subtract(Duration(days: n));
  }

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
              children: [
                _intervalTab(td, l10n),
                _shiftTab(td, l10n),
              ],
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
                style: TextStyle(
                  color: td.textColorPlaceholder,
                  fontSize: 13,
                ),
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
                style: TextStyle(
                  color: td.textColorPlaceholder,
                  fontSize: 13,
                ),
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
            setState(() => _shiftResult = _shifted());
          },
        ),
        if (_shiftResult != null) ...[
          const SizedBox(height: 20),
          Builder(
            builder: (context) {
              final r = _shiftResult!;
              final lunar = lunarLabelForSolar(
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
                    l10n.dateCalcGregorianLine(
                      DateFormat(
                        'yyyy-MM-dd EEEE',
                        AppLocaleHolder.intlDateFormatLocale,
                      ).format(r),
                    ),
                    style: TextStyle(color: td.textColorPrimary),
                  ),
                  Text(
                    l10n.dateCalcLunarLine(lunar),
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
