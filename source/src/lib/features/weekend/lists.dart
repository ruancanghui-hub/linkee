import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import 'intake.dart';
import 'kit.dart';
import 'publisher.dart';
import 'store.dart' hide Clip;

part 'draft.dart';
part 'sharing.dart';

Widget _textButton(String text, VoidCallback? action, {IconData? icon}) =>
    TextButton.icon(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: orange,
      ),
      onPressed: action,
      icon: icon == null ? null : Icon(icon, size: 20),
      label: Text(text, style: const TextStyle(fontSize: 15)),
    );

Widget _icon(String label, IconData icon, VoidCallback onTap) => IconButton(
  tooltip: label,
  onPressed: onTap,
  icon: Icon(icon, color: ink),
  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
);

Widget _divider() => const Divider(height: 1, thickness: .7, color: line);

Widget _heading(
  BuildContext context,
  String title,
  String subtitle,
  String art, {
  VoidCallback? edit,
}) {
  final large = MediaQuery.textScalerOf(context).scale(16) > 20;
  final page = MediaQuery.sizeOf(context);
  final reader = art == 'plate' && edit == null;
  if (art == 'notebook' || edit != null) {
    final showArt = !large && title.characters.length <= 5 && page.width >= 350;
    final height = _headingHeight(context);
    final size = showArt && title.characters.length == 5 ? 30.0 : 35.0;
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        if (showArt)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: page.width * .44,
            child: Art(art, width: page.width * .44, height: height),
          ),
        Container(
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsets.only(
            left: 8,
            right: showArt ? page.width * .39 : 0,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: Text(title, style: serif(large ? 28 : size))),
                  if (edit != null)
                    IconButton(
                      tooltip: '编辑标题和人数',
                      onPressed: edit,
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 21,
                        color: muted,
                      ),
                    )
                  else if (showArt)
                    Transform.translate(
                      offset: const Offset(-9, -22),
                      child: const LetterSun(size: 36),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(color: muted, fontSize: 15, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
  return Padding(
    padding: const EdgeInsets.only(left: 10, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: serif(large || reader ? 27 : 34)),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  color: muted,
                  fontSize: 15,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        if (!large && title.characters.length <= (reader ? 12 : 6))
          Art(
            art,
            width: page.width * (reader ? 0.35 : 0.39),
            height: (page.height * 0.118).clamp(76.0, 117.0),
          ),
      ],
    ),
  );
}

double _headingHeight(BuildContext context) =>
    (MediaQuery.sizeOf(context).height * .132).clamp(94.0, 134.0);

Widget _check(bool value) => Builder(
  builder: (context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160),
    switchInCurve: Curves.easeOutCubic,
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: Tween(begin: .82, end: 1.0).animate(animation),
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: Icon(
      key: ValueKey(value),
      value ? Icons.check_circle : Icons.radio_button_unchecked,
      size: 29,
      color: value ? const Color(0xffc8481c) : muted,
    ),
  ),
);

Widget _thumbnail(String image, {int? number, required double extent}) {
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Photo(image, width: extent, height: extent, radius: 12),
      if (number != null)
        Positioned(
          top: -2,
          left: -2,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xffffefda),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ink, width: 1.25),
              ),
              child: Text(
                '$number',
                style: serif(16),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
    ],
  );
}

// Use the actual remaining viewport so the bottom actions never cover row five.
// Large type and short screens still allow rows to grow and scroll naturally.
double _photoExtent(
  BuildContext context,
  int count,
  double available, {
  bool route = false,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (MediaQuery.textScalerOf(context).scale(16) > 20 || width < 355) return 52;
  final rows = count.clamp(2, 5);
  final limit =
      width *
      (route
          ? .23
          : rows == 2
          ? .38
          : .265);
  return ((available - 22) / rows - 13).clamp(52.0, limit);
}

int _sourceCount(WeekendStore store, Iterable<Place> places) =>
    places.expand(store.sources).map((clip) => clip.id).toSet().length;

class WeekendLists extends StatefulWidget {
  const WeekendLists({super.key, required this.store, this.onToday});
  final VoidCallback? onToday;
  final WeekendStore store;
  @override
  State<WeekendLists> createState() => _WeekendListsState();
}

class _WeekendListsState extends State<WeekendLists> {
  final _omitted = <String>{};
  WeekendStore get store => widget.store;

  Future<void> _add() async {
    final places = await pickPlaces(context, store);
    if (mounted && places != null && places.isNotEmpty) {
      await openDraft(context, store, places, onToday: widget.onToday);
    }
  }

  Future<void> _details(Place place) async {
    final action = await sheet<String>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(place.name, style: serif(23)),
          if (place.address.isNotEmpty) Text(place.address),
          _textButton('管理依据', () => Navigator.pop(ctx, 'manage')),
          _textButton('移出本周，保留收藏', () => Navigator.pop(ctx, 'remove')),
          _textButton('取消', () => Navigator.pop(ctx)),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'manage') await managePlace(context, store, place);
    if (action == 'remove') {
      _omitted.remove(place.id);
      try {
        await store.removeCandidate(place.id);
      } catch (_) {
        if (mounted) notice(context, '未能移出本周，请重试');
      }
    }
  }

  Widget _candidate(Place place, double extent, bool pair) {
    final checked = !_omitted.contains(place.id);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: pair ? 12 : 6),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => _details(place),
                child: Row(
                  children: [
                    _thumbnail(place.image, extent: extent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(place.name, style: serif(19)),
                          if (pair && place.reason.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Text(
                                place.reason,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: muted,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            '${store.sources(place).length} 条依据',
                            style: const TextStyle(fontSize: 15, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            checked: checked,
            child: IconButton(
              tooltip: '${checked ? "取消选择" : "选择"}${place.name}',
              icon: _check(checked),
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (checked) {
                    _omitted.add(place.id);
                  } else {
                    _omitted.remove(place.id);
                  }
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _history(String title, List<RecordMap> drafts, List<String> weeks) {
    if (drafts.isEmpty && weeks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 22, 0, 12),
          child: Text(title, style: serif(24)),
        ),
        LetterPanel(
          padding: 8,
          child: Column(
            children: [
              for (final data in drafts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  textColor: ink,
                  title: Text(data['title']),
                  subtitle: Text(
                    "${data['week']} · ${(data['ids'] as List).length} 处",
                  ),
                  trailing: const Icon(Icons.chevron_right, color: muted),
                  onTap: () => pushLetter<void>(
                    context,
                    WeekendDraftPage(
                      store: store,
                      data: data,
                      onToday: widget.onToday,
                    ),
                  ),
                ),
              for (final week in weeks)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    '$week 那周的候选',
                    style: const TextStyle(color: ink),
                  ),
                  children: [
                    for (final place in store.places.where(
                      (p) => store.weeks[week]!.contains(p.id),
                    ))
                      ListTile(
                        title: Text(place.name),
                        subtitle: Text('${store.sources(place).length} 条依据'),
                        onTap: () => managePlace(context, store, place),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final places = store.candidates;
      final selected = places.where((p) => !_omitted.contains(p.id)).toList();
      final weeks =
          store.weeks.keys
              .where((w) => w != store.week && store.weeks[w]!.isNotEmpty)
              .toList()
            ..sort((a, b) => b.compareTo(a));
      return Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 48),
              Expanded(
                child: Text(
                  '清单',
                  style: serif(19),
                  textAlign: TextAlign.center,
                ),
              ),
              _icon('添加候选', Icons.add, _add),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, bounds) {
                final pair = places.length <= 2;
                final resume =
                    pair && widget.onToday != null && store.current != null;
                final extent = _photoExtent(
                  context,
                  places.length,
                  bounds.maxHeight -
                      _headingHeight(context) -
                      38 -
                      (pair ? 24 : 0) -
                      (resume ? 72 : 0),
                );
                return ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    _heading(
                      context,
                      '这周末',
                      selected.length == places.length
                          ? '${places.length} 家候选 · ${_sourceCount(store, places)} 条链接'
                          : '已选 ${selected.length}/${places.length} 家 · ${_sourceCount(store, selected)} 条链接',
                      'notebook',
                    ),
                    if (places.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final side in [-1, 1])
                            Positioned(
                              top: -13,
                              left: side == 1 ? 29 : 12,
                              right: side == 1 ? 10 : 34,
                              height: 52,
                              child: Transform.rotate(
                                angle: .052 * side,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: side == 1
                                        ? const Color(0xffb7b58f)
                                        : const Color(0xffefc19d),
                                  ),
                                ),
                              ),
                            ),
                          LetterPanel(
                            padding: 12,
                            child: Column(
                              children: [
                                for (final place in places) ...[
                                  if (place != places.first) _divider(),
                                  _candidate(place, extent, pair),
                                ],
                                if (resume) ...[
                                  _divider(),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 14,
                                      children: [
                                        Text(
                                          '今天还有 ${store.queue.length} 张卡片',
                                          style: serif(16),
                                        ),
                                        OutlinedButton(
                                          onPressed: widget.onToday,
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(48, 48),
                                            side: const BorderSide(
                                              color: orange,
                                            ),
                                          ),
                                          child: const Text('继续挑卡 →'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ] else
                      LetterPanel(
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            '这周还没留候选。可以从收藏挑几家，或直接粘贴链接成单。',
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.6,
                              color: muted,
                            ),
                          ),
                        ),
                      ),
                    _history(
                      '进行中',
                      store.drafts
                          .where((d) => d['week'] == store.week)
                          .toList(),
                      [],
                    ),
                    _history(
                      '往期',
                      store.drafts
                          .where((d) => d['week'] != store.week)
                          .toList(),
                      weeks,
                    ),
                    if (store.versions.isNotEmpty)
                      _textButton(
                        '管理分享链接',
                        () => openSharedVersions(context, store),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
            child: places.isEmpty
                ? LetterButton('添加候选', icon: Icons.add, onPressed: _add)
                : LetterButton(
                    selected.isEmpty
                        ? '请至少选择一家'
                        : selected.length == 1
                        ? '做成去处卡'
                        : '一键成单',
                    icon: Icons.fact_check_outlined,
                    onPressed: selected.isEmpty
                        ? null
                        : () => openDraft(
                            context,
                            store,
                            selected,
                            onToday: widget.onToday,
                          ),
                  ),
          ),
        ],
      );
    },
  );
}
