part of 'lists.dart';

String _number(int n) => n <= 20 ? String.fromCharCode(0x245f + n) : '$n.';

Future<void> _copy(
  BuildContext context,
  RecordMap snapshot, {
  required bool published,
}) async {
  final items = snapshot['items'] as List;
  final text = [
    '${snapshot["title"]}${published ? " · 第 ${snapshot["version"]} 版" : ""}',
    for (final (index, item) in items.indexed)
      [
        _number(index + 1),
        item['name'],
        if (item['reason'] != '') item['reason'],
      ].join(' '),
  ].join('\n');
  final approved = await pushLetter<bool>(
    context,
    Builder(
      builder: (ctx) => LetterPage(
        '复制编号文字',
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            const Art('mail', height: 102),
            const SizedBox(height: 12),
            LetterPanel(
              padding: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(snapshot['title'], style: serif(27)),
                      ),
                      const SizedBox(width: 8),
                      const LetterSun(),
                    ],
                  ),
                  if (published)
                    Text(
                      '第 ${snapshot["version"]} 版',
                      style: const TextStyle(color: muted),
                    ),
                  for (final (index, item) in items.indexed) ...[
                    if (index > 0) _divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_number(index + 1), style: serif(21)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['name'], style: serif(19)),
                                if (item['reason'] != '')
                                  Text(
                                    item['reason'],
                                    style: const TextStyle(
                                      color: muted,
                                      height: 1.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(child: _divider()),
                      const Art('stamp', width: 98, height: 54),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '发出的文字和截图无法撤回。',
              style: TextStyle(color: muted, fontSize: 15),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        bottom: LetterButton(
          '确认复制',
          icon: Icons.copy,
          onPressed: () => Navigator.pop(ctx, true),
        ),
      ),
    ),
  );
  if (approved != true) return;
  try {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) notice(context, '已复制编号文字');
  } catch (_) {
    if (context.mounted) notice(context, '复制失败，请重试');
  }
}

/// Only the explicitly selected fields below can enter a snapshot. Original
/// share text, notes, local images, selection and visit state stay on device.
class _Projection {
  _Projection(this.draft);
  final _Draft draft;
  final hidden = <String>{};
  final omitted = <String>{};
  final allowed = <String>{};

  bool eligible(String url) =>
      draft.store.demoMode ? url.isNotEmpty : isPublicSource(url);
  bool exposed(String placeId, String clipId) => draft.store.demoMode
      ? !hidden.contains('$placeId/$clipId')
      : allowed.contains('$placeId/$clipId');

  void toggleSource(String placeId, String clipId) {
    final set = draft.store.demoMode ? hidden : allowed;
    final key = '$placeId/$clipId';
    if (!set.remove(key)) set.add(key);
  }

  // The example presents the courtyard view before branch verification.
  bool showCourtyardFirst(Place p) =>
      draft.store.demoMode && p.id == 'courtyard';

  String label(String source, String url) {
    if (draft.store.demoMode) {
      final suffix = switch (Uri.tryParse(url)?.pathSegments.lastOrNull) {
        'A1' => '窗边座位',
        'A2' || 'A4' => '核对分店',
        'A6' => '双人晚饭',
        'A7' => '看院子环境',
        _ => '原帖',
      };
      return '$source · $suffix';
    }
    return Uri.parse(url).host;
  }

  List<Place> get places =>
      draft.included.where((p) => !omitted.contains(p.id)).toList();
  Set<String> get clipIds => selectedClips(places);
  Set<String> selectedClips(Iterable<Place> candidates) => {
    for (final p in candidates.where((p) => !omitted.contains(p.id)))
      for (final c in draft.store.sources(p))
        if (eligible(c.url) && exposed(p.id, c.id)) c.id,
  };

  RecordMap snapshot() {
    final items = <RecordMap>[];
    for (final p in places) {
      final clips = draft.store.sources(p);
      final seen = <String>{};
      items.add({
        'name': draft.name(p),
        'reason': hidden.contains('reason/${p.id}') ? '' : draft.reason(p),
        'question': hidden.contains('question/${p.id}')
            ? ''
            : draft.question(p),
        'image': draft.store.demoMode ? p.image : '',
        'sources': [
          for (final c in showCourtyardFirst(p) ? clips.reversed : clips)
            if (eligible(c.url) && exposed(p.id, c.id) && seen.add(c.url))
              {'label': label(c.source, c.url), 'url': c.url},
        ],
      });
    }
    return {
      'title': draft.fullTitle,
      'mode': draft.route ? 'route' : 'choice',
      'version': draft.versions.length + 1,
      'items': items,
    };
  }
}

Future<void> openExample(BuildContext context) =>
    pushLetter<void>(context, WeekendReader.example());

class WeekendReader extends StatefulWidget {
  const WeekendReader({
    super.key,
    required this.snapshot,
    this.demo = false,
    this.preview = true,
  });
  factory WeekendReader.example() {
    final store = WeekendStore.demo(all: true);
    final d = _Draft(newWeekendDraft(store, store.candidates), store);
    return WeekendReader(
      snapshot: _Projection(d).snapshot(),
      demo: true,
      preview: false,
    );
  }
  final RecordMap snapshot;
  final bool demo;
  final bool preview;
  @override
  State<WeekendReader> createState() => _ReaderState();
}

Widget _sharePhoto(BuildContext context, String image) {
  final width = MediaQuery.sizeOf(context).width;
  final large = MediaQuery.textScalerOf(context).scale(16) > 20;
  final size = large || width < 355 ? 60.0 : (width * .30).clamp(84.0, 132.0);
  return Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Photo(image, width: size, height: size, radius: 13),
  );
}

class _ReaderState extends State<WeekendReader> {
  final expanded = <int>{};

  Widget _item(int index, RecordMap item) {
    final sources = item['sources'] as List;
    final open = expanded.contains(index);
    final name = item['name'];
    final spoken =
        '第${index + 1}${widget.snapshot['mode'] == 'route' ? '站' : '家'}，$name';
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    final title = Text(
      '${_number(index + 1)} $name',
      style: serif(20),
      semanticsLabel: spoken,
    );
    final picture = item['image'] == ''
        ? null
        : _sharePhoto(context, item['image']);
    final lines = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (large && picture != null)
          Row(
            children: [
              picture,
              Expanded(child: title),
            ],
          )
        else
          title,
        const SizedBox(height: 4),
        for (final field in ['reason', 'question'])
          if (item[field] != '')
            Text(
              item[field],
              style: const TextStyle(fontSize: 16, height: 1.44, color: muted),
            ),
        if (sources.isNotEmpty)
          Semantics(
            expanded: open,
            label: '$spoken，${sources.length} 条依据',
            child: TextButton.icon(
              iconAlignment: IconAlignment.end,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                foregroundColor: orange,
              ),
              icon: Icon(
                open ? Icons.expand_less : Icons.expand_more,
                size: 22,
              ),
              label: Text(
                '${open ? "收起依据" : "看依据"} · ${sources.length}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => setState(() {
                if (!expanded.remove(index)) expanded.add(index);
              }),
            ),
          ),
      ],
    );
    final evidence = Column(
      children: [
        if (open)
          for (final source in sources)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Material(
                color: const Color(0x12db754a),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: line),
                ),
                child: ListTile(
                  minTileHeight: 48,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: Icon(
                    source['label'].contains('大众点评')
                        ? Icons.place_outlined
                        : Icons.eco_outlined,
                    color: muted,
                  ),
                  title: Text(
                    source['label'],
                    style: const TextStyle(
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.north_east,
                    color: orange,
                    size: 22,
                  ),
                  onTap: () =>
                      openSource(context, source['url'], demo: widget.demo),
                ),
              ),
            ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LetterPanel(
        padding: 11,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (!large && picture != null) picture,
                Expanded(child: lines),
              ],
            ),
            if (MediaQuery.disableAnimationsOf(context))
              evidence
            else
              AnimatedSize(
                duration: const Duration(milliseconds: 160),
                alignment: Alignment.topCenter,
                curve: Curves.easeOut,
                child: evidence,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.snapshot['items'] as List;
    return LetterPage(
      widget.preview ? '朋友看到的内容' : '示例 · 只读',
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _heading(
            context,
            widget.snapshot['title'],
            widget.snapshot['mode'] == 'route'
                ? '按编号依次出发'
                : items.length == 1
                ? '这次的去处'
                : '看中哪家，回群说编号就好',
            'plate',
          ),
          for (final (i, item) in items.indexed) _item(i, item),
          Text(
            widget.demo ? '示例中的店铺和出处均为虚构。' : '持链接的人都可看，可转发，发布后 7 天失效。',
            style: const TextStyle(color: muted),
          ),
        ],
      ),
    );
  }
}

class WeekendPreview extends StatefulWidget {
  const WeekendPreview({
    super.key,
    required this.store,
    required this.data,
    this.publisher,
  });
  final WeekendStore store;
  final RecordMap data;
  final WeekendPublisher? publisher;
  @override
  State<WeekendPreview> createState() => _PreviewState();
}

class _PreviewState extends State<WeekendPreview> {
  late final draft = _Draft(widget.data, widget.store);
  late final projection = _Projection(draft);
  late final publisher = widget.publisher ?? WeekendPublisher();
  bool busy = false;
  bool confirmed = false;
  late bool more = !widget.store.demoMode;
  String error = '';

  void _toggle(VoidCallback change) => setState(() {
    change();
    confirmed = false;
    error = '';
  });

  Future<void> _publish() async {
    if (busy || !confirmed || projection.places.isEmpty) return;
    setState(() {
      busy = true;
      error = '';
    });
    final current = projection.snapshot();
    // A response may have been lost even across a restart. A confirmed,
    // unchanged retry uses its original key and version number.
    final pending = draft.versions.where((v) {
      if (v['expires'] != null || v['key'] == null) return false;
      final old = v['snapshot'] as RecordMap;
      return jsonEncode({...current, 'version': old['version']}) ==
          jsonEncode(old);
    }).firstOrNull;
    final data =
        pending ??
        <String, dynamic>{
          'id': const Uuid().v4(),
          'draftId': draft.id,
          'clipIds': projection.clipIds.toList(),
          'key': publisher.newKey(),
          'snapshot': current,
          'revoked': false,
        };
    if (pending == null) {
      widget.store.versions.insert(0, data);
      try {
        // Don't send anything until the device holds a durable management key.
        await widget.store.save();
      } catch (_) {
        widget.store.versions.remove(data);
        if (mounted) {
          setState(() {
            busy = false;
            error = '本机保存失败，没有上传，请重试';
          });
        }
        return;
      }
    }
    final issue = await _resolve(
      widget.store,
      publisher,
      data,
      retry: pending != null,
    );
    if (!mounted) return;
    final saved = widget.store.versions.firstWhere(
      (v) => v['id'] == data['id'],
    );
    final page = WeekendVersion(
      store: widget.store,
      publisher: publisher,
      data: saved,
      issue: issue,
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    Navigator.of(context).pushReplacement<void, void>(
      reduce
          ? PageRouteBuilder(
              pageBuilder: (_, _, _) => page,
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            )
          : MaterialPageRoute(builder: (_) => page),
    );
  }

  Widget _toggleRow(
    String text,
    bool checked,
    VoidCallback action, {
    IconData? icon,
    bool verification = false,
    bool title = false,
    StateSetter? refresh,
  }) {
    return Semantics(
      checked: checked,
      button: true,
      child: InkWell(
        onTap: () {
          if (verification) {
            setState(action);
          } else {
            _toggle(action);
            refresh?.call(() {});
          }
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: muted),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  text,
                  style: title
                      ? serif(18)
                      : TextStyle(
                          fontSize: 16,
                          color: icon == null ? muted : ink,
                          height: 1.4,
                        ),
                ),
              ),
              const SizedBox(width: 8),
              _check(checked),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entry(Place place, {StateSetter? refresh}) {
    final id = place.id;
    final index = projection.places.indexOf(place);
    final clips = widget.store.sources(place);
    final ordered = projection.showCourtyardFirst(place)
        ? clips.reversed
        : clips;
    final eligible = ordered.where((c) => projection.eligible(c.url)).toList();
    final fields = {
      'reason': draft.reason(place),
      'question': draft.question(place),
    };
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _toggleRow(
          '${index == -1 ? "不公开" : _number(index + 1)} ${draft.name(place)}',
          index != -1,
          () {
            if (!projection.omitted.remove(id)) projection.omitted.add(id);
          },
          title: true,
          refresh: refresh,
        ),
        if (index != -1)
          for (final entry in fields.entries)
            if (entry.value.isNotEmpty)
              _toggleRow(
                entry.value,
                !projection.hidden.contains('${entry.key}/$id'),
                () {
                  final key = '${entry.key}/$id';
                  if (!projection.hidden.remove(key)) {
                    projection.hidden.add(key);
                  }
                },
                refresh: refresh,
              ),
        if (refresh != null && index != -1)
          Wrap(
            spacing: 8,
            children: [
              for (final clip in eligible)
                Semantics(
                  checked: projection.exposed(id, clip.id),
                  label: projection.label(clip.source, clip.url),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 48),
                      foregroundColor: ink,
                    ),
                    onPressed: () {
                      _toggle(() => projection.toggleSource(id, clip.id));
                      refresh(() {});
                    },
                    icon: Icon(
                      projection.exposed(id, clip.id)
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: orange,
                      size: 21,
                    ),
                    label: Text(
                      clip.source,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LetterPanel(
            padding: 10,
            child: Row(
              children: [
                if (widget.store.demoMode) _sharePhoto(context, place.image),
                Expanded(child: rows),
              ],
            ),
          ),
          if (refresh == null && index != -1 && clips.isNotEmpty) ...[
            const SizedBox(height: 10),
            if (eligible.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                child: Row(
                  children: [
                    Flexible(child: Text('公开依据', style: serif(21))),
                    const SizedBox(width: 12),
                    Expanded(child: _divider()),
                    const Art('stamp', width: 106, height: 53),
                  ],
                ),
              ),
            if (eligible.isNotEmpty)
              LetterPanel(
                padding: 10,
                child: Column(
                  children: [
                    for (final clip in eligible) ...[
                      if (clip != eligible.first) _divider(),
                      _toggleRow(
                        widget.store.demoMode
                            ? projection.label(clip.source, clip.url)
                            : clip.url,
                        projection.exposed(id, clip.id),
                        () => projection.toggleSource(id, clip.id),
                        icon: switch (clip.source) {
                          '小红书' => Icons.menu_book_outlined,
                          '大众点评' => Icons.location_on_outlined,
                          'B站' => Icons.ondemand_video_outlined,
                          _ => Icons.link,
                        },
                      ),
                    ],
                  ],
                ),
              ),
            if (eligible.length < clips.length)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  '已过滤缺少网址或不适合公开的出处。',
                  style: TextStyle(color: muted),
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _reviewOthers(List<Place> places) {
    pushLetter<void>(
      context,
      StatefulBuilder(
        builder: (ctx, refresh) {
          final count = projection.selectedClips(places).length;
          return LetterPage(
            '发布预览',
            body: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _heading(
                  ctx,
                  '其余 ${places.length} ${draft.route ? "站" : "家"}',
                  '已选 $count 条公开依据',
                  'stamp',
                ),
                for (final p in places) _entry(p, refresh: refresh),
              ],
            ),
            bottom: LetterButton(
              '完成核对',
              icon: Icons.check_circle_outline,
              onPressed: () => Navigator.pop(ctx),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = draft.included;
    final visible = projection.places;
    final snapshot = projection.snapshot();
    final valid =
        visible.isNotEmpty &&
        isSafeName(draft.title) &&
        (snapshot['items'] as List).every(
          (item) =>
              isSafeName(item['name']) &&
              [
                'reason',
                'question',
              ].every((f) => item[f] == '' || isSafeName(item[f])),
        );
    final tooMany = visible.length > 200;
    final canPublish =
        !widget.store.demoMode && publisher.configured && !tooMany;
    return PopScope(
      canPop: !busy,
      child: AbsorbPointer(
        absorbing: busy,
        child: LetterPage(
          '',
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _heading(
                context,
                '发布预览',
                '${visible.length} ${draft.route ? "站" : "家候选"} · ${projection.clipIds.length} 条公开依据',
                'mail',
              ),
              if (places.isNotEmpty) _entry(places.first),
              if (places.length > 1)
                LetterPanel(
                  padding: 4,
                  child: ListTile(
                    minTileHeight: 48,
                    title: Text(
                      more
                          ? '收起其余候选'
                          : '其余 ${places.length - 1} ${draft.route ? "站" : "家"}',
                      style: serif(18),
                    ),
                    trailing: Icon(
                      widget.store.demoMode
                          ? Icons.chevron_right
                          : more
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: ink,
                    ),
                    onTap: () {
                      if (widget.store.demoMode) {
                        _reviewOthers(places.skip(1).toList());
                      } else {
                        setState(() => more = !more);
                      }
                    },
                  ),
                ),
              if (more) ...[
                const SizedBox(height: 12),
                for (final p in places.skip(1)) _entry(p),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x14db754a),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: line),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_outline, color: muted, size: 26),
                    SizedBox(width: 18),
                    SizedBox(
                      height: 46,
                      child: VerticalDivider(width: 1, color: line),
                    ),
                    SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        '持链接的人都可看\n可转发，7 天后失效\n私人备注不会公开',
                        style: TextStyle(color: ink, fontSize: 15, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(draft.fullTitle, style: serif(21)),
              const SizedBox(height: 6),
              const Text(
                '勾选要公开的店名、理由、问题和出处',
                style: TextStyle(color: muted, fontSize: 15),
              ),
              if (!valid)
                Text(
                  visible.isEmpty ? '请选择至少一个去处' : '标题或公开字段可能含有私密信息，请先修改或取消勾选。',
                  style: const TextStyle(color: orange),
                ),
              if (valid) ...[
                _textButton(
                  '查看朋友看到的内容',
                  () => pushLetter<void>(
                    context,
                    WeekendReader(
                      snapshot: snapshot,
                      demo: widget.store.demoMode,
                    ),
                  ),
                ),
                if (canPublish)
                  _textButton(
                    '复制编号文字',
                    () => _copy(context, snapshot, published: false),
                    icon: Icons.copy,
                  ),
              ],
              if (!canPublish)
                Text(
                  widget.store.demoMode
                      ? '示例仅供本机预览，不能发布。'
                      : tooMany
                      ? '一次最多发布 200 个去处。可减少勾选，或复制编号文字。'
                      : '暂未配置发布服务，可以先复制编号文字。',
                  style: const TextStyle(color: muted),
                )
              else if (valid)
                _toggleRow('已核对分店和全部公开内容', confirmed, () {
                  confirmed = !confirmed;
                }, verification: true),
            ],
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error.isNotEmpty)
                Text(error, style: const TextStyle(color: orange)),
              if (!canPublish && valid)
                LetterButton(
                  '复制编号文字',
                  icon: Icons.copy,
                  onPressed: () => _copy(context, snapshot, published: false),
                )
              else
                LetterButton(
                  busy ? '正在确认链接是否生成' : '确认发布',
                  icon: Icons.send_outlined,
                  onPressed: canPublish && valid && confirmed && !busy
                      ? _publish
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String> _resolve(
  WeekendStore store,
  WeekendPublisher publisher,
  RecordMap record, {
  required bool retry,
}) async {
  try {
    final key = record['key'] as String;
    final existing = retry ? await publisher.lookup(key) : null;
    final receipt =
        existing ?? await publisher.publish(key, record['snapshot']);
    record['url'] = receipt.url;
    record['expires'] = receipt.expiresAt.toUtc().toIso8601String();
    record['revoked'] = !receipt.active;
    if (!receipt.active) record.remove('key');
    await store.save();
    return '';
  } on PublishException catch (e) {
    return e.message;
  } catch (_) {
    return '尚未确认链接状态，请重试。';
  }
}

DateTime? _expiry(RecordMap data) =>
    DateTime.tryParse(data['expires'] ?? '')?.toLocal();
String _status(RecordMap data, DateTime now) {
  final expiry = _expiry(data);
  if (expiry != null && !now.isBefore(expiry)) {
    return data['key'] == null ? '链接已到期' : '已到预计失效时间';
  }
  if (data['revoked'] == true) return '链接已撤回';
  return expiry == null ? '待确认发布结果' : '链接已生成';
}

/// Device time is only a cue to check. Never discard management access
/// on a local clock change, transport error, or missing server response.
Future<void> _verifyExpiry(WeekendStore store, WeekendPublisher service) async {
  if (!service.configured) return;
  for (final record in [...store.versions]) {
    final expires = _expiry(record);
    final key = record['key'];
    if (expires == null || key == null || expires.isAfter(store.now)) continue;
    try {
      final receipt = await service.lookup(key);
      if (receipt == null ||
          receipt.active ||
          record['key'] != key ||
          record['url'] != receipt.url) {
        continue;
      }
      record.remove('key');
      record['revoked'] = true;
      await store.save();
    } catch (_) {
      // Retry the next time the management page opens.
      return;
    }
  }
}

Future<void> openSharedVersions(
  BuildContext context,
  WeekendStore store, {
  String? draftId,
  WeekendPublisher? publisher,
}) {
  final service = publisher ?? WeekendPublisher();
  unawaited(_verifyExpiry(store, service));
  return pushLetter<void>(
    context,
    ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final entries = store.versions.where(
          (v) => draftId == null || v['draftId'] == draftId,
        );
        return LetterPage(
          '分享管理',
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (entries.isEmpty)
                const Text(
                  '还没有生成分享链接',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 16),
                ),
              for (final data in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LetterPanel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${data["snapshot"]["title"]} · 第 ${data["snapshot"]["version"]} 版',
                        style: serif(17),
                      ),
                      subtitle: Text(
                        _status(data, store.now),
                        style: const TextStyle(color: muted),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => pushLetter<void>(
                        ctx,
                        WeekendVersion(
                          store: store,
                          publisher: service,
                          data: data,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class WeekendVersion extends StatefulWidget {
  const WeekendVersion({
    super.key,
    required this.store,
    required this.publisher,
    required this.data,
    this.issue = '',
  });
  final WeekendStore store;
  final WeekendPublisher publisher;
  final RecordMap data;
  final String issue;
  @override
  State<WeekendVersion> createState() => _VersionState();
}

class _VersionState extends State<WeekendVersion> {
  bool busy = false;
  late String issue = widget.issue;
  Timer? timer;
  RecordMap get data =>
      widget.store.versions.firstWhere((v) => v['id'] == widget.data['id']);
  RecordMap get snapshot => data['snapshot'];

  @override
  void initState() {
    super.initState();
    _scheduleExpiry();
  }

  void _scheduleExpiry() {
    timer?.cancel();
    final expiry = _expiry(data);
    if (expiry == null || !expiry.isAfter(widget.store.now)) return;
    timer = Timer(expiry.difference(widget.store.now), () async {
      if (mounted) setState(() {});
      await _verifyExpiry(widget.store, widget.publisher);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _retry() async {
    if (busy) return;
    setState(() {
      busy = true;
      issue = '';
    });
    final result = await _resolve(
      widget.store,
      widget.publisher,
      data,
      retry: true,
    );
    if (!mounted) return;
    _scheduleExpiry();
    setState(() {
      busy = false;
      issue = result;
    });
  }

  Future<void> _revoke() async {
    if (busy) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final confirmed = await sheet<bool>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: -.55,
                child: const Icon(
                  Icons.link_off_rounded,
                  color: orange,
                  size: 54,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: CloseButton(onPressed: () => Navigator.pop(ctx, false)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('撤回这条链接？', style: serif(26), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            '第 ${snapshot["version"]} 版将无法再次打开。\n已加载的页面、文字和截图无法收回。',
            style: const TextStyle(fontSize: 16, height: 1.5, color: muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          LetterButton('确认撤回', onPressed: () => Navigator.pop(ctx, true)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (data['key'] == null) {
      setState(() {});
      return;
    }
    setState(() {
      busy = true;
      issue = '';
    });
    try {
      await widget.publisher.revoke(data['key']);
      data['revoked'] = true;
      data.remove('key');
      await widget.store.save();
    } on PublishException catch (e) {
      issue = e.message;
    } catch (_) {
      issue = '撤回状态尚未保存，请重试。';
    }
    if (mounted) setState(() => busy = false);
  }

  String? get _readerUrl {
    final url = data['url'];
    if (url is! String ||
        url.isEmpty ||
        data['revoked'] == true ||
        _expiry(data)?.isAfter(widget.store.now) != true) {
      return null;
    }
    return url;
  }

  Future<void> _copyLink() async {
    final url = _readerUrl;
    if (url == null) return setState(() {});
    try {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) notice(context, '已复制链接，可粘贴到微信');
    } catch (_) {
      if (mounted) notice(context, '复制失败，请重试');
    }
  }

  Future<void> _share(BuildContext ctx) async {
    final url = _readerUrl;
    if (url == null) return setState(() {});
    final box = ctx.findRenderObject() as RenderBox;
    final intro = snapshot['mode'] == 'route'
        ? '按顺序去'
        : snapshot['items'].length == 1
        ? '这次的去处'
        : '看中哪家，回群说编号就好';
    final text =
        '${snapshot["title"]} · 第 ${snapshot["version"]} 版\n$intro\n$url';
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: text,
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (result.status != ShareResultStatus.unavailable) return;
    } catch (_) {
      // The platform may fail to present the share sheet.
    }
    if (mounted) notice(context, '暂时无法调起分享，请复制链接');
  }

  @override
  Widget build(BuildContext context) {
    final expiry = _expiry(data);
    final active =
        expiry != null &&
        expiry.isAfter(widget.store.now) &&
        data['revoked'] != true;
    final count = (snapshot['items'] as List).length;
    final route = snapshot['mode'] == 'route';
    return PopScope(
      canPop: !busy,
      child: LetterPage(
        '分享管理',
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            const SizedBox(height: 20),
            Art(
              active ? 'check' : 'mail',
              height: (MediaQuery.sizeOf(context).height * .32).clamp(
                126.0,
                310.0,
              ),
            ),
            Text(
              _status(data, widget.store.now),
              textAlign: TextAlign.center,
              style: serif(35),
            ),
            const SizedBox(height: 14),
            Text(
              snapshot['title'],
              textAlign: TextAlign.center,
              style: serif(22),
            ),
            const SizedBox(height: 6),
            Text(
              '$count ${route ? "站" : "家候选"} · 第 ${snapshot["version"]} 版',
              style: const TextStyle(fontSize: 17, color: muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            if (expiry != null && data['revoked'] != true) ...[
              _divider(),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.schedule_outlined, size: 20, color: muted),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${DateFormat("yyyy 年 M 月 d 日 HH:mm:ss").format(expiry)} 失效',
                      style: const TextStyle(fontSize: 16, color: muted),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            if (issue.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  issue,
                  style: const TextStyle(color: orange, fontSize: 16),
                ),
              ),
            if (_readerUrl != null)
              Builder(
                builder: (ctx) => LetterButton(
                  '分享链接',
                  icon: Icons.ios_share,
                  onPressed: busy ? null : () => _share(ctx),
                ),
              ),
            if (expiry == null)
              LetterButton(
                busy ? '正在确认链接是否生成' : '查询并重试',
                onPressed: busy ? null : _retry,
              ),
            if (active || expiry == null) ...[
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final paired =
                      _readerUrl != null &&
                      constraints.maxWidth >=
                          120 + 12 * MediaQuery.textScalerOf(context).scale(18);
                  final width = paired
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (_readerUrl != null)
                        SizedBox(
                          width: width,
                          child: LetterButton(
                            '复制链接',
                            secondary: true,
                            icon: Icons.link,
                            onPressed: busy ? null : _copyLink,
                          ),
                        ),
                      SizedBox(
                        width: width,
                        child: LetterButton(
                          '复制编号文字',
                          secondary: true,
                          icon: Icons.copy,
                          onPressed: busy
                              ? null
                              : () =>
                                    _copy(context, snapshot, published: active),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              _textButton(
                '查看本版内容',
                () => pushLetter<void>(
                  context,
                  WeekendReader(
                    snapshot: snapshot,
                    demo: widget.store.demoMode,
                  ),
                ),
              ),
            ],
            if (expiry != null &&
                data['key'] != null &&
                data['revoked'] != true) ...[
              _divider(),
              const SizedBox(height: 8),
              _textButton(busy ? '正在撤回' : '撤回链接', busy ? null : _revoke),
            ],
          ],
        ),
      ),
    );
  }
}
