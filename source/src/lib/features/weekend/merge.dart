import 'package:flutter/material.dart' hide Clip;
import 'store.dart';
import 'kit.dart';
import 'intake.dart' show validLink;

Future<bool> reviewMerge(
  BuildContext context,
  WeekendStore store,
  Place anchor,
  List<Place> related,
) async {
  final list = [anchor, ...related];
  final existing = list.where(store.candidates.contains).firstOrNull;
  final target = existing ?? anchor;
  final others = list.where((e) => e != target).toList();
  if (others.isEmpty) return false;
  final selected = others.toSet();
  bool saving = false;
  bool collapsed = false;
  final baseIds = {...target.clipIds};
  String? failure;
  final result = await pushLetter<bool>(
    context,
    StatefulBuilder(
      builder: (ctx, update) {
        Future<void> commit(bool merge) async {
          if (saving) return;
          update(() {
            saving = true;
            failure = null;
          });
          try {
            if (merge) {
              // Resolve the same IDs again after a failed write restored the store.
              final current = store.byId(target.id);
              final incoming = selected
                  .map((p) => store.byId(p.id))
                  .whereType<Place>()
                  .toList();
              if (current == null || incoming.length != selected.length) {
                throw StateError('资料已变更');
              }
              await store.combine(current, incoming);
            } else {
              for (final (index, p) in list.indexed) {
                for (final other in list.skip(index + 1)) {
                  final pair = WeekendStore.pair(p, other);
                  if (!store.ignoredPairs.contains(pair)) {
                    store.ignoredPairs.add(pair);
                  }
                }
              }
              await store.save();
            }
            if (!ctx.mounted) return;
            if (merge && !MediaQuery.disableAnimationsOf(ctx)) {
              update(() => collapsed = true);
            } else {
              Navigator.pop(ctx, merge);
            }
          } catch (_) {
            if (ctx.mounted) {
              update(() {
                saving = false;
                failure = '保存失败，请重试';
              });
            }
          }
        }

        final targetInfo = store.sources(target);
        final reduced = MediaQuery.disableAnimationsOf(ctx);
        final compact =
            MediaQuery.textScalerOf(ctx).scale(16) > 21 ||
            MediaQuery.sizeOf(ctx).width < 350;
        final count = {...baseIds, ...selected.expand((p) => p.clipIds)}.length;
        final supplement = existing != null;
        final heading = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text('是同一家店吗？', style: serif(31))),
            if (!compact && !supplement) const LetterSun(),
            if (supplement) ...[
              CloseButton(onPressed: () => Navigator.pop(ctx)),
            ],
          ],
        );

        Widget sourceLine(Clip c, Place p, {bool fixed = false}) {
          final name = c.title == c.source ? p.name : c.title;
          final details = [
            if (supplement || name != target.name) name,
            if (p.address.isNotEmpty && p.address != target.address) p.address,
            if (!supplement && name == target.name) dateKey(c.created),
          ];
          return InkWell(
            onTap: () => openSource(ctx, c.url, demo: store.demoMode),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(
                children: [
                  if (fixed)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.check_circle, color: orange),
                    ),
                  if (supplement && !compact) ...[
                    Photo(c.image, width: 105, height: 72, radius: 9),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(c.source, style: serif(18)),
                        Text(
                          details.join(' · '),
                          style: const TextStyle(color: muted, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.north_east, size: 16, color: muted),
                ],
              ),
            ),
          );
        }

        Widget incoming(Place p) {
          final clips = store.sources(p);
          final tick = Checkbox(
            shape: const CircleBorder(),
            value: selected.contains(p),
            semanticLabel:
                '合并 ${p.name}，${clips.map((c) => c.source).join('、')}',
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onChanged: (value) => update(() {
              if (value == true) {
                selected.add(p);
              } else {
                selected.remove(p);
              }
            }),
          );
          final row = Row(
            children: [
              if (!supplement) tick,
              Expanded(
                child: Column(
                  children: [for (final c in clips) sourceLine(c, p)],
                ),
              ),
              if (supplement) tick,
            ],
          );
          final panel = supplement
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LetterPanel(padding: 9, child: row),
                )
              : Column(children: [const Divider(), row]);
          if (reduced || !selected.contains(p)) return panel;
          return TweenAnimationBuilder<double>(
            key: ValueKey('merge-${p.id}'),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            tween: Tween(begin: 1, end: collapsed ? 0 : 1),
            onEnd: () {
              if (collapsed && p == selected.first && ctx.mounted) {
                Navigator.pop(ctx, true);
              }
            },
            builder: (_, value, child) => ClipRect(
              child: Align(
                heightFactor: value,
                alignment: Alignment.topCenter,
                child: Opacity(opacity: value, child: child),
              ),
            ),
            child: panel,
          );
        }

        final content = SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              if (supplement) ...[
                const Text('核对分店，再把资料放在一起', style: TextStyle(color: muted)),
                const SizedBox(height: 16),
                LetterPanel(
                  padding: 12,
                  child: Row(
                    children: [
                      if (!compact) ...[
                        Photo(target.image, width: 126, height: 146),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(target.name, style: serif(20)),
                            if (target.address.isNotEmpty)
                              Text(
                                target.address,
                                style: const TextStyle(color: muted),
                              ),
                            for (final c in targetInfo.where(
                              (c) => baseIds.contains(c.id),
                            ))
                              InkWell(
                                onTap: () => openSource(
                                  ctx,
                                  c.url,
                                  demo: store.demoMode,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      baseIds.length == 1
                                          ? '这周末已留 · 1 条依据 ↗'
                                          : '${c.source} · ${c.title} ↗',
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (!compact)
                              const Align(
                                alignment: Alignment.centerRight,
                                child: Art('stamp', width: 98, height: 54),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  '新存的 ${others.expand((p) => p.clipIds).length} 条',
                  style: serif(21),
                ),
                const SizedBox(height: 12),
                for (final p in others) incoming(p),
              ] else ...[
                _PairPhotos(target.image, others.first.image),
                Text(target.name, style: serif(25)),
                if (target.address.isNotEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: muted,
                        size: 19,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          target.address,
                          style: const TextStyle(color: muted),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
                LetterPanel(
                  padding: 10,
                  child: Column(
                    children: [
                      for (final c in targetInfo.where(
                        (c) => baseIds.contains(c.id),
                      ))
                        sourceLine(c, target, fixed: true),
                      for (final p in others) incoming(p),
                    ],
                  ),
                ),
              ],
              if (target.question.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xfff9e9c8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.help_outline, color: muted, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '待核实 · ${target.question}',
                          style: const TextStyle(color: muted),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
        final footer = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                selected.isEmpty
                    ? '请选择要合并的资料'
                    : !supplement
                    ? '合并后，$count 条资料放在一张卡里'
                    : '合并后仍是 1 家，共 $count 条依据',
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted),
              ),
            ),
            const SizedBox(height: 12),
            if (failure != null)
              Semantics(
                liveRegion: true,
                child: Text(failure!, style: const TextStyle(color: orange)),
              ),
            LetterButton(
              saving
                  ? '正在保存'
                  : supplement
                  ? '补到这家'
                  : '合为一家',
              icon: supplement
                  ? Icons.bookmark_add_outlined
                  : Icons.filter_none,
              onPressed: selected.isEmpty ? null : () => commit(true),
            ),
            TextButton(
              onPressed: () => commit(false),
              child: const Text('分开保留', style: TextStyle(color: muted)),
            ),
          ],
        );
        return PopScope(
          canPop: !saving,
          child: AbsorbPointer(
            absorbing: saving,
            child: !supplement
                ? LetterPage('', body: content, bottom: footer)
                : Scaffold(
                    body: Paper(
                      child: SafeArea(
                        child: Column(
                          children: [
                            Expanded(child: content),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                              child: footer,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        );
      },
    ),
  );
  return result == true;
}

class _PairPhotos extends StatelessWidget {
  const _PairPhotos(this.first, this.second);
  final String first, second;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final height = (MediaQuery.sizeOf(context).height * .305).clamp(
      180.0,
      292.0,
    );
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final side in [-1, 1])
            Align(
              alignment: Alignment(side * .9, side * .28),
              child: Transform.rotate(
                angle: reduced ? 0 : side * .105,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: side == 1
                        ? const Color(0xffefc19d)
                        : const Color(0xffb7b58f),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: LetterPanel(
                      padding: 7,
                      child: Photo(
                        side < 0 ? first : second,
                        width: MediaQuery.sizeOf(context).width * .43,
                        height: height * .71,
                        radius: 8,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const Positioned(
            right: 0,
            bottom: 0,
            child: Art('stamp', width: 110, height: 67),
          ),
        ],
      ),
    );
  }
}

Future<void> managePlace(
  BuildContext context,
  WeekendStore store,
  Place place,
) async {
  await pushLetter<void>(context, _PlaceEditor(store, place));
}

class _PlaceEditor extends StatefulWidget {
  const _PlaceEditor(this.store, this.place);
  final WeekendStore store;
  final Place place;
  @override
  State<_PlaceEditor> createState() => _PlaceEditorState();
}

class _PlaceEditorState extends State<_PlaceEditor> {
  WeekendStore get store => widget.store;
  Place get place => store.byId(widget.place.id) ?? widget.place;
  late final name = TextEditingController(text: place.name);
  late final address = TextEditingController(text: place.address);
  late final why = TextEditingController(text: place.reason);
  late final question = TextEditingController(text: place.question);
  final link = TextEditingController();
  late bool destination = place.destination;
  bool busy = false;
  String? error;

  // The push future resolves as soon as pop starts, while text fields are
  // still mounted for the outgoing transition. Their state owns the controls.
  @override
  void dispose() {
    for (final c in [name, address, why, question, link]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _commit(
    Future<void> Function() change, {
    bool close = false,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await change();
      if (!mounted) return;
      if (close) {
        Navigator.pop(context);
      } else {
        setState(() => busy = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = '保存失败，请重试';
        });
      }
    }
  }

  Future<void> _save() async {
    final clip = store.sources(place).firstOrNull;
    if (clip == null || store.byId(place.id) == null) {
      setState(() => error = '找不到这条资料，请返回重试');
      return;
    }
    if (!isSafeName(name.text)) {
      setState(() => error = '请填入简短名称，不要包含网址、口令或密码');
      return;
    }
    final newUrl = link.text.trim();
    final fill = clip.url.isEmpty && newUrl.isNotEmpty;
    if (fill && !validLink(newUrl)) {
      setState(() => error = '请填写完整的 http 或 https 网址');
      return;
    }
    if (fill && store.byUrl(newUrl) != null) {
      setState(() => error = '这条链接已经收藏过了');
      return;
    }
    await _commit(() async {
      if (fill) {
        clip.url = newUrl;
        clip.source = identifySource(clip.url);
      }
      place
        ..name = name.text.trim()
        ..address = address.text.trim()
        ..reason = why.text.trim()
        ..question = question.text.trim()
        ..destination = destination;
      if (place.clipIds.length == 1 && store.owner(clip) == place) {
        clip.title = place.name;
        clip.edited = true;
      }
      await store.save();
    }, close: true);
  }

  Future<void> _link() async {
    final choices = store.clips.where(
      (e) => !e.trash && !place.clipIds.contains(e.id),
    );
    final pick = await sheet<Clip>(
      context,
      (ctx) => Column(
        children: [
          if (choices.isEmpty) const Text('没有其他可关联的收藏'),
          for (final item in choices)
            ListTile(
              leading: Photo(item.image, width: 56, height: 56, radius: 9),
              title: Text(item.title),
              subtitle: Text(item.source),
              onTap: () => Navigator.pop(ctx, item),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
        ],
      ),
    );
    if (!mounted || pick == null || place.clipIds.contains(pick.id)) return;
    await _commit(() async {
      place.clipIds.add(pick.id);
      await store.save();
    });
  }

  @override
  Widget build(BuildContext context) {
    final clips = store.sources(place);
    return PopScope(
      canPop: !busy,
      child: AbsorbPointer(
        absorbing: busy,
        child: LetterPage(
          '管理依据',
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Photo(place.image, width: 84, height: 84),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.name, style: serif(22)),
                        const SizedBox(height: 4),
                        Text(
                          '${clips.length} 条依据',
                          style: const TextStyle(color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              for (final (control, label) in [
                (name, '名称'),
                if (clips.firstOrNull?.url.isEmpty == true) (link, '补充网址'),
                (address, '分店地址'),
                (why, '为什么想去'),
                (question, '想核实的问题'),
              ]) ...[
                TextField(
                  key: ValueKey(label),
                  controller: control,
                  keyboardType: control == link
                      ? TextInputType.url
                      : TextInputType.text,
                  decoration: InputDecoration(labelText: label),
                ),
                const SizedBox(height: 12),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: orange,
                value: destination,
                onChanged: (v) => setState(() => destination = v),
                title: const Text('这是个去处'),
                subtitle: Text(destination ? '右滑留到这周末' : '右滑归档'),
              ),
              Text('原始出处', style: serif(22)),
              if (store.versions.isNotEmpty)
                const Text('只修改本机资料，原分享未变。', style: TextStyle(color: muted)),
              for (final c in clips)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: MediaQuery.textScalerOf(context).scale(16) > 20
                      ? null
                      : Photo(c.image, width: 58, height: 54, radius: 9),
                  title: Text('${c.source} ↗', style: serif(17)),

                  subtitle: Text(
                    [
                      if (c.title != place.name) c.title,
                      dateKey(c.created),
                      if (c.note.isNotEmpty) c.note,
                      if (c.url.isNotEmpty && !c.note.contains(c.url)) c.url,
                    ].join('\n'),
                  ),
                  onTap: () => openSource(context, c.url, demo: store.demoMode),
                  trailing: clips.length > 1
                      ? Semantics(
                          label: '从${place.name}拆出${c.source}',
                          child: TextButton(
                            key: ValueKey('detach-${c.id}'),
                            onPressed: () =>
                                _commit(() => store.detach(place, c)),
                            child: const Text('拆出'),
                          ),
                        )
                      : null,
                ),
              TextButton.icon(
                icon: const Icon(Icons.add_link),
                label: const Text('关联另一条收藏'),
                onPressed: _link,
              ),
            ],
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(error!, style: const TextStyle(color: orange)),
                ),
              LetterButton(
                busy ? '正在保存' : '保存修改',
                onPressed: busy ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
