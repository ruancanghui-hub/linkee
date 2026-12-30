part of 'today.dart';

// Let the page win vertical movement. A fast fling never overrides the final
// displacement, and a drag beginning at the screen edge belongs to iOS.
class _CardDrag extends OneSequenceGestureRecognizer {
  late double screenWidth;
  late bool Function() enabled;
  late ValueChanged<double> move;
  late ValueChanged<bool> release;
  int? _pointer;
  Offset _start = Offset.zero;
  bool _locked = false;

  @override
  String get debugDescription => 'weekend card';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_pointer != null) {
      _end(cancel: true);
      return;
    }
    if (!enabled() ||
        event.position.dx < 20 ||
        event.position.dx > screenWidth - 20) {
      return;
    }
    _pointer = event.pointer;
    _start = event.position;
    startTrackingPointer(event.pointer);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    final delta = event.position - _start;
    if (event is PointerMoveEvent) {
      if (!_locked) {
        if (delta.dy.abs() > 8 && delta.dx.abs() <= delta.dy.abs() * 1.3) {
          _end(cancel: true);
          return;
        }
        if (delta.dx.abs() <= 8 || delta.dx.abs() <= delta.dy.abs() * 1.3) {
          return;
        }
        resolve(GestureDisposition.accepted);
        if (_pointer == null) return;
        _locked = true;
      }
      move(delta.dx);
    } else if (event is PointerUpEvent) {
      if (_locked) move(delta.dx);
      _end(cancel: false);
    } else if (event is PointerCancelEvent) {
      _end(cancel: true);
    }
  }

  void _end({required bool cancel}) {
    final id = _pointer;
    if (id == null) return;
    _pointer = null;
    stopTrackingPointer(id);
    if (_locked) {
      _locked = false;
      release(cancel);
    } else {
      resolve(GestureDisposition.rejected);
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (_pointer == pointer) _end(cancel: true);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}
}

class _SwipeCard extends StatefulWidget {
  const _SwipeCard({
    required super.key,
    required this.store,
    required this.place,
    required this.height,
    required this.onOpen,
    required this.enabled,
    required this.onDecision,
    required this.returnSide,
  });
  final WeekendStore store;
  final Place place;
  final double height;
  final VoidCallback onOpen;
  final bool Function() enabled;
  final ValueChanged<Destination> onDecision;
  final double returnSide;
  @override
  State<_SwipeCard> createState() => _SwipeState();
}

class _SwipeState extends State<_SwipeCard>
    with SingleTickerProviderStateMixin {
  static const threshold = .28;
  late final _offset = AnimationController.unbounded(vsync: this);
  final _cue = ValueNotifier<int>(0);
  _CardDrag? _gesture;
  bool _crossed = false, _tracking = false, _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced && _offset.isAnimating) _offset.value = 0;
  }

  @override
  void initState() {
    super.initState();
    if (widget.returnSide != 0) _returnCard();
  }

  @override
  void didUpdateWidget(_SwipeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.place.id != widget.place.id) _returnCard();
  }

  void _returnCard() {
    _crossed = _tracking = false;
    // A finger may still be resting on the previous card after a button tap.
    interrupt();
    _cue.value = 0;
    _offset.value = _reduced ? 0 : widget.returnSide * .88;
    if (_offset.value != 0) {
      _offset.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _offset.dispose();
    _cue.dispose();
    super.dispose();
  }

  void interrupt() {
    _gesture?._end(cancel: true);
  }

  Future<void> restore() async {
    _crossed = _tracking = false;
    _cue.value = 0;
    if (_offset.value == 0) return;
    if (_reduced) {
      _offset.value = 0;
      return;
    }
    try {
      await _offset
          .animateTo(
            0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
          )
          .orCancel;
    } on TickerCanceled {
      // A new day, a tab switch or Reduce Motion may interrupt a reset.
    }
  }

  Future<void> depart(Destination dest) async {
    _tracking = false;
    final sign = dest == Destination.trash ? -1 : 1;
    _crossed = false;
    if (_reduced) return;
    _cue.value = sign;
    final byButton = _offset.value == 0;
    await _offset
        .animateTo(
          sign * 1.19,
          duration: const Duration(milliseconds: 180),
          curve: byButton ? Curves.easeInOutCubic : Curves.easeOutQuad,
        )
        .orCancel;
  }

  bool get atRest => widget.enabled() && !_offset.isAnimating && !_tracking;

  void _move(double amount) {
    if (!_tracking && !atRest) return;
    _tracking = true;
    _offset.value = amount.clamp(-1.15, 1.15);
    final reached = amount.abs() >= threshold;
    if (reached && !_crossed) {
      HapticFeedback.selectionClick();
      _crossed = true;
    }
    _cue.value = reached ? amount.sign.toInt() : 0;
  }

  void _release(bool cancel) {
    if (!_tracking) return;
    _tracking = false;
    if (cancel || _offset.value.abs() < threshold || !widget.enabled()) {
      restore();
      return;
    }
    widget.onDecision(
      _offset.value < 0
          ? Destination.trash
          : widget.place.destination
          ? Destination.weekend
          : Destination.archive,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final next = s.queue.length > 1 ? s.byId(s.queue[1]) : null;
    final screenWidth = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final position = s.resolved.length + 1;
        return Stack(
          clipBehavior: ui.Clip.none,
          children: [
            for (int i = s.queue.length - 1; i >= 1; i--)
              Positioned(
                top: i == 1 ? -10 : -9,
                left: i == 1 ? 20 : 34,
                right: i == 1 ? 36 : 24,
                bottom: 28,
                child: AnimatedBuilder(
                  animation: _offset,
                  builder: (_, child) {
                    final t = _reduced
                        ? 0.0
                        : _offset.value.abs().clamp(0.0, 1.0);
                    return Opacity(
                      opacity: i == 1 ? 1 - t : 1,
                      child: Transform.rotate(
                        angle: i == 1 ? -.048 : .05 - .098 * t,
                        child: child,
                      ),
                    );
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: i == 1
                          ? const Color(0xfff3c09d)
                          : const Color(0xffbbba93),
                    ),
                  ),
                ),
              ),
            if (next != null && !_reduced)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _offset,
                      builder: (_, child) {
                        final t = _offset.value.abs().clamp(0.0, 1.0);
                        return Opacity(
                          opacity: (t * 12).clamp(0, 1),
                          child: Transform.scale(
                            scale: .96 + .04 * t,
                            child: Transform.rotate(
                              angle: -.037 * (1 - t),
                              child: child,
                            ),
                          ),
                        );
                      },
                      // A longer branch name on the next card may need a
                      // second line. Give it its natural height before fitting
                      // it behind this card, including after a deferral.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: width,
                          child: RepaintBoundary(
                            child: _Postcard(
                              store: s,
                              place: next,
                              position: position + 1,
                              height: widget.height,
                              preview: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            RawGestureDetector(
              key: const ValueKey('swipe-card'),
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              gestures: {
                _CardDrag: GestureRecognizerFactoryWithHandlers<_CardDrag>(
                  _CardDrag.new,
                  (drag) {
                    _gesture = drag;
                    drag.screenWidth = screenWidth;
                    drag.enabled = () => atRest;
                    drag.move = (dx) => _move(dx / width);
                    drag.release = _release;
                  },
                ),
              },
              child: AnimatedBuilder(
                animation: _offset,
                builder: (_, child) {
                  final f = _reduced ? 0.0 : _offset.value;
                  final lift = math.min(f.abs() / threshold, 1.0);
                  return IgnorePointer(
                    ignoring: !atRest,
                    child: Transform.translate(
                      offset: Offset(f * width, -6 * lift),
                      child: Transform.rotate(
                        angle: (f * .25).clamp(-math.pi / 36, math.pi / 36),
                        child: child,
                      ),
                    ),
                  );
                },
                child: RepaintBoundary(
                  child: _Postcard(
                    key: ValueKey(widget.place.id),
                    store: s,
                    place: widget.place,
                    height: widget.height,
                    position: position,
                    cue: _cue,
                    onOpen: widget.onOpen,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Postcard extends StatelessWidget {
  const _Postcard({
    super.key,
    required this.store,
    required this.place,
    required this.height,
    required this.position,
    this.preview = false,
    this.onOpen,
    this.cue,
  });
  final WeekendStore store;
  final Place place;
  final double height;
  final int position;
  final bool preview;
  final VoidCallback? onOpen;
  final ValueNotifier<int>? cue;
  @override
  Widget build(BuildContext context) {
    final p = place;
    final items = store.sources(p);
    final first =
        items
            .where((c) => c.pending && store.owner(c)?.id == p.id)
            .firstOrNull ??
        items.first;
    final source = items.length == 1 ? first.source : '${items.length} 条依据';
    final hint = store.demoMode
        ? switch (p.id) {
            'north' => '在剧院旁，散场后想去坐坐',
            'noodles' => '想试试这里的手工面',
            'tart' => '把甜点留到最后',
            _ => p.reason,
          }
        : p.reason.isNotEmpty
        ? p.reason
        : p.address.isNotEmpty
        ? p.address
        : p.destination
        ? '看看这家，适不适合周末去'
        : '普通收藏 · 右滑归档';
    String digits(int n) => n.toString().padLeft(2, '0');
    final counter = '${digits(position)} / ${digits(store.total)}';
    final link = first.url.isEmpty
        ? '补充资料'
        : items.length == 1
        ? '看原帖 ↗'
        : '看依据 ↗';
    final large = MediaQuery.textScalerOf(context).scale(16) > 19;
    final stamp = !large && MediaQuery.sizeOf(context).width >= 355;
    Widget badge(int direction) {
      final icon = direction != 0
          ? (direction > 0 ? Icons.check_rounded : Icons.delete_outline_rounded)
          : items.length != 1
          ? Icons.layers_outlined
          : switch (first.source) {
              'B站' => Icons.play_arrow_rounded,
              '大众点评' => Icons.directions_run_rounded,
              _ => null,
            };
      return _Pill(
        direction == 0
            ? source
            : direction < 0
            ? '松手丢弃'
            : p.destination
            ? '松手保留'
            : '松手归档',
        icon: icon,
        action: direction,
      );
    }

    // Keep the release prompt on the part of the card still in view.
    Widget badges(int direction) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 6,
      runSpacing: 5,
      children: [
        if (direction < 0) _Pill(counter),
        badge(direction),
        if (direction >= 0) _Pill(counter),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xfffffaf3), Color(0xfffdf2e4)],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0xfff3ddc6), width: .7),
        boxShadow: const [
          BoxShadow(
            color: Color(0x284b230a),
            blurRadius: 18,
            offset: Offset(0, 9),
          ),
          BoxShadow(
            color: Color(0x27b2682b),
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              liveRegion: true,
              onTap: onOpen,
              label:
                  '${p.name}，第 $position 张，共 ${store.total} 张，$hint，$source，$link',
              child: ExcludeSemantics(
                child: GestureDetector(
                  onTap: onOpen,
                  child: Stack(
                    children: [
                      Photo(
                        p.image,
                        width: double.infinity,
                        height: height,
                        radius: 16,
                      ),
                      Positioned(
                        top: 11,
                        left: 11,
                        right: 11,
                        child: cue == null
                            ? badges(0)
                            : ValueListenableBuilder<int>(
                                valueListenable: cue!,
                                builder: (_, value, _) => badges(value),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 10, 0, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: serif(23),
                          maxLines: large ? null : 2,
                          overflow: large ? null : TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hint,
                          style: const TextStyle(fontSize: 15.5, color: muted),
                          maxLines: large ? null : 2,
                          overflow: large ? null : TextOverflow.ellipsis,
                        ),
                        Row(
                          children: [
                            Flexible(
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: onOpen,
                                child: Text(link),
                              ),
                            ),
                            if (!preview && !store.demoMode)
                              IconButton(
                                tooltip: '修改名称和去向',
                                onPressed: () => managePlace(context, store, p),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 17,
                                  color: muted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (stamp)
                    Transform.scale(
                      scale: 1.23,
                      alignment: Alignment.center,
                      child: const Art('stamp', width: 108, height: 78),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {this.icon, this.action = 0});
  final String label;
  final IconData? icon;
  final int action;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: action == 0
          ? const Color(0xd043301d)
          : action > 0
          ? const Color(0xffbe4214)
          : ink,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: action == 0 ? 11 : 13,
        vertical: 6,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: action == 0 ? 16 : 20, color: cream),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: action == 0 ? 14 : 16,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
