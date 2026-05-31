import 'package:flutter/material.dart';
import 'package:lunar/lunar.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';

/// 农历选日（1901–2049），返回对应公历 [DateTime]（仅年月日）。
Future<DateTime?> showLunarDatePickerDialog(
  BuildContext context, {
  required DateTime initialDate,
}) async {
  var y = initialDate.year.clamp(1901, 2049);
  var m = initialDate.month.clamp(1, 12);
  var d = initialDate.day.clamp(1, 30);

  return showDialog<DateTime>(
    context: context,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      return AlertDialog(
        title: Text(l10n.lunarPickerTitle),
        content: StatefulBuilder(
          builder: (context, setSt) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(l10n.lunarLabelYear),
                    Expanded(
                      child: DropdownButton<int>(
                        value: y,
                        items: [for (var i = 1901; i <= 2049; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                        onChanged: (v) => setSt(() => y = v ?? y),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(l10n.lunarLabelMonth),
                    Expanded(
                      child: DropdownButton<int>(
                        value: m,
                        items: [for (var i = 1; i <= 12; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                        onChanged: (v) => setSt(() => m = v ?? m),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(l10n.lunarLabelDay),
                    Expanded(
                      child: DropdownButton<int>(
                        value: d.clamp(1, 30),
                        items: [for (var i = 1; i <= 30; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                        onChanged: (v) => setSt(() => d = v ?? d),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              try {
                final lunar = Lunar.fromYmd(y, m, d);
                final s = lunar.getSolar();
                Navigator.pop(ctx, DateTime(s.getYear(), s.getMonth(), s.getDay()));
              } catch (err) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.lunarInvalidDay('$err'))),
                );
              }
            },
            child: Text(l10n.commonOk),
          ),
        ],
      );
    },
  );
}
