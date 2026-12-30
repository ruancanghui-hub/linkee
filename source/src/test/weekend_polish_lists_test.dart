import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/store.dart';

Future<void> _open(
  WidgetTester tester,
  Widget page, {
  bool reduced = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      home: page,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduced,
          padding: const EdgeInsets.only(top: 47, bottom: 34),
        ),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'candidate, draft and itinerary adapt to narrow large-text screens',
    (t) async {
      final store = WeekendStore.demo(all: true);
      final draft = newWeekendDraft(store, store.candidates);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      for (final page in [
        Scaffold(
          body: Paper(child: WeekendLists(store: store)),
        ),
        WeekendDraftPage(store: store, data: draft),
        WeekendDraftPage(store: store, data: newWeekendItinerary(store)),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            theme: letterTheme(),
            home: page,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: page.toString());
      }
    },
  );
  testWidgets('shortlist can resume today without discarding its local draft', (
    t,
  ) async {
    final store = WeekendStore.demo();
    var resumed = 0;
    await _open(
      t,
      Scaffold(
        body: Paper(
          child: WeekendLists(store: store, onToday: () => resumed++),
        ),
      ),
    );
    expect(find.text('今天还有 3 张卡片'), findsOneWidget);
    expect(find.text('想坐院子，饭后散步'), findsOneWidget);
    await t.tap(find.text('一键成单'));
    await t.pumpAndSettle();
    await t.tap(find.text('继续挑卡'));
    await t.pumpAndSettle();
    expect(resumed, 1);
    expect(store.current?.id, 'north');
    expect(store.drafts.single['ids'], ['river', 'courtyard']);
  });

  testWidgets(
    'lift shows destination after midpoint, cancel leaves order untouched',
    (t) async {
      final store = WeekendStore.demo(all: true);
      final draft = newWeekendDraft(store, store.candidates);
      store.drafts.add(draft);
      await _open(t, WeekendDraftPage(store: store, data: draft));
      final first = find.byTooltip('调整顺序和编辑松灯小馆 · 河畔店');
      final second = find.byTooltip('调整顺序和编辑巷口小院 · 南门店');
      final offset = t.getCenter(second) - t.getCenter(first);
      final drag = await t.startGesture(t.getCenter(first));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('松手放在'), findsNothing);
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpAndSettle();
      expect(find.text('松手放在第 1 位'), findsOneWidget);
      await drag.moveBy(offset * .35);
      await t.pumpAndSettle();
      expect(find.text('松手放在第 1 位'), findsOneWidget);
      await drag.moveBy(offset * .4);
      await t.pumpAndSettle();
      expect(find.text('松手放在第 2 位'), findsOneWidget);
      expect(draft['ids'].first, 'river');
      await drag.cancel();
      await t.pumpAndSettle();
      expect(find.textContaining('松手放在'), findsNothing);
      expect(draft['ids'], store.candidates.map((p) => p.id));
    },
  );

  for (final reduced in [true, false]) {
    testWidgets(
      'dessert advances itinerary independently, reduced motion $reduced',
      (t) async {
        final store = WeekendStore.demo(all: true);
        final dinner = newWeekendDraft(store, store.candidates);
        store.drafts.add(dinner);
        final draft = newWeekendItinerary(store);
        await _open(
          t,
          WeekendDraftPage(store: store, data: draft),
          reduced: reduced,
        );
        expect(find.text('周六小行程'), findsOneWidget);
        expect(find.text('已完成 3/5'), findsOneWidget);
        expect(find.text('19:30  甜点'), findsOneWidget);
        final progress = find.byType(LinearProgressIndicator);
        double fraction() => t.widget<LinearProgressIndicator>(progress).value!;
        expect(fraction(), .6);
        await t.tap(find.byTooltip('标为到访橘子餐室'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 80));
        expect(
          fraction(),
          reduced ? equals(.8) : allOf(greaterThan(.6), lessThan(.8)),
        );
        await t.pump(const Duration(milliseconds: 80));
        expect(fraction(), .8);
        expect(find.text('已完成 4/5'), findsOneWidget);
        expect(dinner['checked'], isEmpty);
        expect(store.clips, hasLength(8));
        expect(store.candidates, hasLength(5));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('取消到访橘子餐室'));
        await t.pumpAndSettle();
        expect(fraction(), .6);
        expect(newWeekendItinerary(store), same(draft));
      },
    );
  }

  testWidgets(
    'five rows clear pinned action at phone size and preserve labels',
    (t) async {
      final store = WeekendStore.demo(all: true);
      final draft = newWeekendDraft(store, store.candidates);
      await _open(t, WeekendDraftPage(store: store, data: draft));
      final last = find.byTooltip('调整顺序和编辑橘子餐室');
      expect(
        t.getBottomRight(last).dy,
        lessThan(t.getTopLeft(find.byType(LetterButton)).dy),
      );
      final handle = t.ensureSemantics();
      try {
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    },
  );
}
