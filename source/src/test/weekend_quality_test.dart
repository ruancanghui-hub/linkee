import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/intake.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/library.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/publisher.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:lianji/features/weekend/today.dart';
import 'package:lianji/features/weekend/weekend.dart';
import 'package:lianji/modules/legal/legal_consent_gate.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/quality_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  defineQualityTests([
    for (final page in [
      '欢迎',
      '空库',
      '今天',
      '回流',
      '结束',
      '粘贴',
      '合并',
      '编辑',
      '清单',
      '草稿',
      '行程',
      '预览',
      '只读',
      '分享管理',
      '收藏',
      '设置',
    ])
      QualityScreen(page, (t) async {
        final s = WeekendStore.demo(all: !['今天', '回流', '合并'].contains(page));
        final d = newWeekendDraft(s, s.candidates);
        if (page == '行程') d['route'] = true;
        s.drafts.add(d);
        final item = <String, dynamic>{
          'id': 'v1',
          'draftId': d['id'],
          'revoked': false,
          'snapshot': WeekendReader.example().snapshot,
          'expires': s.now.add(const Duration(days: 7)).toIso8601String(),
          'url': 'https://example.com/s/1',
          'key': 'test',
        };
        if (page == '分享管理') s.versions.add(item);
        final Widget screen = switch (page) {
          '欢迎' => LegalConsentGate(onAgreed: () {}),
          '空库' => WeekendShell(store: WeekendStore()),
          '草稿' || '行程' => WeekendDraftPage(store: s, data: d),
          '预览' => WeekendPreview(store: s, data: d),
          '只读' => WeekendReader.example(),
          '设置' => WeekendSettings(store: s),
          '分享管理' => WeekendVersion(
            store: s,
            publisher: WeekendPublisher(),
            data: item,
          ),
          _ => WeekendShell(
            store: s,
            initialTab: page == '清单'
                ? 1
                : page == '收藏'
                ? 2
                : 0,
          ),
        };
        await t.pumpWidget(
          MaterialApp(
            theme: letterTheme(),
            home: screen,
            locale: const Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await t.pumpAndSettle();
        final ctx = t.element(find.byWidget(screen));
        if (page == '回流') showReturnSheet(ctx, s, s.current!);
        if (page == '粘贴') pasteLinks(ctx, s);
        if (page == '编辑') managePlace(ctx, s, s.candidates.first);
        if (page == '合并') {
          final c = s.ingest(
            title: s.current!.name,
            url: 'https://www.dianping.com/shop/A1',
          );
          reviewMerge(ctx, s, s.current!, [s.owner(c)!]);
        }
        await t.pumpAndSettle();
      }),
  ]);
}
