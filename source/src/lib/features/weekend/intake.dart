import 'package:flutter/material.dart' hide Clip;
import 'package:flutter/services.dart';
import 'kit.dart';
import 'store.dart';
export 'merge.dart';
import 'merge.dart';

typedef PasteItem = ({String url, String title, String note});
final _web = RegExp(r'https?://[^\s<>"{}「」【】。，、；！？]+', caseSensitive: false);
bool validLink(String s) {
  final uri = Uri.tryParse(s);
  return uri != null &&
      ['http', 'https'].contains(uri.scheme) &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !s.contains(RegExp(r'\s'));
}

List<PasteItem> parsePaste(String text) {
  final result = <PasteItem>[];
  for (final line
      in text
          .split(RegExp(r'[\r\n]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)) {
    final matches = _web.allMatches(line).toList();
    if (matches.isEmpty) {
      result.add((url: '', title: '待补资料', note: line));
      continue;
    }
    var start = 0;
    for (final match in matches) {
      final url = match[0]!.replaceFirst(RegExp(r'[.!,;）\]】]+$'), '');
      final prefix = line
          .substring(start, match.start)
          .trim()
          .replaceFirst(RegExp(r'^[\d.、\s]+'), '')
          .trim();
      final title = isSafeName(prefix) && prefix.characters.length <= 32
          ? prefix
          : identifySource(url);
      final ok = validLink(url);
      result.add((
        url: ok ? url : '',
        title: ok ? title : '待补资料',
        note: matches.length == 1
            ? line
            : line.substring(start, match.end).trim(),
      ));
      start = match.end;
    }
  }
  return result;
}

Future<List<Place>?> pasteLinks(BuildContext context, WeekendStore store) =>
    pushLetter<List<Place>>(context, _Paste(store));

class _Paste extends StatefulWidget {
  const _Paste(this.store);
  final WeekendStore store;
  @override
  State<_Paste> createState() => _PasteState();
}

class _PasteState extends State<_Paste> {
  final _text = TextEditingController();
  List<PasteItem> items = [];
  bool saving = false;
  bool failed = false;
  WeekendStore get store => widget.store;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void review() {
    FocusScope.of(context).unfocus();
    final parsed = parsePaste(_text.text);
    if (parsed.isEmpty) {
      notice(context, '请先粘贴网址或分享文字');
      return;
    }
    setState(() {
      items = parsed;
      failed = false;
    });
  }

  Future<void> _save(bool draft) async {
    if (saving) return;
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      final added = <Clip>{};
      final count = store.clips.length;
      for (final item in items) {
        added.add(
          store.ingest(url: item.url, title: item.title, note: item.note),
        );
      }
      store.deal();
      await store.save();
      if (!mounted) return;
      final n = store.clips.length - count;
      if (draft) {
        final picked = await preparePlaces(
          context,
          store,
          added.where((c) => c.url.isNotEmpty && !c.trash).toList(),
        );
        if (mounted) Navigator.pop(context, picked);
      } else {
        notice(
          context,
          n == 0 ? '已经存过了，可在收藏里查看' : '已暂存 $n 条 · 待整理 ${store.pending} 条',
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          saving = false;
        });
      }
    }
  }

  Widget _reviewRow(PasteItem item, int index, String status) {
    final short = MediaQuery.sizeOf(context).height < 925;
    final saved = store.byUrl(item.url);
    final source = saved?.source ?? identifySource(item.url);
    final title = item.url.isEmpty ? item.note : saved?.title ?? item.title;
    return InkWell(
      onTap: () => sheet<void>(
        context,
        (ctx) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(source, style: serif(20)),
            const SizedBox(height: 12),
            SelectableText(item.note),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('关闭'),
            ),
          ],
        ),
      ),
      child: Row(
        children: [
          Photo(
            saved?.image ?? '',
            width: short ? 72 : 83,
            height: short ? 50 : 60,
            radius: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${index + 1}. $title', style: serif(17)),
                Wrap(
                  spacing: 10,
                  children: [
                    if (item.url.isNotEmpty)
                      Text(
                        title == source ? item.url : source,
                        style: const TextStyle(color: muted, fontSize: 14),
                      ),
                    if (status != '新存')
                      Text(
                        status,
                        style: const TextStyle(color: orange, fontSize: 14),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviewMode = items.isNotEmpty;
    final seen = <String>{};
    final status = [
      for (final item in items)
        item.url.isEmpty
            ? '待补资料'
            : store.byUrl(item.url) != null || !seen.add(item.url)
            ? '已有'
            : '新存',
    ];
    final count = items.where((e) => e.url.isNotEmpty).length;
    return LetterPage(
      '粘贴链接',
      action: reviewMode
          ? TextButton(
              onPressed: saving ? null : () => setState(() => items = []),
              child: const Text('编辑'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _letterIntro(reviewMode ? '找到 $count 条链接' : '把喜欢的放一起'),
          if (!reviewMode) ...[
            const Text(
              '粘贴一条或多条分享文字，每行一条更方便核对。',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              minLines: 5,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: '链接或分享文字',
                alignLabelWithHint: true,
                hintText: '例如  巷口小院 · 南门店  https://…',
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.content_paste),
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  if (!mounted) return;
                  if (data?.text?.isNotEmpty == true) {
                    _text.text = data!.text!;
                    review();
                  } else {
                    notice(this.context, '剪贴板里没有文字，可以手动输入');
                  }
                },
                label: const Text('从剪贴板粘贴'),
              ),
            ),
            const Text(
              '核对后再保存。没有网址的内容会单独标记，稍后可以补上。',
              style: TextStyle(color: muted, fontSize: 14),
            ),
          ] else ...[
            LetterPanel(
              padding: 10,
              child: Column(
                children: [
                  for (final (i, item) in items.indexed) ...[
                    if (i > 0) const Divider(height: 6),
                    _reviewRow(item, i, status[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '确认后原件存入本机，成单前可再核对同店资料。',
              style: TextStyle(color: muted, fontSize: 14),
            ),
          ],
        ],
      ),
      bottom: !reviewMode
          ? LetterButton('核对链接', onPressed: review)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (failed)
                  Semantics(
                    liveRegion: true,
                    child: const Text(
                      '保存失败，原文仍在，请重试',
                      style: TextStyle(color: orange),
                    ),
                  ),
                if (count > 0)
                  LetterButton(
                    saving ? '正在整理…' : '一键成单',
                    icon: Icons.layers_outlined,
                    onPressed: saving ? null : () => _save(true),
                  ),
                TextButton(
                  onPressed: saving ? null : () => _save(false),
                  child: const Text('存入收藏'),
                ),
              ],
            ),
    );
  }
}

Future<List<Place>?> pickPlaces(
  BuildContext context,
  WeekendStore store,
) async {
  if (store.clips.every((c) => c.trash)) return pasteLinks(context, store);
  final selected = <Clip>{};
  final choice = await sheet<String>(
    context,
    (ctx) => StatefulBuilder(
      builder: (inner, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('添加候选', style: serif(26)),
          TextButton.icon(
            icon: const Icon(Icons.content_paste),
            label: const Text('粘贴链接'),
            onPressed: () => Navigator.pop(ctx, 'paste'),
          ),
          for (final c in store.clips.reversed.where((c) => !c.trash))
            CheckboxListTile(
              value: selected.contains(c),
              title: Text(c.title),
              subtitle: Text(c.source),
              secondary: Photo(c.image, width: 48, height: 48, radius: 9),
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => set(() {
                if (v == true) {
                  selected.add(c);
                } else {
                  selected.remove(c);
                }
              }),
            ),
          LetterButton(
            '使用选中的 ${selected.length} 条',
            onPressed: selected.isEmpty ? null : () => Navigator.pop(ctx, 'ok'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null) return null;
  if (choice == 'paste') return pasteLinks(context, store);
  return preparePlaces(context, store, selected.toList());
}

Future<List<Place>> preparePlaces(
  BuildContext context,
  WeekendStore store,
  List<Clip> items,
) async {
  List<Place> chosen() =>
      items.map(store.owner).whereType<Place>().toSet().toList();
  final pending = chosen();
  final groups = <List<Place>>[];
  while (pending.isNotEmpty) {
    final group = [pending.removeAt(0)];
    for (final p in pending) {
      if (group.every((other) => store.matches(other, p))) group.add(p);
    }
    if (group.length > 1) {
      groups.add(group);
      pending.removeWhere(group.contains);
    }
  }
  if (groups.length > 1 && context.mounted) {
    await _reviewBatch(context, store, groups, items.length, chosen);
  } else if (groups.isNotEmpty && context.mounted) {
    await reviewMerge(
      context,
      store,
      groups.single.first,
      groups.single.skip(1).toList(),
    );
  }
  final result = chosen();
  await store.usePlaces(result);
  return result;
}

Widget _letterIntro(String title, {String? subtitle}) => Row(
  children: [
    Expanded(
      flex: 5,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: serif(28)),
            if (subtitle != null)
              Text(subtitle, style: const TextStyle(color: muted)),
          ],
        ),
      ),
    ),
    const Flexible(
      fit: FlexFit.loose,
      flex: 4,
      child: Align(
        widthFactor: 1,
        alignment: Alignment.centerRight,
        child: Art('mail', width: 160, height: 115),
      ),
    ),
  ],
);

Future<void> _reviewBatch(
  BuildContext context,
  WeekendStore store,
  List<List<Place>> groups,
  int links,
  List<Place> Function() chosen,
) async {
  var step = 0;
  var busy = false;
  final results = <String>[];
  await pushLetter<void>(
    context,
    StatefulBuilder(
      builder: (ctx, update) {
        Future<void> confirm({bool detail = false}) async {
          if (busy) return;
          update(() => busy = true);
          try {
            final group = groups[step].map((p) => store.byId(p.id)!).toList();
            final target =
                group.where(store.candidates.contains).firstOrNull ??
                group.first;
            final incoming = group.where((p) => p != target).toList();
            if (detail) {
              final merged = await reviewMerge(ctx, store, target, incoming);
              if (!merged &&
                  !store.ignoredPairs.contains(
                    WeekendStore.pair(target, incoming.first),
                  )) {
                return;
              }
              results.add(
                merged ? '已合并 · ${target.clipIds.length} 条依据' : '分开保留',
              );
            } else {
              await store.combine(target, incoming);
              results.add('已合并 · ${target.clipIds.length} 条依据');
            }
            if (!ctx.mounted) return;
            if (step + 1 == groups.length) {
              Navigator.pop(ctx);
            } else {
              update(() => step++);
            }
          } catch (_) {
            if (ctx.mounted) notice(ctx, '保存失败，请重试');
          } finally {
            if (ctx.mounted) update(() => busy = false);
          }
        }

        Widget card(int index) {
          final group = groups[index];
          final target =
              group
                  .where((p) => store.candidates.any((e) => e.id == p.id))
                  .firstOrNull ??
              group.first;
          final clips = group.expand(store.sources).toSet();
          final active = index == step;
          final status = index < step
              ? results[index]
              : '${clips.length} 条资料，${active ? "合成 1 家" : "待核对"}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LetterPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    onTap: active && !busy ? () => confirm(detail: true) : null,
                    child: Row(
                      children: [
                        Photo(target.image, width: 108, height: 108),
                        const SizedBox(width: 12),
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
                              if (active)
                                const Text(
                                  '逐条核对 ›',
                                  style: TextStyle(color: orange, fontSize: 14),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 20),
                  Text(
                    clips.map((c) => c.source).join(' · '),
                    style: const TextStyle(color: muted),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: index < step ? null : const Color(0xfff0e8cc),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          color: Color(0xff545625),
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  if (active) ...[
                    const SizedBox(height: 12),
                    LetterButton(
                      busy ? '正在保存' : '确认合并',
                      icon: Icons.layers_outlined,
                      onPressed: busy ? null : confirm,
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return PopScope(
          canPop: !busy,
          child: LetterPage(
            '本机草稿',
            body: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _letterIntro(
                  '核对同店',
                  subtitle: '$links 条链接 · ${chosen().length} 个候选',
                ),
                for (var i = 0; i < groups.length; i++) card(i),
                const Text(
                  '不同分店将单独保留',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 14),
                ),
              ],
            ),
            bottom: LetterButton(
              '暂不合并',
              secondary: true,
              onPressed: busy ? null : () => Navigator.pop(ctx),
            ),
          ),
        );
      },
    ),
  );
}
