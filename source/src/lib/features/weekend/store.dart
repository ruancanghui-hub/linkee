import 'dart:convert';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:hive/hive.dart';
import 'package:synchronized/synchronized.dart';
import 'package:uuid/uuid.dart';

typedef RecordMap = Map<String, dynamic>;

String _key() => const Uuid().v4();
String dateKey(DateTime d) => d.toIso8601String().split('T').first;
List<String> _ids(dynamic raw) => List<String>.from(raw as List? ?? const []);

String identifySource(String url) {
  final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
  const platforms = {
    'xiaohongshu.com': '小红书',
    'xhslink.com': '小红书',
    'bilibili.com': 'B站',
    'b23.tv': 'B站',
    'dianping.com': '大众点评',
    'dpurl.cn': '大众点评',
    'meituan.com': '美团',
    'mp.weixin.qq.com': '公众号',
    'taobao.com': '淘宝',
    'tb.cn': '淘宝',
    'tmall.com': '天猫',
    'douyin.com': '抖音',
    'zhihu.com': '知乎',
    'weibo.com': '微博',
    'kuaishou.com': '快手',
  };
  for (final e in platforms.entries) {
    if (host == e.key || host.endsWith('.${e.key}')) return e.value;
  }
  return host.isEmpty ? '待补资料' : host.replaceFirst('www.', '');
}

bool isSafeName(String s) =>
    s.trim().isNotEmpty &&
    s.length <= 80 &&
    !RegExp(
      r'https?://|复制|口令|提取码|邀请码|密码|[￥¥]|token=|[\r\n]',
      caseSensitive: false,
    ).hasMatch(s);

bool isPlaceName(String s) => RegExp(
  r'店|小馆|小院|餐|饭|咖啡|探店|美食|打卡|酒吧|剧院|公园|景点|厨房|旅行|周末|集市|面馆|甜品|逛|约会|门票|展览|书屋|菜馆|景区',
).hasMatch(s);

class Clip {
  Clip({
    String? id,
    required this.url,
    required this.title,
    String? source,
    this.image = '',
    DateTime? created,
    this.note = '',
    this.state = 'pending',
    this.edited = false,
    this.opened = 0,
    this.read = false,
    this.legacy = false,
  }) : id = id ?? _key(),
       created = created ?? DateTime.now(),
       source = source ?? identifySource(url);
  final String id;
  final DateTime created;
  String url, title, source, image, note, state;
  bool edited, read, legacy;
  int opened;
  bool get pending => state == 'pending';
  bool get trash => state == 'trash';
  RecordMap json() => {
    'id': id,
    'url': url,
    'title': title,
    'source': source,
    'image': image,
    'created': created.toIso8601String(),
    'note': note,
    'state': state,
    'edited': edited,
    'opened': opened,
    'read': read,
    'legacy': legacy,
  };
  factory Clip.from(RecordMap j) => Clip(
    id: j['id'],
    url: j['url'],
    title: j['title'],
    source: j['source'],
    image: j['image'],
    created: DateTime.parse(j['created']),
    note: j['note'],
    state: j['state'],
    edited: j['edited'],
    opened: j['opened'],
    read: j['read'],
    legacy: j['legacy'],
  );
}

class Place {
  Place({
    String? id,
    required this.name,
    required this.clipIds,
    this.image = '',
    this.reason = '',
    this.question = '',
    this.address = '',
    this.destination = true,
  }) : id = id ?? _key();
  final String id;
  String name, image, reason, question, address;
  List<String> clipIds;
  bool destination;
  RecordMap json() => {
    'id': id,
    'name': name,
    'image': image,
    'reason': reason,
    'question': question,
    'address': address,
    'clipIds': clipIds,
    'destination': destination,
  };
  factory Place.from(RecordMap j) => Place(
    id: j['id'],
    name: j['name'],
    clipIds: _ids(j['clipIds']),
    image: j['image'],
    reason: j['reason'],
    question: j['question'],
    address: j['address'],
    destination: j['destination'],
  );
}

enum Destination { weekend, archive, trash }

/// Raw links, the daily queue, and ordered weekly place IDs have independent lifetimes.
/// The Hive box stores a single revision so a crash cannot advance just one of them.
class WeekendStore extends ChangeNotifier {
  WeekendStore({DateTime Function()? clock, this.demoMode = false, this.write})
    : _clock = clock ?? DateTime.now {
    _committed = jsonEncode(_state());
  }
  final DateTime Function() _clock;
  final Future<void> Function(String)? write;
  final bool demoMode;
  final _lock = Lock();
  late String _committed;
  int _generation = 0;
  // A source may be displayed at many places but is dealt only at its primary one.
  final _primary = <String, String>{};
  bool _disposed = false;
  DateTime get now => _clock();
  String get week {
    final d = now;
    return dateKey(DateTime(d.year, d.month, d.day - (d.weekday - 1)));
  }

  String day = '';
  bool showCover = false;
  bool enrich = false;
  String nickname = '';
  final List<Clip> clips = [];
  final List<Place> places = [];
  final List<RecordMap> drafts = [], versions = [];
  final Map<String, List<String>> weeks = {};
  final List<String> queue = [],
      resolved = [],
      completionDates = [],
      importedIds = [],
      ignoredPairs = [];
  RecordMap? _undo;

  static Future<WeekendStore> load() async {
    final box = await Hive.openBox<String>('weekend_letters_v1');
    final store = WeekendStore(write: (s) => box.put('letter', s));
    final raw = box.get('letter');
    if (raw != null) store._restore(jsonDecode(raw));
    store._committed = raw ?? jsonEncode(store.snapshot());
    return store;
  }

  factory WeekendStore.restore(String raw, {DateTime Function()? clock}) {
    final store = WeekendStore(clock: clock).._restore(jsonDecode(raw));
    store._committed = raw;
    return store;
  }
  factory WeekendStore.demo({bool all = false}) {
    final s = WeekendStore(
      clock: () => DateTime(2026, 7, 24, 17, 50),
      demoMode: true,
    )..nickname = '小满';
    void add(
      String image,
      String name,
      String address,
      String why,
      String question,
      List<int> ids,
      List<String> labels,
    ) {
      for (final (k, id) in ids.indexed) {
        s.clips.add(
          Clip(
            id: 'A$id',
            url: 'https://example.com/A$id',
            title: name,
            image: image,
            source: labels[k],
            created: s.now.subtract(Duration(minutes: 60 - s.clips.length)),
            state: (s.places.length < 2 || all) ? 'saved' : 'pending',
          ),
        );
      }
      s.places.add(
        Place(
          id: image,
          name: name,
          address: address,
          image: image,
          reason: why,
          question: question,
          clipIds: ids.map((n) => 'A$n').toList(),
        ),
      );
    }

    add(
      'river',
      '松灯小馆 · 河畔店',
      '沿河路 8 号',
      '想坐窗边，好聊天',
      '窗位能预订吗？',
      [1, 4, 6],
      ['小红书', '大众点评', 'B站'],
    );
    add(
      'courtyard',
      '巷口小院 · 南门店',
      '旧城南街 12 号',
      '想坐院子，饭后散步',
      '下雨有室内位吗？',
      [2, 7],
      ['大众点评', '小红书'],
    );
    add('north', '松灯小馆 · 北街店', '北街 6 号', '离剧院近', '散场后还接单吗？', [3], ['B站']);
    add('noodles', '青砖厨房', '', '想试手工面', '有招牌面推荐吗？', [8], ['大众点评']);
    add('tart', '橘子餐室', '', '朋友推荐甜点', '这周末还有橘子塔吗？', [5], ['小红书']);
    s.weeks[s.week] = s.places.take(all ? 5 : 2).map((p) => p.id).toList();
    s.day = dateKey(s.now);
    (all ? s.resolved : s.queue).addAll(['north', 'noodles', 'tart']);
    if (all) s.completionDates.add(s.day);
    return s;
  }

  RecordMap snapshot() => jsonDecode(jsonEncode(_state()));

  RecordMap _state() => {
    'primary': _primary,
    'day': day,
    'cover': showCover,
    'enrich': enrich,
    'nickname': nickname,
    'clips': clips.map((c) => c.json()).toList(),
    'places': places.map((p) => p.json()).toList(),
    'drafts': drafts,
    'versions': versions,
    'weeks': weeks,
    'queue': queue,
    'resolved': resolved,
    'completed': completionDates,
    'imports': importedIds,
    'ignored': ignoredPairs,
    'undo': _undo,
  };

  /// Public exports never include share-management credentials or undo buffers.
  String exportData() => const JsonEncoder.withIndent('  ').convert(
    snapshot()
      ..remove('versions')
      ..remove('undo')
      ..remove('imports'),
  );

  void _restore(RecordMap j) {
    _primary
      ..clear()
      ..addAll(Map<String, String>.from(j['primary'] ?? {}));
    day = j['day'];
    showCover = j['cover'];
    enrich = j['enrich'];
    nickname = j['nickname'];
    // An editor can still be open during rollback. Keep its object references
    // attached so that a second tap on Save really persists the retry.
    final previousClips = {for (final c in clips) c.id: c};
    final previousPlaces = {for (final p in places) p.id: p};
    clips.clear();
    for (final data in (j['clips'] as List).cast<RecordMap>()) {
      final c = previousClips[data['id']];
      clips.add(
        c == null
            ? Clip.from(data)
            : (c
                ..url = data['url']
                ..title = data['title']
                ..source = data['source']
                ..image = data['image']
                ..note = data['note']
                ..state = data['state']
                ..edited = data['edited']
                ..opened = data['opened']
                ..read = data['read']
                ..legacy = data['legacy']),
      );
    }
    places.clear();
    for (final data in (j['places'] as List).cast<RecordMap>()) {
      final p = previousPlaces[data['id']];
      places.add(
        p == null
            ? Place.from(data)
            : (p
                ..name = data['name']
                ..image = data['image']
                ..reason = data['reason']
                ..question = data['question']
                ..address = data['address']
                ..clipIds = _ids(data['clipIds'])
                ..destination = data['destination']),
      );
    }
    drafts
      ..clear()
      ..addAll((j['drafts'] as List).cast<RecordMap>());
    versions
      ..clear()
      ..addAll((j['versions'] as List).cast<RecordMap>());
    weeks
      ..clear()
      ..addAll((j['weeks'] as RecordMap).map((k, v) => MapEntry(k, _ids(v))));
    queue
      ..clear()
      ..addAll(_ids(j['queue']));
    resolved
      ..clear()
      ..addAll(_ids(j['resolved']));
    completionDates
      ..clear()
      ..addAll(_ids(j['completed']));
    importedIds
      ..clear()
      ..addAll(_ids(j['imports']));
    ignoredPairs
      ..clear()
      ..addAll(_ids(j['ignored']));
    _undo = j['undo'];
  }

  Future<void> save() {
    final revision = jsonEncode(_state());
    final generation = _generation;
    return _lock.synchronized(() async {
      // Queued revisions depend on every earlier mutation. A failed write
      // invalidates all of them, even if the disk becomes writable again.
      if (generation != _generation) {
        throw StateError('先前的修改未能保存，请重试');
      }
      try {
        await write?.call(revision);
        _committed = revision;
      } catch (_) {
        _generation++;
        _restore(jsonDecode(_committed));
        rethrow;
      } finally {
        if (!_disposed) notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Place? byId(String id) => places.where((p) => p.id == id).firstOrNull;
  Clip? clip(String id) => clips.where((c) => c.id == id).firstOrNull;
  Clip? byUrl(String url) =>
      url.isEmpty ? null : clips.where((c) => c.url == url).firstOrNull;
  List<Clip> sources(Place p) => p.clipIds.map(clip).whereType<Clip>().toList();
  Place? owner(Clip c) {
    final id = _primary[c.id];
    final p = id == null ? null : byId(id);
    if (p != null && p.clipIds.contains(c.id)) return p;
    return places.where((p) => p.clipIds.contains(c.id)).firstOrNull;
  }

  Iterable<Clip> _pendingAt(Place p) =>
      sources(p).where((c) => c.pending && owner(c)?.id == p.id);
  List<Place> get candidates =>
      (weeks[week] ?? const <String>[]).map(byId).whereType<Place>().toList();
  Place? get current => queue.isEmpty ? null : byId(queue.first);
  int get total => resolved.length + queue.length;
  bool get finished => total > 0 && queue.isEmpty;
  int get pending => clips.where((c) => c.pending).length;
  Object? get undoToken => _undo;
  bool get canUndo => _undo != null && day == dateKey(now);
  int get streak {
    var d = now;
    if (!completionDates.contains(dateKey(d))) {
      d = DateTime(d.year, d.month, d.day - 1);
    }
    int n = 0;
    while (completionDates.contains(dateKey(d))) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  Clip ingest({
    required String url,
    String title = '',
    String image = '',
    String note = '',
    DateTime? created,
    String? id,
    bool legacy = false,
  }) {
    final existing = byUrl(url) ?? (id == null ? null : clip(id));
    if (existing != null) return existing;
    final source = identifySource(url);
    final label = isSafeName(title) ? title.trim() : source;
    final c = Clip(
      id: id,
      url: url,
      title: label,
      image: image,
      note: note,
      created: created ?? now,
      legacy: legacy,
    );
    clips.add(c);
    places.add(
      Place(
        name: label,
        clipIds: [c.id],
        image: image,
        destination: isPlaceName(label) || source == '大众点评',
      ),
    );
    _primary[c.id] = places.last.id;
    return c;
  }

  void deal() {
    final today = dateKey(now);
    if (day != today) {
      day = today;
      queue.clear();
      resolved.clear();
      _undo = null;
    }
    if (total > 0) return;
    final index = {for (final p in places) p.id: p};
    final pending = <Place, Clip>{};
    for (final c in clips.where((c) => c.pending)) {
      final p = index[_primary[c.id]] ?? owner(c);
      if (p == null) continue;
      final old = pending[p];
      if (old == null || c.created.isBefore(old.created)) pending[p] = c;
    }
    if (pending.isEmpty) return;
    final order = {for (final (i, p) in pending.keys.indexed) p: i};
    final available = pending.keys.toList()
      ..sort((a, b) {
        final time = pending[a]!.created.compareTo(pending[b]!.created);
        return time != 0 ? time : order[a]!.compareTo(order[b]!);
      });
    // First a likely destination, then the oldest remaining card. Prefer
    // a titled link from another source for the final slot.
    final first =
        available.where((p) => p.destination).firstOrNull ?? available.first;
    queue.add(first.id);
    available.remove(first);
    if (available.isNotEmpty) queue.add(available.removeAt(0).id);
    if (available.isNotEmpty) {
      final sources = queue.map((id) => pending[index[id]]!.source).toSet();
      final named = available.where((p) {
        final c = pending[p]!;
        return c.url.isNotEmpty && c.title != c.source;
      });
      final third =
          named
              .where((p) => !sources.contains(pending[p]!.source))
              .firstOrNull ??
          named.firstOrNull ??
          available.first;
      queue.add(third.id);
    }
  }

  void _complete() {
    if (finished && !completionDates.contains(day)) completionDates.add(day);
  }

  void _remember(Iterable<Clip> changed, {Iterable<Place> grouped = const []}) {
    _undo = {
      'states': {
        for (final c in changed) c.id: [c.state, c.read],
      },
      'primary': {for (final c in changed) c.id: _primary[c.id]},
      'places': [
        for (final p in grouped) p.json()..['clipIds'] = [...p.clipIds],
      ],
      'queue': [...queue],
      'resolved': [...resolved],
      'week': [...?weeks[week]],
      'complete': completionDates.contains(day),
    };
  }

  Future<void> undo() async {
    if (!canUndo) return;
    final u = _undo!;
    for (final e in (u['states'] as RecordMap).entries) {
      final c = clip(e.key);
      if (c == null) continue;
      c.state = e.value[0];
      c.read = e.value[1];
    }
    for (final entry in (u['primary'] as Map? ?? {}).entries) {
      if (entry.value == null) {
        _primary.remove(entry.key);
      } else {
        _primary[entry.key] = entry.value;
      }
    }
    for (final data in (u['places'] as List).cast<RecordMap>()) {
      final p = Place.from(data);
      final index = places.indexWhere((e) => e.id == p.id);
      if (index < 0) {
        places.add(p);
      } else {
        places[index]
          ..clipIds = p.clipIds
          ..image = p.image;
      }
    }
    weeks[week] = _ids(u['week']);
    queue
      ..clear()
      ..addAll(_ids(u['queue']));
    resolved
      ..clear()
      ..addAll(_ids(u['resolved']));
    if (u['complete'] != true) completionDates.remove(day);
    _undo = null;
    await save();
  }

  Future<void> defer() async {
    if (day != dateKey(now)) deal();
    if (queue.length > 1) queue.add(queue.removeAt(0));
    await save();
  }

  Future<void> decide(Place place, Destination to, {bool read = false}) async {
    if (day != dateKey(now)) deal();
    if (current?.id != place.id) return;
    final targets = _pendingAt(current!).toList();
    _remember(targets);
    for (final c in targets) {
      c.state = switch (to) {
        Destination.weekend => 'saved',
        Destination.archive => 'archive',
        Destination.trash => 'trash',
      };
      if (read) c.read = true;
    }
    if (to == Destination.weekend) _retain(place);
    _resolve([place]);
    await save();
  }

  void _retain(Place p) {
    final items = weeks.putIfAbsent(week, () => []);
    if (!items.contains(p.id)) items.add(p.id);
  }

  void _resolve(Iterable<Place> chosen) {
    for (final p in chosen) {
      if (queue.remove(p.id)) resolved.add(p.id);
    }
    _complete();
  }

  Future<void> usePlaces(Iterable<Place> input, {bool keep = false}) async {
    if (day != dateKey(now)) deal();
    final ps = input.map((p) => byId(p.id)).whereType<Place>().toSet().toList();
    if (ps.isEmpty) return;
    _remember(ps.expand(sources));
    for (final p in ps) {
      if (keep) _retain(p);
      for (final c in sources(p)) {
        if (!c.trash && (!c.pending || owner(c)?.id == p.id)) c.state = 'saved';
      }
    }
    _resolve(ps);
    await save();
  }

  Future<void> removeCandidate(String id) async {
    _undo = null;
    weeks[week]?.remove(id);
    await save();
  }

  Future<void> move(List<Clip> targets, String state) async {
    if (day != dateKey(now)) deal();
    if (targets.isEmpty) return;
    final ids = targets.map((c) => c.id).toSet();
    final changed = clips.where((c) => ids.contains(c.id)).toList();
    _remember(changed);
    for (final c in changed) {
      c.state = state;
    }
    if (state != 'pending') {
      _resolve(
        queue
            .map(byId)
            .whereType<Place>()
            .where((p) => p.clipIds.any(ids.contains) && _pendingAt(p).isEmpty)
            .toList(),
      );
    } else {
      deal();
    }
    await save();
  }

  static String pair(Place a, Place b) => ([a.id, b.id]..sort()).join('/');
  bool matches(Place a, Place b) {
    if (a.id == b.id || ignoredPairs.contains(pair(a, b))) return false;
    if (a.address.isNotEmpty &&
        b.address.isNotEmpty &&
        a.address != b.address) {
      return false;
    }
    String compact(String s) =>
        s.replaceAll(RegExp(r'[\s·()（）【】]'), '').toLowerCase();
    final title = compact(a.name);
    if (title.length < 3 || !isPlaceName(title)) return false;
    if (sources(a).any((c) => c.source == a.name) ||
        sources(b).any((c) => c.source == b.name)) {
      return false;
    }
    return title == compact(b.name);
  }

  List<Place> suggestions(Place p) => places
      .where(
        (other) =>
            matches(p, other) &&
            (candidates.contains(other) || _pendingAt(other).isNotEmpty),
      )
      .toList();

  /// Confirmed joins only. Existing draft/history references retain their identity.
  Future<void> combine(Place target, List<Place> incoming) async {
    if (day != dateKey(now)) deal();
    final canonical = byId(target.id);
    if (canonical == null) return;
    final others = {
      canonical,
      ...incoming.map((p) => byId(p.id)).whereType<Place>(),
    };
    if (others.length < 2) return;
    final ids = others.map((p) => p.id).toSet();
    final selected = weeks[week];
    final existing = selected?.any(ids.contains) ?? false;
    target = existing && !selected!.contains(canonical.id)
        ? others.firstWhere((p) => selected.contains(p.id))
        : canonical;
    others.remove(target);
    final affected = others.expand(sources).toSet();
    _remember(affected, grouped: [target, ...others]);
    for (final c in affected) {
      final primary = owner(c);
      if (!target.clipIds.contains(c.id)) target.clipIds.add(c.id);
      if (primary != null && ids.contains(primary.id)) {
        _primary[c.id] = target.id;
        if (existing && c.pending) c.state = 'saved';
      }
      if (target.image.isEmpty) target.image = c.image;
    }
    if (existing) {
      final first = selected!.indexWhere(ids.contains);
      selected.removeWhere(ids.contains);
      selected.insert(first, target.id);
    }
    final position = queue.indexWhere(ids.contains);
    if (position >= 0) {
      queue.removeWhere(ids.contains);
      if (existing && _pendingAt(target).isEmpty) {
        if (!resolved.contains(target.id)) resolved.add(target.id);
        _complete();
      } else {
        queue.insert(position, target.id);
      }
    }
    // Keep referenced rows for their draft-local names, order and route status.
    for (final p in others) {
      if (!weeks.values.any((w) => w.contains(p.id)) &&
          !drafts.any((d) => _ids(d['ids']).contains(p.id))) {
        places.remove(p);
      }
    }
    await save();
  }

  Future<void> detach(Place p, Clip c) async {
    if (day != dateKey(now)) deal();
    if (!places.contains(p) ||
        p.clipIds.length < 2 ||
        !p.clipIds.contains(c.id)) {
      return;
    }
    _undo = null;
    final primary = owner(c) == p;
    p.clipIds.remove(c.id);
    if (p.image == c.image) p.image = sources(p).first.image;
    // A secondary association is independent. Removing it must never create
    // an extra clip, card, candidate or itinerary stop.
    if (primary) {
      final other = owner(c);
      final split =
          other ??
          Place(
            name: c.title,
            clipIds: [c.id],
            image: c.image,
            destination: p.destination,
          );
      _primary[c.id] = split.id;
      if (other == null) {
        places.add(split);
        void insertAfter(List ids) {
          final i = ids.indexOf(p.id);
          if (i >= 0 && !ids.contains(split.id)) ids.insert(i + 1, split.id);
        }

        if (c.state == 'saved') {
          insertAfter(weeks[week] ?? []);
          for (final d in drafts.where((d) => d['week'] == week)) {
            insertAfter(d['ids']);
          }
        }
      }
      final i = queue.indexOf(p.id);
      if (i >= 0 && c.pending) {
        final keepOriginal = _pendingAt(p).isNotEmpty;
        if (!keepOriginal) queue.removeAt(i);
        if (total < 3 &&
            !queue.contains(split.id) &&
            !resolved.contains(split.id)) {
          queue.insert(keepOriginal ? i + 1 : i, split.id);
        }
      }
    }
    deal();
    await save();
  }

  Future<void> purge(List<Clip> targets) async {
    _undo = null;
    final removed = targets.map((c) => c.id).toSet();
    clips.removeWhere((c) => removed.contains(c.id));
    _primary.removeWhere((id, _) => removed.contains(id));
    for (final p in [...places]) {
      if (!p.clipIds.any(removed.contains)) continue;
      p.clipIds.removeWhere(removed.contains);
      if (p.clipIds.isNotEmpty) {
        p.image = sources(p).first.image;
        if (_pendingAt(p).isEmpty) queue.remove(p.id);
        continue;
      }
      for (final w in weeks.values) {
        w.remove(p.id);
      }
      for (final d in drafts) {
        for (final k in ['ids', 'excluded', 'checked']) {
          (d[k] as List?)?.remove(p.id);
        }
        for (final k in ['names', 'reasons', 'questions']) {
          (d[k] as Map?)?.remove(p.id);
        }
        if (d['chosen'] == p.id) d['chosen'] = null;
      }
      queue.remove(p.id);
      places.remove(p);
    }
    await save();
  }
}
