import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/modules/legal/legal_consent_wrapper.dart';
import 'package:lianji/modules/splash/splash_page.dart';

Widget entry(VoidCallback ready) => MaterialApp(
  theme: letterTheme(),
  locale: const Locale('zh'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) =>
      LegalConsentWrapper(onReady: ready, child: child!),
  home: const LetterSplash(),
);

void main() {
  testWidgets(
    'legal documents open above consent and no content starts before acceptance',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var calls = 0;
      await t.pumpWidget(entry(() => calls++));
      await t.pumpAndSettle();
      expect(calls, 0);
      expect(find.byType(LetterSplash), findsNothing);
      final h = t.ensureSemantics();
      try {
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(t, meetsGuideline(textContrastGuideline));
      } finally {
        h.dispose();
      }
      for (final name in ['用户协议', '隐私政策']) {
        await t.tap(find.text('查看《$name》'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 550));
        expect(find.text(name), findsWidgets);
        expect(find.byIcon(Icons.close), findsOneWidget);
        await t.tap(find.byIcon(Icons.close));
        await t.pump();
        await t.pump(const Duration(milliseconds: 520));
        expect(calls, 0);
      }
      await t.tap(find.text('同意并继续'));
      await t.pumpAndSettle();
      expect(find.byType(LetterSplash), findsOneWidget);
      expect(calls, 1);
    },
  );
  testWidgets('remembered consent opens the weekend theme once', (t) async {
    SharedPreferences.setMockInitialValues({
      'prefs_legal_consent_accepted': true,
    });
    var calls = 0;
    await t.pumpWidget(entry(() => calls++));
    await t.pumpAndSettle();
    expect(find.text('这周末去哪儿？'), findsOneWidget);
    expect(find.text('同意并继续'), findsNothing);
    expect(calls, 1);
  });
}
