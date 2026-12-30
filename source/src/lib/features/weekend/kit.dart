import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data' show Float32List;
import 'dart:ui' as ui show PictureRecorder, Image, ImageShader;
import 'dart:ui' show PointMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const ink = Color(0xff402515),
    muted = Color(0xff735441),
    orange = Color(0xffaf3812),
    cream = Color(0xfffff9f0),
    line = Color(0xffdfc8af);
TextStyle serif(double size, {Color color = ink}) => TextStyle(
  color: color,
  fontSize: size,
  height: 1.27,
  fontWeight: FontWeight.w600,
  fontFamily: 'LetterSong',
  fontFamilyFallback: const ['Songti SC', 'STSong', 'Georgia', 'serif'],
);

ThemeData letterTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: cream,
  visualDensity: VisualDensity.standard,
  colorScheme: const ColorScheme.light(
    primary: orange,
    secondary: muted,
    onSurface: ink,
    surface: cream,
    surfaceContainerHighest: Color(0xfff5e8d8),
    outline: muted,
  ),
  textTheme: Typography.blackCupertino.apply(bodyColor: ink, displayColor: ink),
  dividerColor: line,
  dividerTheme: const DividerThemeData(color: line),
  appBarTheme: const AppBarTheme(
    backgroundColor: cream,
    foregroundColor: ink,
    scrolledUnderElevation: 0,
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(minimumSize: const Size.square(48)),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: orange,
      minimumSize: const Size(48, 48),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: cream,
    hintStyle: const TextStyle(color: muted),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: line),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
  ),
);

void notice(BuildContext context, String message) {
  final host = ScaffoldMessenger.of(context);
  host.clearSnackBars();
  host.showSnackBar(
    SnackBar(
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
      content: Text(
        message,
        style: const TextStyle(fontSize: 15, color: Colors.white),
      ),
    ),
  );
}

Future<T?> pushLetter<T>(BuildContext context, Widget page) {
  final reduced = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context).push<T>(
    reduced
        ? PageRouteBuilder<T>(
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => page,
          )
        : MaterialPageRoute<T>(builder: (_) => page),
  );
}

Future<T?> sheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: cream,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              builder(ctx),
            ],
          ),
        ),
      ),
    );
Future<bool> confirmLetter(
  BuildContext context,
  String title,
  String subtitle,
  String action,
) async =>
    await sheet<bool>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: serif(25)),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: const TextStyle(color: muted, fontSize: 16, height: 1.5),
          ),
          const SizedBox(height: 20),
          LetterButton(action, onPressed: () => Navigator.pop(ctx, true)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
        ],
      ),
    ) ??
    false;

Future<bool> openSource(
  BuildContext context,
  String url, {
  bool demo = false,
}) async {
  final uri = Uri.tryParse(url);
  if (demo) {
    notice(context, '这是示例出处，真实收藏会在原应用打开');
    return false;
  }
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty) {
    notice(context, '请先在收藏里补充网址');
    return false;
  }
  Future<bool> launch(LaunchMode mode) async {
    try {
      return await launchUrl(uri, mode: mode);
    } catch (_) {
      return false;
    }
  }

  if (await launch(LaunchMode.externalApplication)) return true;
  if (!context.mounted) return false;
  final choice = await sheet<String>(
    context,
    (ctx) => Column(
      children: [
        Text('暂时没能打开原帖', style: serif(23)),
        const SizedBox(height: 10),
        LetterButton('用网页打开', onPressed: () => Navigator.pop(ctx, 'web')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, 'copy'),
          child: const Text('复制原链'),
        ),
      ],
    ),
  );
  if (choice == 'web' && await launch(LaunchMode.inAppBrowserView)) return true;
  if (choice != null) {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) notice(context, '原链已复制');
  }
  return false;
}

class Art extends StatelessWidget {
  const Art(
    this.name, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });
  final String name;
  final double? width, height;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/weekend/$name.png',
    width: width,
    height: height,
    fit: fit,
    excludeFromSemantics: true,
    cacheWidth: ((width?.isFinite == true ? width! : 300) * 3).round(),
    filterQuality: FilterQuality.medium,
  );
}

class Photo extends StatelessWidget {
  const Photo(
    this.image, {
    super.key,
    this.width,
    this.height,
    this.radius = 14,
  });
  final String image;
  final double? width, height;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final src = image;
    Widget placeholder() => const ColoredBox(
      color: Color(0xfff7e4cd),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: .72,
          heightFactor: .8,
          child: Art('mail'),
        ),
      ),
    );
    ImageProvider? provider;
    if (src.startsWith('https://') || src.startsWith('http://')) {
      provider = NetworkImage(src);
    } else if (src.startsWith('/')) {
      provider = FileImage(File(src));
    } else if (const {
      'river',
      'courtyard',
      'north',
      'noodles',
      'tart',
      'clock',
      'tickets',
      'bowl',
      'sweet',
      'willow',
    }.contains(src)) {
      provider = AssetImage('assets/weekend/$src.png');
    }
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: width,
          height: height,
          child: provider == null
              ? placeholder()
              : Image(
                  image: ResizeImage.resizeIfNeeded(
                    width != null && width!.isFinite
                        ? (width! * 3).round()
                        : 1024,
                    null,
                    provider,
                  ),
                  errorBuilder: (_, _, _) => placeholder(),
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                ),
        ),
      ),
    );
  }
}

class Paper extends StatelessWidget {
  const Paper({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xfffff9f1), Color(0xfffcf1e2), Color(0xfffff7ed)],
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _Stationery())),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: const TextStyle(color: ink, fontSize: 16, height: 1.35),
            child: child,
          ),
        ),
      ],
    ),
  );
}

class _Stationery extends CustomPainter {
  const _Stationery();
  // Both layers are shared across pages. Keep raster work during a drag to
  // two small textures, independent of the screen size and device scale.
  static final _grain = _raster(const Size.square(256), _drawGrain);
  static final _corner = _raster(const Size(208, 168), _drawLeaves);
  static final _tile = Paint()
    ..shader = ui.ImageShader(
      _grain,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.low,
    );

  static ui.Image _raster(Size size, void Function(Canvas, Size) draw) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(2);
    draw(canvas, size);
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(
        (size.width * 2).round(),
        (size.height * 2).round(),
      );
    } finally {
      picture.dispose();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(.5);
    canvas.drawRect(Offset.zero & (size * 2), _tile);
    canvas.drawImage(
      _corner,
      Offset(2 * size.width - _corner.width, 0),
      Paint()..filterQuality = FilterQuality.low,
    );
    canvas.restore();
  }

  static void _drawGrain(Canvas canvas, Size size) {
    final random = math.Random(27);
    final lines = Float32List((size.width * size.height / 21).ceil() * 4);
    for (int i = 0; i < lines.length; i += 4) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      lines[i] = x;
      lines[i + 1] = y;
      lines[i + 2] = x + 1 + random.nextDouble();
      lines[i + 3] = y + random.nextDouble() * 2 - 1.6;
    }
    final fiber = Paint()
      ..color = const Color(0x1395663B)
      ..strokeWidth = .5;
    canvas.drawRawPoints(PointMode.lines, lines, fiber);
  }

  static void _drawLeaves(Canvas canvas, Size size) {
    final leaf = Paint()
      ..color = const Color(0x38594322)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.65);
    final shape = Path()
      ..moveTo(-30, 0)
      ..cubicTo(-8, -9, 4, -10, 30, -2)
      ..cubicTo(9, -1, 5, 11, -30, 0);
    for (final (x, y, r) in [
      (9, 12, .55),
      (35, 14, -.6),
      (63, 8, -.95),
      (86, 35, -.69),
      (44, 40, 1.09),
      (6, 66, 1.1),
      (15, 114, -1.0),
      (125, 9, -.68),
      (156, 15, -.89),
      (91, 0, .53),
      (107, 59, -.57),
      (28, 72, -.76),
    ]) {
      canvas.save();
      canvas.translate(size.width - x, y.toDouble());
      canvas.rotate(r);
      canvas.drawPath(shape, leaf);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Stationery old) => false;
}

class LetterButton extends StatefulWidget {
  const LetterButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.secondary = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  @override
  State<LetterButton> createState() => _LetterButtonState();
}

class _LetterButtonState extends State<LetterButton> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final icon = widget.icon;
    final dark = widget.secondary || onPressed == null;
    final color = dark ? muted : Colors.white;
    return AnimatedContainer(
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context)
            ? 0
            : (pressed ? 65 : 125),
      ),
      transform: Matrix4.translationValues(
        0,
        pressed && !MediaQuery.disableAnimationsOf(context) ? 2 : 0,
        0,
      ),
      constraints: const BoxConstraints(minHeight: 55),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dark ? const Color(0xffdfac81) : const Color(0xffcb501e),
          width: .8,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xfffff6e9), Color(0xfffaead7)]
              : const [Color(0xffd95824), Color(0xffc24718), Color(0xffb93e12)],
        ),
        boxShadow: dark || pressed
            ? null
            : const [
                BoxShadow(
                  color: Color(0x4bbb4a17),
                  blurRadius: 10,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          onHighlightChanged: (v) => setState(() => pressed = v),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 23, color: color),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 1.36,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LetterPanel extends StatelessWidget {
  const LetterPanel({super.key, required this.child, this.padding = 14});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: const Color(0xfffff9f1),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xffefddc8), width: .6),
      boxShadow: const [
        BoxShadow(
          color: Color(0x214d290b),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class LetterPage extends StatelessWidget {
  const LetterPage(
    this.title, {
    super.key,
    required this.body,
    this.bottom,
    this.action,
  });
  final String title;
  final Widget body;
  final Widget? bottom, action;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Paper(
      child: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                const BackButton(color: ink),
                Expanded(
                  child: Text(
                    title,
                    style: serif(19),
                    textAlign: TextAlign.center,
                  ),
                ),
                action ?? const SizedBox(width: 48),
              ],
            ),
            Expanded(child: body),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: bottom,
              ),
          ],
        ),
      ),
    ),
  );
}

class LetterSun extends StatelessWidget {
  const LetterSun({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: const _Sunrise(), size: Size.square(size));
}

class _Sunrise extends CustomPainter {
  const _Sunrise();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    final stroke = Paint()
      ..color = const Color(0xffdf712d)
      ..strokeWidth = 2.1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(8, 23)
        ..cubicTo(7.7, 12, 23.7, 11.4, 24, 22.4)
        ..close(),
      Paint()..color = const Color(0xfff79a45),
    );
    canvas.drawPath(
      Path()
        ..moveTo(3, 23.5)
        ..quadraticBezierTo(15, 22.2, 29, 23),
      stroke,
    );
    const pivot = Offset(16, 23);
    for (var i = 0; i < 5; i++) {
      final a = math.pi * (1.1 + i * .20);
      canvas.drawLine(
        pivot + Offset.fromDirection(a, 11.3),
        pivot + Offset.fromDirection(a, i.isEven ? 15.8 : 14.3),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_Sunrise oldDelegate) => false;
}
