part of 'lists.dart';

/// Keep list-local decisions on the draft, keyed by stable place IDs.
/// A version is never rebuilt from this mutable data.
class _Draft {
  _Draft(this.data, this.store);
  final RecordMap data;
  final WeekendStore store;
  String get id => data['id'];
  String get title => data['title'];
  String get people => data['people'] ?? '';
  String get fullTitle => people.isEmpty ? title : '$title · $people 人';
  bool get route => data['route'];
  List<String> get ids => (data['ids'] as List).cast<String>();
  List<String> get checked => (data['checked'] as List).cast<String>();
  List<String> get excluded => (data['excluded'] as List).cast<String>();
  List<Place> get places {
    final byId = {for (final p in store.places) p.id: p};
    return ids.map((id) => byId[id]).whereType<Place>().toList();
  }

  List<Place> get included =>
      places.where((p) => route || !excluded.contains(p.id)).toList();
  List<RecordMap> get versions =>
      store.versions.where((v) => v['draftId'] == id).toList();
  String name(Place p) => data['names'][p.id] ?? p.name;
  String reason(Place p) => data['reasons'][p.id] ?? p.reason;
  String question(Place p) => data['questions'][p.id] ?? p.question;
}

Map<String, dynamic> newWeekendDraft(WeekendStore store, List<Place> places) {
  return <String, dynamic>{
    'id': const Uuid().v4(),
    'week': store.week,
    'title': store.demoMode ? '周六晚饭' : '这周末',
    'people': store.demoMode ? '4' : '',
    'route': false,
    'ids': places.map((p) => p.id).toSet().toList(),
    'checked': <String>[],
    'excluded': <String>[],
    'names': <String, String>{},
    'reasons': <String, String>{},
    'questions': <String, String>{},
  };
}

/// The example itinerary has its own order and visits. It never adds links or
/// touches a real collection, and shares only existing venues with dinner.
RecordMap newWeekendItinerary(WeekendStore store) {
  if (!store.demoMode) throw StateError('行程示例仅在示例体验中可用');
  final prior = store.drafts.where((d) => d['itinerary'] == true).firstOrNull;
  if (prior != null) return prior;
  for (final (id, name) in [
    ('north', '松灯小馆 · 北街店'),
    ('tickets', '北街剧院'),
    ('noodles', '青砖厨房'),
    ('tart', '橘子餐室'),
    ('willow', '河畔公园'),
  ]) {
    if (store.byId(id) == null) {
      store.places.add(Place(id: id, name: name, image: id, clipIds: []));
    }
  }
  const stops = {
    'north': '14:00  集合',
    'tickets': '15:00  看展',
    'noodles': '18:00  晚饭',
    'tart': '19:30  甜点',
    'willow': '20:00  散步',
  };
  final data =
      newWeekendDraft(store, stops.keys.map((id) => store.byId(id)!).toList())
        ..addAll({
          'title': '周六小行程',
          'route': true,
          'itinerary': true,
          'reasons': Map.of(stops),
          'checked': stops.keys.take(3).toList(),
          'questions': {for (final id in stops.keys) id: ''},
        });
  store.drafts.add(data);
  return data;
}

Future<void> openDraft(
  BuildContext context,
  WeekendStore store,
  List<Place> places, {
  bool createNew = false,
  VoidCallback? onToday,
}) async {
  if (places.isEmpty) return;
  final selected = places.map((p) => p.id).toSet();
  final recent = store.drafts
      .where(
        (d) =>
            d['week'] == store.week &&
            d['ids'].length == selected.length &&
            selected.containsAll((d['ids'] as List).cast<String>()),
      )
      .firstOrNull;
  if (recent != null && !createNew) {
    await pushLetter<void>(
      context,
      WeekendDraftPage(store: store, data: recent, onToday: onToday),
    );
    return;
  }
  final data = newWeekendDraft(store, places);
  store.drafts.insert(0, data);
  try {
    await store.save();
  } catch (_) {
    store.drafts.remove(data);
    if (context.mounted) notice(context, '草稿保存失败，请重试');
    return;
  }
  if (context.mounted) {
    await pushLetter<void>(
      context,
      WeekendDraftPage(store: store, data: data, onToday: onToday),
    );
  }
}

class WeekendDraftPage extends StatefulWidget {
  const WeekendDraftPage({
    super.key,
    required this.store,
    required this.data,
    this.onToday,
  });
  final VoidCallback? onToday;
  final WeekendStore store;
  final RecordMap data;
  @override
  State<WeekendDraftPage> createState() => _WeekendDraftState();
}

class _WeekendDraftState extends State<WeekendDraftPage> {
  WeekendStore get store => widget.store;
  _Draft get draft => _Draft(
    store.drafts.firstWhere(
      (d) => d['id'] == widget.data['id'],
      orElse: () => widget.data,
    ),
    store,
  );

  Future<void> _change(VoidCallback mutate) async {
    setState(mutate);
    try {
      await store.save();
    } catch (_) {
      if (!mounted) return;
      setState(() {});
      notice(context, '修改未保存，请重试');
    }
  }

  Future<void> _add() async {
    final places = await pickPlaces(context, store);
    if (!mounted || places == null || places.isEmpty) return;
    await _change(() {
      for (final p in places) {
        if (!draft.ids.contains(p.id)) draft.ids.add(p.id);
        draft.excluded.remove(p.id);
      }
    });
  }

  Future<void> _menu() async {
    final choice = await sheet<String>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _textButton('添加候选', () => Navigator.pop(ctx, 'add'), icon: Icons.add),
          if (store.demoMode && draft.data['itinerary'] != true)
            _textButton(
              '体验周六小行程',
              () => Navigator.pop(ctx, 'itinerary'),
              icon: Icons.route_outlined,
            ),
          if (draft.places.isNotEmpty)
            _textButton(
              '另建一张清单',
              () => Navigator.pop(ctx, 'new'),
              icon: Icons.playlist_add,
            ),
          _textButton(
            '管理分享链接',
            () => Navigator.pop(ctx, 'versions'),
            icon: Icons.link,
          ),
          _textButton(
            '删除本机草稿',
            () => Navigator.pop(ctx, 'delete'),
            icon: Icons.delete_outline,
          ),
          _textButton('取消', () => Navigator.pop(ctx)),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'add') return _add();
    if (choice == 'itinerary') {
      return pushLetter<void>(
        context,
        WeekendDraftPage(store: store, data: newWeekendItinerary(store)),
      );
    }
    if (choice == 'new') {
      return openDraft(
        context,
        store,
        draft.places,
        createNew: true,
        onToday: widget.onToday,
      );
    }
    if (choice == 'versions') {
      return openSharedVersions(context, store, draftId: draft.id);
    }
    if (choice == 'delete' &&
        await confirmLetter(
          context,
          '删除本机草稿？',
          '收藏仍会保留。已发布的链接不会自动撤回，可在分享管理里撤回。',
          '确认删除',
        ) &&
        mounted) {
      await _change(
        () => store.drafts.removeWhere((d) => d['id'] == widget.data['id']),
      );
      if (mounted && store.drafts.every((d) => d['id'] != widget.data['id'])) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _edit({Place? place}) async {
    final d = draft;
    final fields = <String, String>{
      if (place == null) ...{
        '标题': d.title,
        '人数': d.people,
      } else ...{
        '店名与分店': d.name(place),
        '理由': d.reason(place),
        '问题': d.question(place),
      },
    };
    var fieldsKey = 0;
    final saved = await sheet<bool>(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    place == null ? '编辑清单' : '编辑这家',
                    style: serif(23),
                  ),
                ),
                _icon('关闭', Icons.close, () => Navigator.pop(ctx)),
              ],
            ),
            for (final entry in fields.entries) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: ValueKey(entry.key == '理由' ? '理由$fieldsKey' : entry.key),
                initialValue: entry.value,
                maxLength: entry.key == "人数" ? 3 : 80,
                decoration: InputDecoration(
                  labelText: entry.key,
                  border: const OutlineInputBorder(),
                  counterText: '',
                ),
                inputFormatters: entry.key == '人数'
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                keyboardType: entry.key == '人数'
                    ? TextInputType.number
                    : TextInputType.text,
                onChanged: (text) =>
                    refresh(() => fields[entry.key] = text.trim()),
              ),
              if (entry.key == '理由')
                Wrap(
                  children: [
                    for (final phrase in ['想坐院子', '离剧院近', '想坐户外'])
                      _textButton(
                        phrase,
                        () => refresh(() {
                          fields['理由'] = phrase;
                          fieldsKey++;
                        }),
                      ),
                  ],
                ),
            ],
            const SizedBox(height: 14),
            LetterButton(
              '保存',
              onPressed: fields.values.first.isEmpty || fields['人数'] == '0'
                  ? null
                  : () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || saved != true) return;
    await _change(() {
      if (place == null) {
        d.data['title'] = fields['标题'];
        d.data['people'] = fields['人数'];
      } else {
        d.data['names'][place.id] = fields['店名与分店']!;
        d.data['reasons'][place.id] = fields['理由']!;
        d.data['questions'][place.id] = fields['问题']!;
      }
    });
  }

  Future<void> _move(int from, int to) => _change(() {
    final ids = draft.ids;
    final id = ids.removeAt(from);
    ids.insert(to, id);
  });

  Future<void> _options(Place place, int index) async {
    final d = draft;
    final id = place.id;
    final excluded = d.excluded.contains(id);
    final chosen = d.data['chosen'] == id;
    final clips = store.sources(place);
    final action = await sheet<String>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(d.name(place), style: serif(22))),
              _icon('关闭', Icons.close, () => Navigator.pop(ctx)),
            ],
          ),
          if (place.address.isNotEmpty) Text(place.address),
          if (d.reason(place).isNotEmpty) Text(d.reason(place)),
          if (d.question(place).isNotEmpty) Text('待核实 · ${d.question(place)}'),
          _textButton(
            '编辑店名、理由和问题',
            () => Navigator.pop(ctx, 'edit'),
            icon: Icons.edit_outlined,
          ),
          if (clips.isNotEmpty)
            ExpansionTile(
              title: Text('看依据 · ${clips.length}'),
              tilePadding: EdgeInsets.zero,
              children: [
                if (store.demoMode && place.id == 'river')
                  const Text(
                    '窗位预订说法不一，需向门店核实。双人桌的画面无法确认四人能否同坐。',
                    style: TextStyle(color: muted),
                  ),
                for (final clip in clips)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${clip.source} · ${clip.title}'),
                    subtitle: Text(
                      DateFormat(
                        'yyyy 年 M 月 d 日收存',
                      ).format(clip.created.toLocal()),
                    ),
                    trailing: clip.url.isEmpty
                        ? null
                        : const Icon(Icons.north_east),
                    onTap: clip.url.isEmpty
                        ? null
                        : () => openSource(ctx, clip.url, demo: store.demoMode),
                  ),
                _textButton('管理依据', () => Navigator.pop(ctx, 'manage')),
              ],
            ),
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            children: [
              if (index > 0)
                _textButton(
                  '上移',
                  () => Navigator.pop(ctx, 'up'),
                  icon: Icons.arrow_upward,
                ),
              if (index < d.ids.length - 1)
                _textButton(
                  '下移',
                  () => Navigator.pop(ctx, 'down'),
                  icon: Icons.arrow_downward,
                ),
            ],
          ),
          if (!d.route) ...[
            if (!excluded)
              _textButton(
                chosen ? '取消定案' : '就这家',
                () => Navigator.pop(ctx, 'choose'),
                icon: Icons.favorite_outline,
              ),
            _textButton(
              excluded ? '撤销排除' : '排除',
              () => Navigator.pop(ctx, 'exclude'),
              icon: Icons.remove_circle_outline,
            ),
          ],
          _textButton(
            d.route ? '移除这站' : '移出清单',
            () => Navigator.pop(ctx, 'remove'),
            icon: Icons.delete_outline,
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        await _edit(place: place);
      case 'manage':
        await managePlace(context, store, place);
        if (mounted) setState(() {});
      case 'up':
        await _move(index, index - 1);
      case 'down':
        await _move(index, index + 1);
      case 'choose':
        await _change(() => d.data['chosen'] = chosen ? null : id);
      case 'exclude':
        await _change(() {
          if (!d.excluded.remove(id)) d.excluded.add(id);
          if (chosen) d.data.remove('chosen');
        });
      case 'remove':
        await _change(() {
          d.ids.remove(id);
          d.checked.remove(id);
          d.excluded.remove(id);
          for (final field in ['names', 'reasons', 'questions']) {
            d.data[field].remove(id);
          }
          if (chosen) d.data.remove('chosen');
        });
    }
  }

  Widget _mode(_Draft d) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Stack(
      children: [
        Positioned.fill(
          top: 3,
          bottom: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xffe4b58e)),
              color: const Color(0xfffae9d9),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: d.route ? Alignment.centerRight : Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: .5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xffc84b20), Color(0xffb83c13)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (final route in [false, true])
              Expanded(
                child: Semantics(
                  selected: d.route == route,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(25),
                    onTap: () {
                      if (d.route == route) return;
                      HapticFeedback.selectionClick();
                      _change(() => d.data['route'] = route);
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        style: serif(
                          19,
                          color: d.route == route ? Colors.white : ink,
                        ),
                        child: Text(
                          route ? '按顺序去' : '选一家',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _progress(int done, int count) {
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 10, 4, 3),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: TweenAnimationBuilder<double>(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  tween: Tween(end: done / count),
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xffc65022),
                    backgroundColor: const Color(0xffeed4ba),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .55,
              ),
              child: Text(
                '已完成 $done/$count',
                style: const TextStyle(color: muted, fontSize: 15, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(_Draft d, Place p, int index, double extent) {
    final itinerary =
        d.route &&
        d.data['itinerary'] == true &&
        const {'north', 'tickets', 'noodles', 'tart', 'willow'}.contains(p.id);
    final visited = d.checked.contains(p.id);
    final excluded = !d.route && d.excluded.contains(p.id);
    final chosen = !d.route && d.data['chosen'] == p.id;
    final name = d.name(p);
    return KeyedSubtree(
      key: ValueKey(p.id),
      child: Column(
        key: _rowKeys.putIfAbsent(p.id, GlobalKey.new),
        children: [
          if (index > 0) _divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    label: '第${index + 1}${d.route ? "站" : "家"}',
                    button: true,
                    child: InkWell(
                      onTap: () => _options(p, index),
                      child: Row(
                        children: [
                          if (itinerary)
                            Art(
                              switch (p.id) {
                                'noodles' => 'bowl',
                                'tart' => 'sweet',
                                'willow' => 'willow',
                                'north' => 'clock',
                                _ => 'tickets',
                              },
                              width: extent * 1.12,
                              height: extent,
                            )
                          else
                            _thumbnail(
                              p.image,
                              number: index + 1,
                              extent: extent,
                            ),
                          if (itinerary)
                            Container(
                              height: 50,
                              width: 1,
                              color: line,
                              margin: const EdgeInsets.only(left: 5),
                            ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  itinerary && d.reason(p).isNotEmpty
                                      ? d.reason(p)
                                      : name,
                                  style: serif(
                                    d.route && !itinerary ? 17 : 19,
                                    color: excluded ? muted : ink,
                                  ),
                                ),
                                if (itinerary || d.reason(p).isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (itinerary)
                                          const Padding(
                                            padding: EdgeInsets.only(
                                              top: 3,
                                              right: 2,
                                            ),
                                            child: Icon(
                                              Icons.place_outlined,
                                              size: 15,
                                              color: muted,
                                            ),
                                          ),
                                        Expanded(
                                          child: Text(
                                            itinerary ? name : d.reason(p),
                                            style: TextStyle(
                                              color: muted,
                                              fontSize: d.route ? 14 : 15,
                                              height: 1.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (chosen)
                                  const Text(
                                    '就这家 · 仅自己可见',
                                    style: TextStyle(color: orange),
                                  ),
                                if (excluded)
                                  _textButton(
                                    '撤销排除',
                                    () =>
                                        _change(() => d.excluded.remove(p.id)),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (d.route)
                  Semantics(
                    checked: visited,
                    child: IconButton(
                      tooltip: '${visited ? "取消到访" : "标为到访"}$name',
                      icon: _check(visited),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _change(() {
                          if (!d.checked.remove(p.id)) d.checked.add(p.id);
                        });
                      },
                    ),
                  ),
                _Handle(
                  index: index,
                  child: IconButton(
                    tooltip: '调整顺序和编辑$name',
                    icon: const Icon(
                      Icons.menu_rounded,
                      color: Color(0xff94705a),
                    ),
                    onPressed: () => _options(p, index),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_origin == null) return;
      // Auto-scroll can move the gap even when the finger stays still.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _updateTarget();
      });
    });
  }

  final _scroll = ScrollController();
  final _rowKeys = <String, GlobalKey>{};
  final _target = ValueNotifier<int?>(null);
  double _displacement = 0;
  int? _origin;

  @override
  void dispose() {
    _scroll.dispose();
    _target.dispose();
    super.dispose();
  }

  // Match the reorderable sliver's midpoint threshold, including variable
  // height rows and scrolling. Only onReorderItem commits the new order.
  void _updateTarget() {
    final from = _origin;
    if (from == null) return;
    final ids = draft.ids;
    final delta = _displacement + _scroll.offset;
    final direction = delta < 0 ? -1 : 1;
    var distance = delta.abs();
    var next = from;
    while (next + direction >= 0 && next + direction < ids.length) {
      final key = _rowKeys[ids[next + direction]];
      final height = key?.currentContext?.size?.height;
      if (height == null || distance < height / 2) break;
      distance -= height;
      next += direction;
    }
    if (_target.value != next) {
      HapticFeedback.selectionClick();
      _target.value = next;
    }
  }

  Widget _lift(Widget child, int index, Animation<double> animation) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, card) {
        final t = reduce ? 0.0 : Curves.easeOut.transform(animation.value);
        return Transform.rotate(
          angle: -.033 * t,
          child: Transform.scale(scale: 1 + .02 * t, child: card),
        );
      },
      child: Material(
        elevation: 7,
        shadowColor: const Color(0x9969371b),
        color: cream,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            Positioned(
              top: -20,
              left: 0,
              right: 0,
              child: Center(
                child: ValueListenableBuilder<int?>(
                  valueListenable: _target,
                  builder: (context, target, _) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xffffebd6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xffedb58d)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      child: Text(
                        '松手放在第 ${(target ?? index) + 1} 位',
                        style: const TextStyle(
                          color: orange,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = draft;
    final places = d.places;
    final count = places.length;
    final done = places.where((p) => d.checked.contains(p.id)).length;
    final visible = d.included.length;
    return LetterPage(
      '本机草稿',
      body: Listener(
        onPointerMove: (event) {
          if (_origin == null) return;
          _displacement += event.delta.dy;
          _updateTarget();
        },
        onPointerCancel: (_) => _origin = null,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.list(
                children: [
                  _heading(
                    context,
                    d.title,
                    [
                      if (d.people.isNotEmpty) '${d.people} 人',
                      d.route ? '$count 站' : '$count 家候选',
                      if (d.route && d.data['itinerary'] == true)
                        '周末小安排'
                      else
                        '${_sourceCount(store, places)} 条链接',
                    ].join(' · '),
                    'plate',
                    edit: () => _edit(),
                  ),
                  const SizedBox(height: 6),
                  _mode(d),
                  if (count > 0 && d.route) _progress(done, count),
                  if (d.versions.isNotEmpty)
                    _textButton(
                      '原分享未变 · 管理分享链接',
                      () => openSharedVersions(context, store, draftId: d.id),
                    ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            if (count > 0)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: DecoratedSliver(
                  decoration: BoxDecoration(
                    color: cream,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xffefddc8),
                      width: .6,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x17492412),
                        offset: Offset(0, 5),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  sliver: SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final available =
                            constraints.viewportMainAxisExtent -
                            constraints.precedingScrollExtent;
                        final extent = _photoExtent(
                          context,
                          count,
                          available,
                          route: d.route,
                        );
                        return SliverReorderableList(
                          itemCount: count,
                          onReorderStart: (index) {
                            _origin = index;
                            _displacement = -_scroll.offset;
                            _target.value = index;
                            HapticFeedback.selectionClick();
                          },
                          onReorderEnd: (_) => _origin = null,
                          onReorderItem: _move,
                          itemBuilder: (ctx, index) =>
                              _row(d, places[index], index, extent),
                          proxyDecorator: _lift,
                        );
                      },
                    ),
                  ),
                ),
              ),
            if (count <= 2 &&
                !d.route &&
                store.current != null &&
                widget.onToday != null)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 22,
                ),
                sliver: SliverToBoxAdapter(
                  child: LetterButton(
                    '继续挑卡',
                    secondary: true,
                    icon: Icons.add,
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onToday!();
                    },
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (count == 0)
              SliverToBoxAdapter(
                child: Text(
                  d.route ? '还没有站点' : '还没有候选',
                  textAlign: TextAlign.center,
                  style: serif(21),
                ),
              ),
          ],
        ),
      ),
      action: _icon('清单操作', Icons.more_horiz, _menu),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (visible == 0) _textButton('添加候选', _add, icon: Icons.add),
          LetterButton(
            visible == 1 && !d.route ? '发去处卡' : '发到群里',
            icon: Icons.send_outlined,
            onPressed: visible == 0
                ? null
                : () async {
                    await pushLetter<void>(
                      context,
                      WeekendPreview(store: store, data: d.data),
                    );
                    if (mounted) setState(() {});
                  },
          ),
          const SizedBox(height: 5),
          Text(
            visible == 0 ? '至少添加一个可分享的候选' : '先预览，再确认发布',
            style: const TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _Handle extends ReorderableDragStartListener {
  const _Handle({required super.index, required super.child});
  @override
  MultiDragGestureRecognizer createRecognizer() =>
      DelayedMultiDragGestureRecognizer(
        delay: const Duration(milliseconds: 180),
      );
}
