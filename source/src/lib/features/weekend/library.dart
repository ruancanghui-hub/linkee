import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui show Clip;

import 'package:flutter/material.dart' hide Clip;
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'intake.dart';
import 'kit.dart';
import 'lists.dart';
import 'native_bridge.dart';
import 'store.dart';

const _hintKey = 'weekend.legacyHintHidden';
const _archive = '已归档', _trash = '废纸篓', _all = '全部';
const _days = {0: '全部时间', 1: '今天', 7: '近 7 天', 30: '近 30 天'};
const _side = EdgeInsets.symmetric(horizontal: 14);

Widget _heading(
  String title,
  String art, {
  VoidCallback? settings,
  bool short = false,
}) => Row(
  children: [
    const SizedBox(width: 6),
    Expanded(
      child: Align(
        alignment: Alignment.centerLeft,
        child: Stack(
          clipBehavior: ui.Clip.none,
          children: [
            Text(title, style: serif(37)),
            const Positioned(right: -20, top: -16, child: LetterSun(size: 34)),
          ],
        ),
      ),
    ),
    Flexible(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Transform.rotate(
            angle: settings == null ? .09 : 0,
            child: Art(
              art,
              width: settings == null ? 170 : 151,
              height: settings == null
                  ? 109
                  : short
                  ? 94
                  : 118,
            ),
          ),
          if (settings != null)
            IconButton.filledTonal(
              tooltip: '设置',
              onPressed: settings,
              icon: const Icon(Icons.settings_outlined, size: 23),
              style: IconButton.styleFrom(
                backgroundColor: cream,
                foregroundColor: muted,
                elevation: 2,
              ),
            ),
        ],
      ),
    ),
  ],
);

class WeekendLibrary extends StatefulWidget {
  const WeekendLibrary({
    super.key,
    required this.store,
    this.onToday,
    this.onTour,
  });
  final VoidCallback? onToday, onTour;
  final WeekendStore store;
  @override
  State<WeekendLibrary> createState() => _LibraryState();
}

class _LibraryState extends State<WeekendLibrary> {
  WeekendStore get store => widget.store;
  final search = TextEditingController();
  bool get short => MediaQuery.sizeOf(context).height < 925;
  String tab = _all, source = '';
  int days = 0;
  bool selecting = false, hint = false, busy = false;
  final selected = <String>{};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => hint = prefs.getBool(_hintKey) != true);
    });
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void reset() {
    selected.clear();
    selecting = false;
    FocusScope.of(context).unfocus();
  }

  Future<void> _filter() async {
    var active = source, span = days;
    final names = store.clips.map((c) => c.source).toSet().toList()..sort();
    final apply = await sheet<bool>(
      context,
      (ctx) => StatefulBuilder(
        builder: (inner, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('收藏时间', style: serif(21)),
            Wrap(
              spacing: 8,
              children: [
                for (final e in _days.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: e.key == span,
                    onSelected: (_) => set(() => span = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('来源', style: serif(21)),
            Wrap(
              spacing: 8,
              children: [
                for (final value in ['', ...names])
                  ChoiceChip(
                    label: Text(value.isEmpty ? '全部来源' : value),
                    selected: active == value,
                    onSelected: (_) => set(() => active = value),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            LetterButton('应用筛选', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (apply == true && mounted) {
      setState(() {
        reset();
        source = active;
        days = span;
      });
    }
  }

  Future<void> _paste() async {
    final places = await pasteLinks(context, store);
    if (mounted && places != null) {
      await openDraft(context, store, places, onToday: widget.onToday);
    }
  }

  void _undo(String description) {
    if (!store.canUndo) return;
    final revision = store.undoToken;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(description),
          backgroundColor: ink,
          action: SnackBarAction(
            label: '撤销',
            textColor: cream,
            onPressed: () async {
              if (!mounted) return;
              if (!identical(store.undoToken, revision) || !store.canUndo) {
                notice(context, '已有新的整理操作，不能撤销这一步');
                return;
              }
              try {
                await store.undo();
              } catch (_) {
                if (mounted) notice(context, '撤销失败，请重试');
              }
            },
          ),
        ),
      );
  }

  Future<void> _actions(List<Clip> clips) async {
    if (busy || clips.isEmpty) return;
    final one = clips.singleOrNull;
    final places = tab == _trash && one == null
        ? <Place>[]
        : clips.map(store.owner).whereType<Place>().toSet().toList();
    final action = await sheet<String>(context, (ctx) {
      Widget row(String label, IconData icon, String key) => ListTile(
        leading: Icon(icon, color: muted),
        title: Text(label),
        onTap: () => Navigator.pop(ctx, key),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            one == null
                ? '已选 ${clips.length} 条'
                : places.firstOrNull?.name ?? one.title,
            style: serif(23),
          ),
          if (one != null) ...[
            const SizedBox(height: 8),
            Text(
              '${one.source} · ${dateKey(one.created)}',
              style: const TextStyle(color: muted),
            ),
            if (one.note.isNotEmpty)
              Text(one.note, maxLines: 3, overflow: TextOverflow.ellipsis),
            if (one.url.isNotEmpty) row('打开原帖', Icons.open_in_new, 'open'),
          ],
          if (tab == _trash) ...[
            row('恢复到收藏', Icons.restore, 'pending'),
            row('永久删除', Icons.delete_forever_outlined, 'purge'),
          ] else ...[
            if (one != null && places.isNotEmpty)
              row('管理依据', Icons.edit_outlined, 'manage'),
            if (places.length > 1) row('合并同店资料', Icons.merge_outlined, 'merge'),
            row('一键成单', Icons.playlist_add, 'draft'),
            row('留到这周末', Icons.bookmark_add_outlined, 'weekend'),
            if (tab == _archive)
              row('恢复到收藏', Icons.restore, 'pending')
            else
              row('归档', Icons.archive_outlined, 'archive'),
            row('移到废纸篓', Icons.delete_outline, 'trash'),
          ],
        ],
      );
    });
    if (!mounted || action == null || busy) return;
    setState(() {
      busy = true;
      reset();
    });
    try {
      switch (action) {
        case 'open':
          await openSource(context, one!.url, demo: store.demoMode);
        case 'manage':
          await managePlace(context, store, places.first);
        case 'merge':
          final merged = await reviewMerge(
            context,
            store,
            places.first,
            places.skip(1).toList(),
          );
          if (mounted && merged) _undo('已合并资料');
        case 'draft':
          final list = await preparePlaces(context, store, clips);
          if (mounted) {
            await openDraft(context, store, list, onToday: widget.onToday);
          }
        case 'weekend':
          await store.usePlaces(places, keep: true);
          if (mounted) _undo('已留到这周末');
        case 'purge':
          await _purge(context, store, clips);
        default:
          await store.move(clips, action);
          if (mounted) {
            final label = switch (action) {
              'archive' => '已归档',
              'trash' => '已移到废纸篓',
              _ => '已恢复',
            };
            _undo('$label ${clips.length} 条');
          }
      }
    } catch (_) {
      if (mounted) notice(context, '操作失败，请重试');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _header(List<Clip> rows) {
    final filtered = days != 0 || source.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          '收藏',
          'mascot',
          short: short,
          settings: () => pushLetter(
            context,
            WeekendSettings(store: store, onTour: widget.onTour),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: search,
          onChanged: (_) => setState(selected.clear),
          decoration: InputDecoration(
            hintText: '搜店名、标题或来源',
            prefixIcon: const Icon(Icons.search, size: 24, color: muted),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: orange),
              borderRadius: BorderRadius.circular(28),
            ),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '清除搜索',
                    onPressed: () => setState(() {
                      search.clear();
                      selected.clear();
                    }),
                    icon: const Icon(Icons.close),
                  ),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: line),
              borderRadius: BorderRadius.circular(28),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xfff7e8d6),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: line),
          ),
          child: Row(
            children: [
              for (final label in [_all, _archive, _trash])
                Expanded(
                  child: Semantics(
                    selected: tab == label,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: tab == label
                            ? const Color(0xffbf431a)
                            : null,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      onPressed: () => setState(() {
                        reset();
                        tab = label;
                      }),
                      child: Text(
                        label,
                        style: serif(
                          16,
                          color: tab == label ? Colors.white : ink,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hint && store.clips.any((c) => c.legacy))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('旧收藏与学习进度已保留'),
            subtitle: const Text('查看原版资料和已有权益'),
            onTap: () => Modular.to.pushNamed('/legacy/'),
            trailing: IconButton(
              tooltip: '关闭旧版提示',
              icon: const Icon(Icons.close),
              onPressed: () async {
                setState(() => hint = false);
                await (await SharedPreferences.getInstance()).setBool(
                  _hintKey,
                  true,
                );
              },
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            const SizedBox(width: 6),
            Expanded(child: Text(tab == _all ? '最近收藏' : tab, style: serif(24))),
            IconButton(
              tooltip: '粘贴链接',
              icon: const Icon(Icons.add),
              onPressed: _paste,
            ),
            IconButton(
              tooltip: '筛选时间和来源',
              icon: Icon(Icons.tune, color: filtered ? orange : ink),
              onPressed: _filter,
            ),
            TextButton(
              onPressed: rows.isEmpty
                  ? null
                  : () => setState(() {
                      final value = !selecting;
                      reset();
                      selecting = value;
                    }),
              child: Text(
                selecting ? '取消' : '多选',
                style: const TextStyle(color: muted),
              ),
            ),
          ],
        ),
        if (filtered)
          ActionChip(
            label: Text('${_days[days]} ${source.isEmpty ? "全部来源" : source} ×'),
            onPressed: () => setState(() {
              reset();
              days = 0;
              source = '';
            }),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _row(Clip c, String name, int index, int count) {
    final checked = selected.contains(c.id);
    final edge = const Radius.circular(17);
    final compact =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 350;
    return Container(
      decoration: BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.vertical(
          top: index == 0 ? edge : Radius.zero,
          bottom: index == count - 1 ? edge : Radius.zero,
        ),
      ),
      child: Semantics(
        checked: selecting ? checked : null,
        button: true,
        child: InkWell(
          onTap: busy
              ? null
              : () => selecting
                    ? setState(() {
                        if (!selected.remove(c.id)) selected.add(c.id);
                      })
                    : _actions([c]),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Column(
              children: [
                if (index > 0) const Divider(height: 1),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: short ? 6 : 8),
                  child: Row(
                    children: [
                      Photo(
                        c.image,
                        width: compact
                            ? 56
                            : short
                            ? 82
                            : 94,
                        height: compact
                            ? 58
                            : short
                            ? 67
                            : 78,
                        radius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: serif(18)),
                            const SizedBox(height: 4),
                            Text(
                              '${c.source}${c.url.isEmpty && c.source != "待补资料" ? " · 待补网址" : ""}',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selecting
                            ? (checked
                                  ? Icons.check_circle
                                  : Icons.circle_outlined)
                            : Icons.chevron_right,
                        color: checked ? orange : muted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (ctx, _) {
      final owners = <String, List<Place>>{};
      for (final p in store.places) {
        for (final id in p.clipIds) {
          (owners[id] ??= []).add(p);
        }
      }
      final query = search.text.trim().toLowerCase();
      final now = store.now;
      final cutoff = DateTime(now.year, now.month, now.day - days + 1);
      final rows = store.clips.where((c) {
        if (tab == _trash
            ? !c.trash
            : tab == _archive
            ? c.state != 'archive'
            : c.trash || c.state == 'archive') {
          return false;
        }
        if (source.isNotEmpty && source != c.source ||
            days > 0 && c.created.isBefore(cutoff)) {
          return false;
        }
        return query.isEmpty ||
            [
              c.title,
              c.source,
              c.url,
              c.note,
              for (final p in owners[c.id] ?? <Place>[]) ...[p.name, p.address],
            ].any((s) => s.toLowerCase().contains(query));
      }).toList()..sort((a, b) => b.created.compareTo(a.created));
      final selection = {
        for (final c in rows)
          if (selected.contains(c.id)) c.id: c,
      };
      final picked = selected
          .map((id) => selection[id])
          .whereType<Clip>()
          .toList();
      // Keep the study shortcut near the latest four items. Search, selection
      // and filtered results always use one continuous list of originals.
      const recentCount = 4;
      final recent =
          tab == _all &&
          query.isEmpty &&
          source.isEmpty &&
          days == 0 &&
          !selecting &&
          rows.length > recentCount;
      Widget rowAt(int index) {
        final c = rows[index];
        return _row(
          c,
          owners[c.id]?.length == 1
              ? owners[c.id]!.single.name
              : store.owner(c)?.name ?? c.title,
          recent && index >= recentCount ? index - recentCount : index,
          !recent
              ? rows.length
              : index < recentCount
              ? recentCount
              : rows.length - recentCount,
        );
      }

      return Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: _side,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: rows.length + 2 - (recent ? recentCount : 0),
              itemBuilder: (ctx, i) {
                if (i == 0) return _header(rows);
                if (recent && i > 1) {
                  return rowAt(recentCount + i - 2);
                }
                if (!recent && i <= rows.length) return rowAt(i - 1);
                return Column(
                  children: [
                    if (recent)
                      LetterPanel(
                        padding: 2,
                        child: Column(
                          children: [
                            for (var j = 0; j < recentCount; j++) rowAt(j),
                          ],
                        ),
                      ),
                    if (rows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          children: [
                            Text(
                              store.clips.isEmpty ? '还没有收藏' : '没有符合条件的收藏',
                              style: serif(19),
                            ),
                            if (store.clips.isEmpty) ...[
                              TextButton(
                                onPressed: _paste,
                                child: const Text('粘贴链接'),
                              ),
                              TextButton(
                                onPressed: () => openExample(context),
                                child: const Text('看看示例'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    SizedBox(height: short ? 12 : 16),
                    LetterPanel(
                      padding: 0,
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: short ? 1 : 5,
                        ),
                        leading: const Art('notebook', width: 76, height: 55),
                        title: Text('学习路线', style: serif(18)),
                        trailing: const Icon(Icons.chevron_right, color: muted),
                        onTap: () => Modular.to.pushNamed('/chain/chains'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (recent)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 0, 0, 12),
                          child: Text('更早收藏', style: serif(22)),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (selecting)
            Material(
              color: cream,
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => setState(() {
                      selected.clear();
                      if (picked.length != rows.length) {
                        selected.addAll(rows.reversed.map((c) => c.id));
                      }
                    }),
                    child: Text(picked.length == rows.length ? '全不选' : '全选'),
                  ),
                  Expanded(
                    child: LetterButton(
                      '处理 ${picked.length} 条',
                      onPressed: picked.isEmpty ? null : () => _actions(picked),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(reset),
                    child: const Text('取消'),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

// Delete only files created by WeekendImports or the iOS share extension.
// A legacy path or a file used by another clip must survive permanent deletion.
Future<int> _discardImages(WeekendStore store, List<Clip> removed) async {
  final owned = RegExp(
    r'/(?:weekend-[a-fA-F0-9-]{36}\.img|shared/[a-fA-F0-9-]{36}(?:\.[a-zA-Z0-9]+)?)$',
  );
  final retained = {
    for (final c in store.clips) c.image,
    for (final p in store.places) p.image,
    for (final c in removed)
      if (c.legacy) c.image,
  };
  var errors = 0;
  for (final path in removed.map((c) => c.image).toSet().difference(retained)) {
    if (!path.startsWith('/') || !owned.hasMatch(path)) continue;
    final file = File(path);
    try {
      await file.delete();
    } on PathNotFoundException {
      // A previous cleanup may already have removed the local copy.
      continue;
    } on FileSystemException {
      errors++;
    }
  }
  return errors;
}

Future<void> _purge(
  BuildContext context,
  WeekendStore store,
  List<Clip> targets,
) async {
  if (targets.isEmpty) {
    notice(context, '废纸篓已经空了');
    return;
  }
  final ids = targets.map((c) => c.id).toSet();
  final places = store.places
      .where((p) => p.clipIds.any(ids.contains))
      .toList();
  final keys = places.map((p) => p.id).toSet();
  final drafts = store.drafts
      .where((d) => (d['ids'] as List).any(keys.contains))
      .toList();
  final affected = drafts.map((d) => d['id']).toSet();
  final versions = store.versions.where((v) {
    final expiry = DateTime.tryParse(v['expires'] ?? '');
    return v['revoked'] != true &&
        (expiry == null || expiry.isAfter(store.now)) &&
        (affected.contains(v['draftId']) ||
            (v['clipIds'] as List? ?? []).any(ids.contains));
  }).toList();
  final confirmed = await sheet<bool>(
    context,
    (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('永久删除 ${targets.length} 条？', style: serif(26)),
        const SizedBox(height: 12),
        const Text('本机原件及其关联会被移除，无法撤销。没有其他出处的去处会从清单移除。旧版原始资料不变。'),
        const SizedBox(height: 12),
        Text('本机引用', style: serif(19)),
        if (places.isNotEmpty) Text(places.map((p) => p.name).join('、')),
        for (final w in store.weeks.entries.where(
          (w) => w.value.any(keys.contains),
        ))
          Text('· ${w.key == store.week ? "这周末" : w.key} 的候选'),
        for (final d in drafts) Text('· 清单「${d["title"]}」'),
        if (places.isEmpty) const Text('无关联的去处或清单'),
        const SizedBox(height: 14),
        Text('分享版本', style: serif(19)),
        if (versions.isEmpty) const Text('没有找到关联的有效链接'),
        for (final v in versions)
          Text(
            '· ${v["snapshot"]["title"]} · 第 ${v["snapshot"]["version"]} 版${v["expires"] == null ? "（待确认）" : ""}',
          ),
        const Text('删除本机资料不会自动撤回已发布的内容。', style: TextStyle(color: orange)),
        if (versions.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('管理分享链接，先去撤回'),
          ),
        const SizedBox(height: 12),
        LetterButton('确认永久删除', onPressed: () => Navigator.pop(ctx, true)),
        Center(
          child: TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
        ),
      ],
    ),
  );
  if (!context.mounted || confirmed == null) return;
  if (!confirmed) {
    await openSharedVersions(context, store);
    return;
  }
  final live = store.clips.toSet();
  if (targets.any((clip) => !clip.trash || !live.contains(clip))) {
    notice(context, '收藏已更新，请重新核对');
    return;
  }
  try {
    await store.purge(targets);
    final failures = await _discardImages(store, targets);
    if (context.mounted) {
      notice(
        context,
        failures == 0
            ? '已永久删除 ${targets.length} 条'
            : '原件已删除，仍有 $failures 张本机图片未能清理',
      );
    }
  } catch (_) {
    if (context.mounted) notice(context, '删除失败，请重试');
  }
}

class WeekendSettings extends StatelessWidget {
  const WeekendSettings({super.key, required this.store, this.onTour});
  final WeekendStore store;
  final VoidCallback? onTour;

  Future<void> _save(BuildContext context) async {
    try {
      await store.save();
    } catch (_) {
      if (context.mounted) notice(context, '设置保存失败，请重试');
    }
  }

  Future<void> _nickname(BuildContext context) async {
    var value = store.nickname;
    final result = await sheet<String>(
      context,
      (ctx) => Column(
        children: [
          TextFormField(
            initialValue: value,
            decoration: const InputDecoration(labelText: '昵称'),
            maxLength: 20,
            onChanged: (v) => value = v,
          ),
          LetterButton(
            '保存昵称',
            onPressed: () => Navigator.pop(ctx, value.trim()),
          ),
        ],
      ),
    );
    if (result == null || !context.mounted) return;
    store.nickname = result;
    await _save(context);
  }

  Future<void> _export(BuildContext context) async {
    if (!await confirmLetter(
          context,
          '导出本机资料？',
          'JSON 文件含原始网址、私人备注、废纸篓和本机清单，不含图片文件、分享版本或管理密钥。请保存到可信位置。',
          '选择保存位置',
        ) ||
        !context.mounted) {
      return;
    }
    final box = context.findRenderObject() as RenderBox;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(store.exportData()),
              mimeType: 'application/json',
            ),
          ],
          fileNameOverrides: ['lianji-${dateKey(store.now)}.json'],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (context.mounted) notice(context, '没能导出资料，请重试');
    }
  }

  Future<void> _widgetHelp(BuildContext context) async {
    final status = WeekendNative.widgetInstalled();
    final refresh = await sheet<bool>(
      context,
      (ctx) => FutureBuilder<bool?>(
        future: status,
        builder: (_, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          final installed = snapshot.data == true;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('链记 · 周末来信', style: serif(23)),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  loading
                      ? '正在检查小组件…'
                      : switch (snapshot.data) {
                          true => '已添加小组件',
                          false => '尚未添加小组件',
                          null => '暂时无法确认是否已添加',
                        },
                  style: const TextStyle(color: muted, fontSize: 16),
                ),
              ),
              if (!loading) ...[
                const SizedBox(height: 16),
                Text(
                  installed
                      ? '找不到时，看看主屏幕的其他页面或智能叠放。向右轻扫最左侧的主屏幕，也可以查看「今天」视图。'
                      : '长按主屏幕上的「链记」图标，如果菜单中有小组件尺寸，选小号或中号即可。\n\n也可以长按主屏幕空白处，点「编辑」再点「添加小组件」，或直接点「＋」。搜索「链记」或「周末来信」，选择尺寸后点「添加小组件」。',
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 12),
                const Text('小组件的刷新时间由系统决定。', style: TextStyle(color: muted)),
                const SizedBox(height: 20),
                LetterButton(
                  installed ? '请求刷新' : '知道了',
                  onPressed: () => Navigator.pop(ctx, installed),
                ),
              ],
            ],
          );
        },
      ),
    );
    if (refresh != true || !context.mounted) return;
    try {
      await WeekendNative.refreshWidget();
      if (context.mounted) notice(context, '已请求刷新，实际更新时间由系统决定');
    } catch (_) {
      if (context.mounted) notice(context, '暂时无法请求刷新，请稍后重试');
    }
  }

  Future<void> _help(BuildContext context) => sheet<void>(
    context,
    (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('帮助与反馈', style: serif(23)),
        const SizedBox(height: 12),
        const Text('链接可被转发，发布 7 天后失效。换机或卸载可能丢失撤回权限，请先管理已发布的链接。'),
        TextButton(
          onPressed: () => openSharedVersions(ctx, store),
          child: const Text('管理分享链接'),
        ),
        const Text('如果丢失管理权限，可在网页底部提交投诉，或联系支持核实归属并申请下架。请勿发送管理凭据或私人备注。'),
        const SelectableText('ruancanghui@163.com'),
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('复制支持邮箱'),
          onPressed: () async {
            await Clipboard.setData(
              const ClipboardData(text: 'ruancanghui@163.com'),
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) notice(context, '已复制邮箱');
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (ctx, _) {
      Widget tile(
        IconData icon,
        String title,
        VoidCallback action, {
        String? subtitle,
      }) => ListTile(
        minVerticalPadding: 18,
        minTileHeight: 64,
        leading: Icon(icon, size: 29, color: muted),
        title: Text(title, style: serif(18)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, style: const TextStyle(color: muted)),
        trailing: const Icon(Icons.chevron_right, color: muted),
        onTap: action,
      );
      Widget toggle(
        IconData icon,
        String title,
        bool value,
        ValueChanged<bool> changed,
      ) => SwitchListTile.adaptive(
        minTileHeight: 64,
        secondary: Icon(icon, size: 29, color: muted),
        title: Text(title, style: serif(18)),
        value: value,
        activeTrackColor: orange,
        onChanged: changed,
      );
      Widget group(List<Widget> children) => LetterPanel(
        padding: 4,
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 12, endIndent: 12),
              child,
            ],
          ],
        ),
      );
      return LetterPage(
        '',
        body: SingleChildScrollView(
          padding: _side,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading('设置', 'settings'),
              const SizedBox(height: 16),
              Text('隐私与显示', style: serif(23)),
              const SizedBox(height: 12),
              group([
                if (!store.demoMode && WeekendNative.supportsWidget)
                  tile(
                    Icons.widgets_outlined,
                    '桌面小组件',
                    () => _widgetHelp(ctx),
                    subtitle: '查看添加方法与状态',
                  ),
                toggle(
                  Icons.photo_library_outlined,
                  '小组件显示封面',
                  store.showCover,
                  (value) async {
                    store.showCover = value;
                    await _save(ctx);
                  },
                ),
                toggle(Icons.edit_note_outlined, '自动补全资料', store.enrich, (
                  value,
                ) async {
                  if (value &&
                      !await confirmLetter(
                        ctx,
                        '自动补全资料？',
                        '设备会访问允许的原站获取标题和封面，原站可见访问请求。关闭后仍可在本机整理并导出。',
                        '允许补全',
                      )) {
                    return;
                  }
                  if (!ctx.mounted) return;
                  store.enrich = value;
                  await _save(ctx);
                }),
                tile(
                  Icons.link,
                  '管理分享链接',
                  () => openSharedVersions(ctx, store),
                ),
              ]),
              const Padding(
                padding: EdgeInsets.fromLTRB(5, 10, 5, 20),
                child: Text(
                  '关闭封面后，桌面只显示数量。',
                  style: TextStyle(color: muted, fontSize: 15),
                ),
              ),
              Text('本机资料', style: serif(23)),
              const SizedBox(height: 12),
              group([
                tile(Icons.ios_share, '导出资料', () => _export(ctx)),
                tile(
                  Icons.delete_outline,
                  '清空废纸篓',
                  () => _purge(
                    ctx,
                    store,
                    store.clips.where((c) => c.trash).toList(),
                  ),
                ),
              ]),
              const SizedBox(height: 18),
              group([
                if (!store.demoMode && onTour != null)
                  tile(
                    Icons.style_outlined,
                    '试试抽卡',
                    onTour!,
                    subtitle: '用三张示例卡练习，不会改动收藏',
                  ),
                tile(Icons.chat_bubble_outline, '帮助与反馈', () => _help(ctx)),
              ]),
              const SizedBox(height: 22),
              Text('个人设置', style: serif(23)),
              const SizedBox(height: 12),
              group([
                tile(
                  Icons.person_outline,
                  '昵称',
                  () => _nickname(ctx),
                  subtitle: store.nickname.isEmpty ? '未设置' : store.nickname,
                ),
                tile(
                  Icons.collections_bookmark_outlined,
                  '原版收藏与已有权益',
                  () => Modular.to.pushNamed('/legacy/'),
                  subtitle: '学习路线、我的与原版设置',
                ),
              ]),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
    },
  );
}
