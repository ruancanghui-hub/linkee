import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/store.dart';

void main() {
  late DateTime now;
  late WeekendStore s;
  setUp(() {
    now = DateTime(2026, 7, 24, 12);
    s = WeekendStore(clock: () => now);
  });

  Clip add(int n, {String? title}) => s.ingest(
    id: 'A$n',
    url: 'https://example.org/p?id=$n#post',
    title: title ?? '店铺$n',
    created: now.add(Duration(seconds: n)),
  );
  WeekendStore restart() =>
      WeekendStore.restore(jsonEncode(s.snapshot()), clock: () => now);

  test('F05 原链只存一次，不合并短链、参数、片段和无网址材料', () {
    final a = add(1);
    expect(s.ingest(url: a.url, title: '替换'), same(a));
    expect(a.title, '店铺1');
    for (final url in [
      'https://example.org/p?id=1',
      'https://example.org/p?id=1#other',
      'https://t.example/a',
      'https://t.example/b',
      '',
      '',
    ]) {
      s.ingest(url: url);
    }
    expect(s.pending, 7);
    expect(s.byUrl(''), isNull);
    expect(restart().pending, 7);
  });

  test('F07 目的地和最早旧藏各保留一位，顺序跨重启固定，当天不补抽', () async {
    final old = add(0, title: '早期教程');
    final first = add(1);
    add(2);
    add(3);
    add(4);
    s.deal();
    expect(s.total, 3);
    expect(s.queue.take(2), [s.owner(first)!.id, s.owner(old)!.id]);
    final prior = [...s.queue];
    await s.defer();
    expect(s.resolved, isEmpty);
    s = restart()..deal();
    expect(s.queue, [...prior.skip(1), prior.first]);
    await s.decide(s.current!, Destination.archive, read: true);
    expect(s.clip(old.id)!.read, isTrue);
    add(5);
    s.deal();
    expect(s.total, 3);
    expect(s.queue, hasLength(2));
    now = now.add(const Duration(days: 1));
    s.deal();
    expect(s.canUndo, isFalse);
    expect(s.total, 3);
    expect(s.resolved, isEmpty);
    expect(s.queue, isNot(contains(s.owner(old)!.id)));
  });

  test('F08 误丢后重启撤销，恢复原位，不改已留候选或外发快照', () async {
    s = WeekendStore.demo();
    s.versions.add({
      'key': 'private',
      'snapshot': {'title': 'W1'},
    });
    await s.decide(s.current!, Destination.weekend);
    await s.decide(s.current!, Destination.trash);
    expect(s.clip('A8')!.trash, isTrue);
    expect(s.resolved, hasLength(2));
    s = restart();
    await s.undo();
    expect(s.resolved, ['north']);
    expect(s.queue, ['noodles', 'tart']);
    expect(s.clip('A8')!.pending, isTrue);
    expect(s.candidates.map((p) => p.id), ['river', 'courtyard', 'north']);
    expect(s.versions.single['snapshot']['title'], 'W1');
  });

  test('F09 F10 F11 已打开与已读独立，撤销收工后恢复，新增不重开', () async {
    s.deal();
    expect(s.finished, isFalse);
    final c = add(1)..opened = 1;
    s.deal();
    await s.defer();
    expect(c.read, isFalse);
    await s.decide(s.current!, Destination.archive, read: true);
    expect(s.streak, 1);
    await s.undo();
    expect(c.read, isFalse);
    expect(c.opened, 1);
    expect(s.streak, 0);
    await s.decide(s.current!, Destination.trash);
    add(2);
    s.deal();
    expect(s.finished, isTrue);
    expect(s.pending, 1);
    now = DateTime(2026, 7, 25);
    s.deal();
    await s.decide(s.current!, Destination.weekend);
    expect(s.streak, 2);
    now = DateTime(2026, 7, 27);
    s.deal();
    expect(s.streak, 0);
    expect(s.finished, isFalse);
  });

  test('F13 已有候选补两条，撤销保留最初原件与候选', () async {
    final original = add(1);
    s.deal();
    await s.decide(s.current!, Destination.weekend);
    now = now.add(const Duration(days: 1));
    final b = add(4), c = add(6);
    s.deal();
    await s.combine(s.candidates.single, [s.owner(b)!, s.owner(c)!]);
    expect(s.candidates.single.clipIds, ['A1', 'A4', 'A6']);
    expect(s.pending, 0);
    expect(s.finished, isTrue);
    expect(s.total, 1);
    await s.undo();
    expect(s.candidates.single.clipIds, ['A1']);
    expect(s.queue, hasLength(2));
    expect(original.state, 'saved');
    expect([b.pending, c.pending], [true, true]);
    expect(s.clips, hasLength(3));
  });

  test('F14 地址冲突不推荐，确认后两卡折一，拆开复原两张', () async {
    final a = add(2, title: '巷口小院 · 南门店'), b = add(7, title: '巷口小院·南门店');
    final p = s.owner(a)!..address = '南街12号',
        other = s.owner(b)!..address = '北街6号';
    s.deal();
    expect(s.suggestions(p), isEmpty);
    other.address = p.address;
    expect(s.suggestions(p), [other]);
    await s.combine(p, [other, other]);
    expect(s.queue, [p.id]);
    expect(s.pending, 2);
    await s.detach(p, b);
    expect(s.total, 2);
    expect(s.owner(b)!.clipIds, [b.id]);
    expect(s.byUrl(b.url), same(b));
  });

  test('F15 合集挂到另一店，处理和解绑只作用于主归属', () async {
    final a = add(1), b = add(2);
    final p = s.owner(a)!, q = s.owner(b)!;
    p.clipIds.add(b.id);
    s.deal();
    await s.decide(p, Destination.trash);
    expect(b.pending, isTrue);
    expect(s.current, same(q));
    await s.detach(p, b);
    expect(s.places, hasLength(2));
    expect(s.owner(b), same(q));
    expect(q.clipIds, [b.id]);
    expect(s.total, 2);
  });

  test('F15 多处引用时合并保留旧单和历史，拆分后重算本机单，不改已发版', () async {
    final a = add(1), b = add(2);
    final p = s.owner(a)!, q = s.owner(b)!;
    s.weeks['2026-07-13'] = [p.id];
    s.drafts.add({
      'id': 'old',
      'week': '2026-07-13',
      'ids': [p.id],
      'checked': [p.id],
    });
    s.deal();
    await s.combine(q, [p]);
    expect(s.owner(a), same(q));
    expect(s.byId(p.id), same(p));
    expect(s.drafts.first['checked'], [p.id]);
    now = DateTime(2026, 7, 25);
    s = restart()..deal();
    expect(s.queue, [q.id]);
    await s.decide(s.current!, Destination.weekend);
    s.drafts.add({
      'id': 'active',
      'week': s.week,
      'ids': [q.id],
    });
    s.versions.add({
      'snapshot': {
        'ids': [q.id],
      },
    });
    await s.detach(s.byId(q.id)!, s.clip(b.id)!);
    expect(s.candidates, hasLength(2));
    expect(s.drafts.last['ids'], hasLength(2));
    expect(s.versions.single['snapshot']['ids'], [q.id]);
    expect(s.weeks['2026-07-13'], [p.id]);
  });

  test('F19 直接成单只处理今日命中项，撤销可恢复原组', () async {
    final clips = List.generate(8, (i) => add(i));
    s.deal();
    final queue = [...s.queue];
    await s.usePlaces([s.owner(clips.first)!, s.owner(clips.last)!]);
    expect(s.resolved, [queue.first]);
    expect(s.pending, 6);
    await s.undo();
    expect(s.pending, 8);
    expect(s.queue, queue);
  });

  test('F23 本机周一换周，旧单、已发期限不动，手动挑回', () async {
    now = DateTime(2026, 12, 27, 23, 59);
    add(1);
    s.deal();
    await s.decide(s.current!, Destination.weekend);
    final p = s.candidates.single;
    final oldWeek = s.week;
    s.versions.add({'expires': '2027-01-03T23:59:00'});
    now = DateTime(2026, 12, 28);
    s.deal();
    expect(s.week, '2026-12-28');
    expect(s.canUndo, isFalse);
    expect(s.candidates, isEmpty);
    expect(s.weeks[oldWeek], [p.id]);
    await s.usePlaces([p], keep: true);
    expect(s.candidates, [p]);
    expect(s.versions.single['expires'], '2027-01-03T23:59:00');
  });

  test('F30 二十五条批量归档与撤销，非今日不计卡，部分来源保留原组', () async {
    final clips = List.generate(25, (i) => add(i));
    s.deal();
    await s.move(clips.skip(3).toList(), 'archive');
    expect(s.resolved, isEmpty);
    await s.undo();
    await s.move(clips, 'archive');
    expect(s.finished, isTrue);
    expect(s.total, 3);
    expect(s.pending, 0);
    s = restart();
    await s.undo();
    expect(s.pending, 25);
    expect(s.resolved, isEmpty);
    await s.combine(s.current!, [s.byId(s.queue[1])!]);
    await s.move([s.clips.first], 'trash');
    expect(s.resolved, isEmpty);
    expect(s.pending, 24);
    await s.move([s.clips.first], 'pending');
    expect(s.pending, 25);
  });

  test('F32 永久清除全部本机引用，已发版独立，导出不含管理权和撤销缓存', () async {
    final a = add(1);
    s.deal();
    await s.decide(s.current!, Destination.weekend);
    final id = s.candidates.single.id;
    s.drafts.add({
      'ids': [id],
      'chosen': id,
      'names': {id: '私有'},
      'checked': [id],
      'excluded': [id],
    });
    s.versions.add({
      'key': 'secret',
      'snapshot': {'title': 'W1'},
    });
    final prior = s.snapshot();
    final exported = jsonDecode(s.exportData());
    expect(exported.keys, isNot(contains('versions')));
    expect(exported.keys, isNot(contains('undo')));
    await s.purge([a]);
    expect(s.clips, isEmpty);
    expect(s.candidates, isEmpty);
    expect(s.drafts.single['checked'], isEmpty);
    expect(s.drafts.single['names'], isEmpty);
    expect(s.drafts.single['chosen'], isNull);
    expect(s.versions.single['key'], 'secret');
    expect(prior['drafts'].single['ids'], [id]);
  });

  test('F01 写入失败回滚到已提交内容，排队快照不能复活失败修改，可重试', () async {
    final writes = <String>[];
    final gate = Completer<void>();
    var fail = false;
    s = WeekendStore(
      clock: () => now,
      write: (raw) async {
        if (fail) {
          fail = false;
          await gate.future;
          throw StateError('disk full');
        }
        writes.add(raw);
      },
    );
    add(1);
    s.deal();
    await s.save();
    fail = true;
    final first = s.decide(s.current!, Destination.trash);
    add(2);
    final second = s.save();
    final both = Future.wait([
      expectLater(first, throwsStateError),
      expectLater(second, throwsStateError),
    ]);
    gate.complete();
    await both;
    expect(s.snapshot(), jsonDecode(writes.single));
    expect(s.current, isNotNull);
    fail = false;
    await s.decide(s.current!, Destination.weekend);
    expect(writes, hasLength(2));
    expect(
      WeekendStore.restore(writes.last, clock: () => now).candidates,
      hasLength(1),
    );
  });

  test('F04 保存失败后原编辑器重试仍写入当前对象', () async {
    var fail = false;
    s = WeekendStore(
      write: (_) async {
        if (fail) throw StateError('disk');
      },
    );
    final a = add(1), p = s.owner(a)!;
    await s.save();
    fail = true;
    p.name = '错误';
    a.title = '错误';
    await expectLater(s.save(), throwsStateError);
    expect(a.title, '店铺1');
    expect(p.name, '店铺1');
    fail = false;
    a.title = p.name = '重试成功';
    await s.save();
    final restored = restart();
    expect(restored.clips.single.title, '重试成功');
    expect(restored.places.single.name, '重试成功');
  });

  test('F13 F23 以新卡发起补充仍保留候选 ID，多家已留合并可撤销', () async {
    final a = add(1), b = add(2);
    s.deal();
    final before = s.owner(a)!;
    await s.decide(before, Destination.weekend);
    await s.combine(s.owner(b)!, [before]);
    expect(s.candidates.single, same(before));
    expect(s.owner(b), same(before));
    expect(s.pending, 0);
    await s.undo();
    expect(before.clipIds, [a.id]);
    await s.decide(s.current!, Destination.weekend);
    final ids = [...s.weeks[s.week]!];
    await s.combine(before, [s.owner(b)!]);
    expect(s.candidates.single, same(before));
    await s.undo();
    expect(s.weeks[s.week], ids);
    expect(s.owner(b)?.id, ids.last);
  });

  test('F07 午夜后直接处理按新的一天计，不重复昨天的进度', () async {
    add(1);
    add(2);
    s.deal();
    await s.decide(s.current!, Destination.archive);
    final remaining = s.current!;
    now = DateTime(2026, 7, 25, 0, 1);
    await s.decide(remaining, Destination.weekend);
    expect(s.total, 1);
    expect(s.completionDates, ['2026-07-25']);
  });

  test('F11 F30 清空纸篓或取消保留后不重抽，当天收工和连续天数不变', () async {
    final a = add(1), b = add(2);
    s.deal();
    await s.move([a], 'trash');
    final batch = s.undoToken;
    expect(batch, isNotNull);
    await s.decide(s.current!, Destination.weekend);
    expect(s.undoToken, isNot(same(batch)));
    expect(s.finished, isTrue);
    await s.purge([a]);
    expect(s.undoToken, isNull);
    expect(s.total, 2);
    expect(s.finished, isTrue);
    await s.removeCandidate(s.owner(b)!.id);
    add(3);
    s = restart()..deal();
    expect(s.candidates, isEmpty);
    expect(s.finished, isTrue);
    expect(s.total, 2);
    expect(s.pending, 1);
    expect(s.streak, 1);
  });
}
