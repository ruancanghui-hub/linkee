import 'package:flutter/material.dart';
import 'package:lunar/lunar.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

/// 农历选日（1901–2049），返回对应公历 [DateTime]（仅年月日）。
Future<DateTime?> showLunarDatePickerDialog(
  BuildContext context, {
  required DateTime initialDate,
}) async {
  var y = initialDate.year.clamp(1901, 2049);
  var m = initialDate.month.clamp(1, 12);
  // Lunar months can be 29 or 30 days; use the actual day count for the
  // initially selected year/month so the default day is always valid.
  var maxDay = LunarYear.fromYear(y).getMonth(m)?.getDayCount() ?? 30;
  var d = initialDate.day.clamp(1, maxDay);

  /// Returns the number of days in the given lunar year/month (accounts for
  /// leap months via the signed month convention used by the lunar package).
  int maxDayFor(int year, int month) {
    return LunarYear.fromYear(year).getMonth(month)?.getDayCount() ?? 30;
  }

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
                        items: [
                          for (var i = 1901; i <= 2049; i++)
                            DropdownMenuItem(value: i, child: Text('$i')),
                        ],
                        onChanged: (v) => setSt(() {
                          y = v ?? y;
                          final newMax = maxDayFor(y, m);
                          if (d > newMax) d = newMax;
                          maxDay = newMax;
                        }),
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
                        items: [
                          for (var i = 1; i <= 12; i++)
                            DropdownMenuItem(value: i, child: Text('$i')),
                        ],
                        onChanged: (v) => setSt(() {
                          m = v ?? m;
                          final newMax = maxDayFor(y, m);
                          if (d > newMax) d = newMax;
                          maxDay = newMax;
                        }),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(l10n.lunarLabelDay),
                    Expanded(
                      child: DropdownButton<int>(
                        // Re-clamp in case maxDay shrunk due to year/month change.
                        value: d.clamp(1, maxDay),
                        items: [
                          for (var i = 1; i <= maxDay; i++)
                            DropdownMenuItem(value: i, child: Text('$i')),
                        ],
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
                Navigator.pop(
                  ctx,
                  DateTime(s.getYear(), s.getMonth(), s.getDay()),
                );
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
