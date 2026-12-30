import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart' show Get, Inst;
import '../../core/services/incoming_share_coordinator.dart';
import '../../core/services/local_profile_service.dart';
import 'import_service.dart';
import 'intake.dart';
import 'kit.dart';
import 'library.dart';
import 'lists.dart';
import 'native_bridge.dart';
import 'store.dart' hide Clip;
import 'today.dart';

class WeekendRoot extends StatefulWidget {
  const WeekendRoot({super.key, this.load = WeekendStore.load});
  final Future<WeekendStore> Function() load;
  @override
  State<WeekendRoot> createState() => _WeekendRootState();
}

class _WeekendRootState extends State<WeekendRoot> with WidgetsBindingObserver {
  WeekendStore? _store;
  WeekendImports? _imports;
  Timer? _midnight;
  final _shell = GlobalKey<_WeekendShellState>();
  bool _failed = false, _refreshing = false, _queued = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    IncomingShareCoordinator.instance.addRefreshListener(_refresh);
    unawaited(_refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    if (_refreshing) {
      _queued = true;
      return;
    }
    _refreshing = true;
    try {
      if (_store == null) {
        final s = Get.isRegistered<WeekendStore>()
            ? Get.find<WeekendStore>()
            : await widget.load();
        if (!mounted) return;
        if (!Get.isRegistered<WeekendStore>()) Get.put(s, permanent: true);
        if (s.nickname.isEmpty && Get.isRegistered<LocalProfileService>()) {
          final nick = Get.find<LocalProfileService>().nickname;
          if (nick != LocalProfileService.defaultNickname) s.nickname = nick;
        }
        _imports = WeekendImports(s);
        s.addListener(_changed);
        // An extension/legacy import failure must not block the local collection.
        _store = s;
      }
      final imports = _imports!;
      final added = await imports.refresh();
      if (!mounted) return;
      // The native reply can arrive after the frame that imported the links.
      // Schedule a fresh frame with the reply so a tap works even while idle.
      final widgetTap = await WeekendNative.takeWidgetTap();
      if (!mounted) return;
      final duplicate = imports.duplicate;
      setState(() => _failed = false);
      final now = _store!.now;
      _midnight?.cancel();
      _midnight = Timer(
        DateTime(now.year, now.month, now.day + 1).difference(now) +
            const Duration(seconds: 1),
        _refresh,
      );
      if (!widgetTap && duplicate == null && added == 0) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widgetTap) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          _shell.currentState?.choose(
            _store!.finished && _store!.candidates.isNotEmpty ? 1 : 0,
          );
        }
        if (duplicate != null) {
          final place = imports.store.owner(duplicate);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(added > 0 ? '已暂存 $added 条，其余链接已存过' : '已经存过了'),
              action: place == null
                  ? null
                  : SnackBarAction(
                      label: added > 0 ? '查看重复项' : '查看',
                      onPressed: () =>
                          managePlace(context, imports.store, place),
                    ),
            ),
          );
        } else if (added > 0) {
          notice(context, '已暂存 $added 条 · 待整理 ${imports.store.pending} 条');
        }
      });
    } catch (_) {
      if (mounted) {
        _store?.deal();
        setState(() => _failed = true);
      }
    } finally {
      _refreshing = false;
      if (_queued) {
        _queued = false;
        unawaited(_refresh());
      }
    }
  }

  void _changed() {
    unawaited(_imports!.sync());
    _imports!.enrichPending();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    IncomingShareCoordinator.instance.removeRefreshListener(_refresh);
    _midnight?.cancel();
    _imports?.store.removeListener(_changed);
    _imports?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_store == null) {
      return Scaffold(
        body: Paper(
          child: SafeArea(
            child: Center(
              child: _failed
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Art('mail', height: 130),
                          Text('暂时没能读取收藏', style: serif(24)),
                          const SizedBox(height: 18),
                          LetterButton('重试', onPressed: _refresh),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        ),
      );
    }
    return WeekendShell(
      key: _shell,
      store: _store!,
      retry: _failed ? _refresh : null,
    );
  }
}

class WeekendShell extends StatefulWidget {
  const WeekendShell({
    super.key,
    required this.store,
    this.retry,
    this.initialTab = 0,
  });
  final WeekendStore store;
  final VoidCallback? retry;
  final int initialTab;
  @override
  State<WeekendShell> createState() => _WeekendShellState();
}

class _WeekendShellState extends State<WeekendShell> {
  late int tab = widget.initialTab;
  void choose(int i) => setState(() => tab = i);
  void _tour() {
    pushLetter<void>(context, WeekendShell(store: WeekendStore.demo()));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Scaffold(
      body: Paper(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 630),
              child: Column(
                children: [
                  if (s.demoMode)
                    Row(
                      children: [
                        const SizedBox(width: 18),
                        const Expanded(
                          child: Text(
                            '示例体验 · 不会写入收藏',
                            style: TextStyle(color: muted, fontSize: 14),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.maybePop(context),
                          child: const Text('退出示例'),
                        ),
                      ],
                    ),
                  if (widget.retry != null)
                    TextButton(
                      onPressed: widget.retry,
                      child: const Text('有资料暂未同步，点此重试'),
                    ),
                  Expanded(
                    child: switch (tab) {
                      0 => WeekendToday(
                        store: s,
                        onList: () => choose(1),
                        onSettings: () => pushLetter<void>(
                          context,
                          WeekendSettings(store: s, onTour: _tour),
                        ),
                        onTour: _tour,
                      ),
                      1 => WeekendLists(store: s, onToday: () => choose(0)),
                      _ => WeekendLibrary(
                        store: s,
                        onToday: () => choose(0),
                        onTour: _tour,
                      ),
                    },
                  ),
                  const Divider(height: 1, thickness: .6),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        for (final (i, item) in const [
                          '今天',
                          '清单',
                          '收藏',
                        ].indexed)
                          Expanded(
                            child: Semantics(
                              selected: tab == i,
                              button: true,
                              child: InkWell(
                                onTap: () => choose(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CustomPaint(
                                        size: const Size(34, 27),
                                        painter: _TabIllustration(i, tab == i),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item,
                                        style: TextStyle(
                                          color: tab == i ? orange : muted,
                                          fontWeight: tab == i
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabIllustration extends CustomPainter {
  const _TabIllustration(this.tab, this.active);
  final int tab;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    final body = Paint()
      ..color = active ? const Color(0xffdb5b2d) : muted
      ..style = active ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.75;
    final pen = Paint()
      ..color = active ? cream : muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (tab) {
      case 0:
        for (final front in [false, true]) {
          canvas.save();
          canvas.translate(front ? 22 : 12, front ? 15 : 11);
          canvas.rotate(front ? .19 : -.2);
          final tile = RRect.fromRectAndRadius(
            const Rect.fromLTWH(-9.5, -10, 19, 20),
            const Radius.circular(3),
          );
          if (front) {
            canvas.drawRRect(tile.inflate(1.45), Paint()..color = cream);
          }
          canvas.drawRRect(tile, body);
          if (front) {
            canvas.drawPath(
              Path()
                ..moveTo(0, -6)
                ..quadraticBezierTo(1, -1, 5, 0)
                ..quadraticBezierTo(1, 1, 0, 6)
                ..quadraticBezierTo(-1, 1, -5, 0)
                ..quadraticBezierTo(-1, -1, 0, -6),
              Paint()..color = pen.color,
            );
          }
          canvas.restore();
        }
      case 1:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5.5, 2, 23, 23),
            const Radius.circular(4),
          ),
          body,
        );
        for (final y in [9.5, 17.5]) {
          canvas.drawPath(
            Path()
              ..moveTo(9, y)
              ..lineTo(11, y + 1.9)
              ..lineTo(14, y - 1.7)
              ..moveTo(18, y)
              ..lineTo(24, y),
            pen,
          );
        }
      case 2:
        canvas.drawPath(
          Path()
            ..moveTo(7, 6)
            ..quadraticBezierTo(7, 2, 11, 2)
            ..lineTo(23, 2)
            ..quadraticBezierTo(27, 2, 27, 6)
            ..lineTo(27, 24)
            ..lineTo(17, 19)
            ..lineTo(7, 24)
            ..close(),
          body,
        );
    }
  }

  @override
  bool shouldRepaint(_TabIllustration oldDelegate) =>
      oldDelegate.tab != tab || oldDelegate.active != active;
}
