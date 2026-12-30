import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui show Clip;
import 'package:flutter/material.dart' hide Clip;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'intake.dart';
import 'kit.dart';
import 'lists.dart';
import 'store.dart';

part 'deck.dart';

class WeekendToday extends StatefulWidget {
  const WeekendToday({
    super.key,
    required this.store,
    required this.onList,
    required this.onSettings,
    required this.onTour,
  });
  final WeekendStore store;
  final VoidCallback onList, onSettings, onTour;
  @override
  State<WeekendToday> createState() => _TodayState();
}

class _TodayState extends State<WeekendToday> with WidgetsBindingObserver {
  WeekendStore get s => widget.store;
  Timer? _tip;
  final _deck = GlobalKey<_SwipeState>();
  String? _feedback;
  String _lastImage = '';
  double _lastSide = 1, _returnSide = 0;
  String? _opening;
  bool _left = false, _returned = false, _launched = false, _busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tip?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _deck.currentState?.interrupt();
    if (_opening == null) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _left = true;
    }
    if (state == AppLifecycleState.resumed && _left) {
      _returned = true;
      _checkReturn();
    }
  }

  Future<void> _open(Place p) async {
    if (_opening != null || _busy) return;
    final entries = s.sources(p);
    final c = entries.length == 1
        ? entries.first
        : await sheet<Clip>(
            context,
            (ctx) => Column(
              children: [
                Text('查看哪条依据？', style: serif(22)),
                for (final item in entries)
                  ListTile(
                    title: Text(item.source),
                    subtitle: Text(item.title),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => Navigator.pop(ctx, item),
                  ),
              ],
            ),
          );
    if (!mounted || c == null) return;
    if (c.url.isEmpty) {
      await managePlace(context, s, p);
      return;
    }
    if (s.demoMode) {
      await _returnFromSource(p);
      return;
    }
    _opening = p.id;
    _left = _returned = _launched = false;
    final ok = await openSource(context, c.url);
    if (!mounted) return;
    if (!ok) {
      _opening = null;
      return;
    }
    try {
      c.opened++;
      await s.save();
    } catch (_) {
      if (mounted) notice(context, '打开记录未保存');
    }
    _launched = true;
    _checkReturn();
  }

  void _checkReturn() {
    if (!mounted || !_returned || !_launched || _opening == null) return;
    final id = _opening;
    _opening = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          s.current?.id != id ||
          s.day != dateKey(s.now)) {
        return;
      }
      _returnFromSource(s.current!);
    });
  }

  Future<void> _returnFromSource(Place p) => showReturnSheet(
    context,
    s,
    p,
    onDecision: (destination, read) => _decide(p, destination, read: read),
  );

  Future<void> _decide(
    Place p,
    Destination dest, {
    bool read = false,
    bool viaSwipe = false,
  }) async {
    if (_busy || s.current != p || _deck.currentState?.atRest == false) return;
    _busy = true;
    try {
      final count = s
          .sources(p)
          .where((c) => c.pending && s.owner(c)?.id == p.id)
          .length;
      final deck = _deck.currentState;
      if (count > 1) {
        await deck?.restore();
        if (!mounted) return;
      }
      if (count > 1 &&
          !await confirmLetter(
            context,
            p.name,
            '本次会一起处理 $count 条待整理资料，原有记录保留。',
            dest == Destination.trash
                ? '移入废纸篓'
                : dest == Destination.archive
                ? '一起归档'
                : '留到这周末',
          )) {
        return;
      }
      if (!mounted || s.current != p) return;
      _returnSide = 0;
      // A swipe has already ticked at the threshold, even if confirmation
      // required returning the card to the center first.
      if (!viaSwipe) HapticFeedback.selectionClick();
      await deck?.depart(dest);
      if (!mounted || s.current != p) return;
      await s.decide(p, dest, read: read);
      if (!mounted) return;
      _lastSide = dest == Destination.trash ? -1 : 1;
      _lastImage = p.image;
      final suffix = switch (dest) {
        Destination.weekend => '已留到这周末',
        Destination.archive => '已归档',
        Destination.trash => '已移入废纸篓',
      };
      _tip?.cancel();
      _feedback = dest == Destination.trash ? '${p.name}$suffix' : suffix;
      _tip = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _feedback = null);
      });
    } on TickerCanceled {
      // Switched tabs or the daily deck was replaced during the flight.
    } catch (_) {
      if (mounted) await _deck.currentState?.restore();
      if (mounted) notice(context, '没能保存，请再试一次');
    } finally {
      // Re-enable taps even when confirmation was dismissed or saving failed.
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _undo() async {
    if (_busy || !s.canUndo || _deck.currentState?.atRest == false) return;
    _busy = true;
    _returnSide = _lastSide;
    _tip?.cancel();
    try {
      await s.undo();
    } catch (_) {
      if (mounted) notice(context, '未能撤销，请重试');
    }
    _busy = false;
    if (mounted) setState(() => _feedback = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _returnSide = 0;
    });
  }

  Future<void> _paste() async {
    final ps = await pasteLinks(context, s);
    if (mounted && ps != null && ps.isNotEmpty) await openDraft(context, s, ps);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) {
      if (s.clips.isEmpty) {
        return _Welcome(
          onPaste: _paste,
          onSettings: widget.onSettings,
          onTour: widget.onTour,
        );
      }
      final p = s.current;
      if (p == null) {
        return _Finish(
          store: s,
          onUndo: _undo,
          onList: widget.onList,
          onPaste: _paste,
        );
      }
      return LayoutBuilder(
        builder: (context, box) {
          final tall = box.maxHeight;
          final width = box.maxWidth;
          final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final header = (tall * .177).clamp(91.0, 158.0);
          final suggestion = s.suggestions(p);
          final photoHeight =
              (tall - header - 320 - (suggestion.isNotEmpty ? 58 : 0)).clamp(
                175.0,
                width * .95,
              );
          final dest = p.destination
              ? Destination.weekend
              : Destination.archive;
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: tall),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _Greeting(store: s, height: header, large: textScale > 1.28),
                  const SizedBox(height: 23),
                  if (suggestion.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LetterButton(
                        '核对 ${suggestion.length + 1} 条同店资料',
                        icon: Icons.layers_outlined,
                        secondary: true,
                        onPressed: () async {
                          final merged = await reviewMerge(
                            context,
                            s,
                            p,
                            suggestion,
                          );
                          if (merged && mounted) {
                            notice(this.context, '已合并，原始出处都保留了');
                          }
                        },
                      ),
                    ),
                  _SwipeCard(
                    key: _deck,
                    enabled: () => !_busy,
                    returnSide: _returnSide,
                    store: s,
                    place: p,
                    height: photoHeight,
                    onOpen: () => _open(p),
                    onDecision: (action) => _decide(p, action, viaSwipe: true),
                  ),
                  SizedBox(height: tall > 710 ? 26 : 18),
                  if (textScale < 1.55 && width >= 335)
                    Row(
                      key: ValueKey('actions-${p.id}'),
                      children: [
                        Expanded(
                          flex: 36,
                          child: LetterButton(
                            '丢弃',
                            icon: Icons.delete_outline_rounded,
                            secondary: true,
                            onPressed: () => _decide(p, Destination.trash),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 66,
                          child: LetterButton(
                            p.destination ? '留到这周末' : '归档',
                            icon: Icons.bookmark_add_outlined,
                            onPressed: () => _decide(p, dest),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    LetterButton(
                      p.destination ? '留到这周末' : '归档',
                      key: ValueKey('keep-${p.id}'),
                      onPressed: () => _decide(p, dest),
                    ),
                    TextButton(
                      key: ValueKey('trash-${p.id}'),
                      onPressed: () => _decide(p, Destination.trash),
                      child: const Text('丢弃'),
                    ),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 90),
                    child: Center(
                      child: _FeedbackStrip(
                        store: s,
                        feedback: _feedback,
                        image: _lastImage,
                        onUndo: _undo,
                        onList: widget.onList,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.store,
    required this.height,
    required this.large,
  });
  final WeekendStore store;
  final double height;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final name = store.nickname;
    final day = '周${'一二三四五六日'[store.now.weekday - 1]}好';
    final n = store.queue.length;
    final title = name.isEmpty ? day : '$day，$name';
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Row(
        children: [
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (large || title.characters.length > 6)
                  Text(
                    title,
                    style: serif(title.characters.length > 6 ? 26 : 36),
                  )
                else
                  LayoutBuilder(
                    builder: (context, box) {
                      // Size short greetings within the space left by the mascot.
                      final scale =
                          MediaQuery.textScalerOf(context).scale(32) / 32;
                      final size =
                          ((box.maxWidth - 4) / title.characters.length / scale)
                              .floorToDouble()
                              .clamp(24.0, 36.0);
                      return Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 34),
                            child: Text(title, style: serif(size)),
                          ),
                          const Positioned(
                            right: 0,
                            top: 0,
                            child: LetterSun(size: 34),
                          ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 5),
                Text(
                  store.resolved.isNotEmpty
                      ? '今天还剩 $n 张卡片'
                      : n == 1
                      ? '今天先挑这一张'
                      : '今天有 $n 张卡片等你挑',
                  style: const TextStyle(
                    fontSize: 16,
                    color: muted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (!large)
            Art(
              'mascot',
              width: MediaQuery.sizeOf(context).width * .39,
              height: height,
            ),
        ],
      ),
    );
  }
}

class _Thumbnails extends StatelessWidget {
  const _Thumbnails(this.places, this.spacing);
  final double spacing;
  final List<Place> places;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 51,
    width: 51 + (places.length - 1) * spacing,
    child: Stack(
      children: [
        for (final (i, p) in places.indexed)
          Positioned(
            left: i * spacing,
            child: Container(
              padding: const EdgeInsets.all(1.5),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: cream,
              ),
              child: Photo(p.image, width: 48, height: 48, radius: 24),
            ),
          ),
      ],
    ),
  );
}

class _FeedbackStrip extends StatelessWidget {
  const _FeedbackStrip({
    required this.store,
    required this.feedback,
    required this.image,
    required this.onUndo,
    required this.onList,
  });
  final WeekendStore store;
  final String? feedback;
  final String image;
  final VoidCallback onUndo, onList;
  @override
  Widget build(BuildContext context) {
    final ps = store.candidates;
    final compact =
        MediaQuery.textScalerOf(context).scale(16) > 19 ||
        MediaQuery.sizeOf(context).width < 366;
    if (feedback != null && store.canUndo && feedback != '已留到这周末') {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [Color(0xff69432c), Color(0xff50301d)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x34432410),
              offset: Offset(0, 5),
              blurRadius: 10,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          child: Row(
            children: [
              if (!compact) ...[
                Photo(image, width: 42, height: 42, radius: 22),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    feedback!,
                    maxLines: compact ? null : 2,
                    overflow: compact ? null : TextOverflow.ellipsis,
                    style: const TextStyle(color: cream, fontSize: 15.5),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(width: .6, height: 22, color: line),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xffffd49f),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: onUndo,
                icon: const Icon(Icons.undo_rounded, size: 21),
                label: const Text('撤销'),
              ),
            ],
          ),
        ),
      );
    }
    final listButton = TextButton(
      onPressed: onList,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!compact && ps.isNotEmpty) ...[
            _Thumbnails(
              ps.take(4).toList(),
              store.canUndo
                  ? ((MediaQuery.sizeOf(context).width - 347) / 3).clamp(
                      15.0,
                      36.0,
                    )
                  : 38,
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Semantics(
              liveRegion: true,
              child: Text(
                ps.isEmpty ? '还没选好周末去哪儿' : '这周末已留 ${ps.length} 家',
                style: const TextStyle(color: muted, fontSize: 16),
              ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: muted, size: 21),
        ],
      ),
    );
    if (!store.canUndo) return listButton;
    final undo = TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        foregroundColor: muted,
      ),
      onPressed: onUndo,
      child: Text(
        feedback == null ? '撤销上一步' : '撤销',
        style: const TextStyle(fontSize: 14),
      ),
    );
    if (compact) {
      return Wrap(
        alignment: WrapAlignment.center,
        children: [listButton, undo],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: listButton),
        Container(height: 16, width: .6, color: line),
        undo,
      ],
    );
  }
}

Future<void> showReturnSheet(
  BuildContext context,
  WeekendStore store,
  Place p, {
  Future<void> Function(Destination destination, bool read)? onDecision,
}) async {
  final keep = p.destination ? '留到这周末' : '保留收藏';
  final action = await sheet<String>(
    context,
    (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: '关闭',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(ctx),
          ),
        ),
        LetterPanel(
          child: Row(
            children: [
              Photo(p.image, width: 82, height: 82),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: serif(18)),
                    Text(
                      '${store.sources(p).first.source} · 刚刚打开',
                      style: const TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(ctx).width >= 385 &&
                  MediaQuery.textScalerOf(ctx).scale(16) < 20)
                const Art('stamp', width: 69, height: 62),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            p.destination ? '这家留到周末吗？' : '看完这条了吗？',
            textAlign: TextAlign.center,
            style: serif(30),
          ),
        ),
        LetterButton(
          keep,
          icon: Icons.bookmark_add_outlined,
          onPressed: () => Navigator.pop(ctx, 'keep'),
        ),
        const SizedBox(height: 12),
        LetterButton(
          '看过了，归档',
          secondary: true,
          onPressed: () => Navigator.pop(ctx, 'read'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, 'later'),
          child: const Text('还没看'),
        ),
      ],
    ),
  );
  if (store.current?.id != p.id) return;
  try {
    if (action != 'keep' && action != 'read') {
      await store.defer();
      return;
    }
    final destination = action == 'keep' && p.destination
        ? Destination.weekend
        : Destination.archive;
    if (onDecision != null) {
      if (context.mounted) await onDecision(destination, action == 'read');
    } else {
      await store.decide(p, destination, read: action == 'read');
    }
  } catch (_) {
    if (context.mounted) notice(context, '没能保存，请再试一次');
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({
    required this.onPaste,
    required this.onSettings,
    required this.onTour,
  });
  final VoidCallback onPaste, onSettings, onTour;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (ctx, b) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: b.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Row(
              children: [
                Transform.rotate(
                  angle: -.14,
                  child: const Stack(
                    clipBehavior: ui.Clip.none,
                    children: [
                      Icon(Icons.mail_outline_rounded, color: orange, size: 31),
                      Positioned(
                        right: -10,
                        top: -15,
                        child: LetterSun(size: 23),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text('链记', style: serif(21)),
                const Spacer(),
                IconButton(
                  tooltip: '设置',
                  onPressed: onSettings,
                  icon: const Icon(Icons.account_circle_outlined, color: muted),
                ),
              ],
            ),
            Art(
              'welcome',
              height: (b.maxHeight * .47).clamp(150, 380),
              width: b.maxWidth,
            ),
            Stack(
              clipBehavior: ui.Clip.none,
              children: [
                Text('这周末去哪儿？', textAlign: TextAlign.center, style: serif(36)),
                const Positioned(
                  right: -6,
                  top: -24,
                  child: LetterSun(size: 44),
                ),
              ],
            ),
            const Text(
              '把探店链接放一起\n挑几家，发给朋友选',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, height: 1.65, color: muted),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: LetterButton(
                '粘贴链接',
                icon: Icons.content_paste_rounded,
                onPressed: onPaste,
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => openExample(context),
                  child: const Text('先看一张示例 ↗'),
                ),
                TextButton(onPressed: onTour, child: const Text('试试抽卡')),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Finish extends StatelessWidget {
  const _Finish({
    required this.store,
    required this.onUndo,
    required this.onList,
    required this.onPaste,
  });
  final WeekendStore store;
  final VoidCallback onUndo, onList, onPaste;
  @override
  Widget build(BuildContext context) {
    final ps = store.candidates;
    final total = store.total;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 19;
    return LayoutBuilder(
      builder: (ctx, b) {
        // Leave room for the candidate ticket and undo without overlaying the art.
        final height = (b.maxHeight * (ps.isEmpty ? .33 : .20)).clamp(
          120.0,
          320.0,
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 19),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: b.maxHeight),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: reduced ? 0 : 200),
              builder: (_, value, child) =>
                  Opacity(opacity: value, child: child),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(9, 8, 0, 4),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text('今天', style: serif(large ? 23 : 28)),
                            ),
                            const SizedBox(width: 7),
                            const LetterSun(size: 34),
                          ],
                        ),
                      ),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          if (!large)
                            Positioned(
                              right: 0,
                              top: height * .17,
                              child: Art(
                                'stamp',
                                width: math.min(b.maxWidth * .35, height * .8),
                              ),
                            ),
                          Art('done', height: height, width: b.maxWidth),
                        ],
                      ),
                    ],
                  ),
                  if (total > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i < total; i++)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xffdc602e),
                              size: 23,
                            ),
                          ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Flexible(
                          child: SizedBox(width: 51, child: Divider()),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            '$total / $total',
                            style: serif(18, color: muted),
                          ),
                        ),
                        const Flexible(
                          child: SizedBox(width: 51, child: Divider()),
                        ),
                      ],
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CustomPaint(
                      painter: const _Swoosh(),
                      child: Text(
                        total == 0 ? '今天清爽了' : '今天挑完了',
                        style: serif(large ? 34 : 43),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Text(
                    ps.isEmpty ? '有喜欢的去处，随时存下来' : '这周末，挑出了 ${ps.length} 家',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted, fontSize: 18),
                  ),
                  if (store.streak > 1)
                    Text(
                      '连续清理第 ${store.streak} 天',
                      style: const TextStyle(color: muted),
                    ),
                  if (ps.isNotEmpty)
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: onList,
                        child: _Ticket(
                          places: ps,
                          height: (b.maxHeight * .142).clamp(88.0, 140.0),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LetterButton(
                      ps.isEmpty
                          ? '粘贴链接'
                          : ps.length == 1
                          ? '做成去处卡'
                          : '一键成单',
                      icon: Icons.bookmark_add_outlined,
                      onPressed: ps.isEmpty
                          ? onPaste
                          : () => openDraft(context, store, ps),
                    ),
                  ),
                  if (store.canUndo)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: ink,
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: onUndo,
                        icon: const Icon(Icons.undo_rounded, size: 22),
                        label: const Text('撤销上一步'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Swoosh extends CustomPainter {
  const _Swoosh();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * .19, h + 9)
        ..cubicTo(w * .36, h - 13, w * .82, h + 22, w, h)
        ..cubicTo(w * .96, h + 26, w * .41, h - 4, w * .19, h + 9),
      Paint()..color = const Color(0xfffcad74),
    );
  }

  @override
  bool shouldRepaint(_Swoosh oldDelegate) => false;
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.places, required this.height});
  final List<Place> places;
  final double height;
  @override
  Widget build(BuildContext context) {
    final count = places.expand((p) => p.clipIds).toSet().length;
    final n = math.min(places.length, 5);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: CustomPaint(
        painter: const _TicketPaper(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 15, 13, 14),
          child: Column(
            children: [
              SizedBox(
                height: height + 13,
                child: LayoutBuilder(
                  builder: (_, box) {
                    final step = math.min(box.maxWidth / 5.2, height * .7);
                    return Stack(
                      alignment: Alignment.center,
                      fit: StackFit.expand,
                      clipBehavior: ui.Clip.none,
                      children: [
                        for (final (i, p) in places.take(n).indexed)
                          TweenAnimationBuilder<double>(
                            duration: Duration(
                              milliseconds: reduced ? 0 : 230 + i * 26,
                            ),
                            tween: Tween(begin: 0, end: 1),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, child) {
                              final x = i - (n - 1) / 2;
                              return Transform.translate(
                                offset: Offset(x * step * v, x.abs() * 4),
                                child: Transform.rotate(
                                  angle: x * .084 * v,
                                  child: child,
                                ),
                              );
                            },
                            child: Center(
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: cream,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x473b230c),
                                      blurRadius: 5,
                                      offset: Offset(1, 3),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(4),
                                child: Photo(
                                  p.image,
                                  width: step * 1.05,
                                  height: height - 10,
                                  radius: 1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Expanded(child: Divider(indent: 24, endIndent: 16)),
                  Flexible(
                    flex: 3,
                    child: Text(
                      '$count 条链接 · ${places.length} 家候选',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted, fontSize: 16),
                    ),
                  ),
                  const Expanded(child: Divider(indent: 16, endIndent: 24)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketPaper extends CustomPainter {
  const _TicketPaper();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ticket = Path()..addRect(Offset.zero & size);
    final punches = Path();
    for (final dx in [0.0, w]) {
      for (final dy in [0.0, h - 38, h]) {
        punches.addOval(
          Rect.fromCircle(
            center: Offset(dx, dy),
            radius: dy == 0 || dy == h ? 12 : 8,
          ),
        );
      }
    }
    final paper = Path.combine(PathOperation.difference, ticket, punches);
    canvas.drawShadow(paper, const Color(0x4dab651c), 4, false);
    canvas.drawPath(paper, Paint()..color = const Color(0xfffff3e3));
    canvas.drawPath(
      paper,
      Paint()
        ..color = const Color(0xffeed3b4)
        ..strokeWidth = .8
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_TicketPaper oldDelegate) => false;
}
