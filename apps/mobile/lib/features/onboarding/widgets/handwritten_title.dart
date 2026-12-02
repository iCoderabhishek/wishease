import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'script_title_paths.g.dart';

/// "Make a wish", written out by a pen.
///
/// The letters are the GreatVibes outlines. A pen follows each letter's
/// centre line (see `tool/script_title/generate.py`) and reveals the ink
/// under it, with a short lift between strokes and the i dotted last.
class HandwrittenTitle extends StatefulWidget {
  const HandwrittenTitle({
    super.key,
    required this.fontSize,
    required this.colors,
    this.play = true,
    this.delay = const Duration(milliseconds: 450),
  });

  /// Size as if this were a [Text] in the script font.
  final double fontSize;

  /// Ink colours, left to right.
  final List<Color> colors;

  /// Writes the title each time this turns true. Holds still otherwise.
  final bool play;

  /// Wait before the pen starts, so the page has settled.
  final Duration delay;

  @override
  State<HandwrittenTitle> createState() => _HandwrittenTitleState();
}

class _HandwrittenTitleState extends State<HandwrittenTitle>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (widget.play) _write();
    }
  }

  @override
  void didUpdateWidget(HandwrittenTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) _write();
  }

  Future<void> _write() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    _controller.value = 0;
    await Future<void>.delayed(widget.delay);
    if (!mounted || !widget.play) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.fontSize / 100;
    return Semantics(
      label: scriptTitleText,
      header: true,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size(
            scriptTitleSize.width * scale,
            scriptTitleSize.height * scale,
          ),
          painter: _InkPainter(
            progress: CurvedAnimation(
              parent: _controller,
              curve: Curves.easeInOutSine,
            ),
            colors: widget.colors,
          ),
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({required this.progress, required this.colors})
    : super(repaint: progress);

  final Animation<double> progress;
  final List<Color> colors;

  static final _outline = _buildOutline();
  static final _pen = _PenPath.build();

  /// Extra pen radius over the ink's half-width, in em/100 units, so
  /// anti-aliased edges are fully revealed.
  static const _margin = 1.4;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0) return;

    final s = size.width / scriptTitleSize.width;
    canvas.save();
    canvas.scale(s);

    final bounds =
        Offset.zero & Size(scriptTitleSize.width, scriptTitleSize.height);
    final ink = Paint()
      ..shader = ui.Gradient.linear(
        bounds.topLeft,
        bounds.bottomRight,
        colors,
        colors.length == 1
            ? null
            : List.generate(colors.length, (i) => i / (colors.length - 1)),
      );

    if (t >= 1) {
      canvas.drawPath(_outline, ink);
      canvas.restore();
      return;
    }

    // Lay down the pen's path as a mask, then keep only the ink under it.
    canvas.saveLayer(bounds.inflate(8), Paint());
    final tip = _pen.paintUpTo(canvas, t * _pen.length, _margin);
    canvas.drawPath(_outline, ink..blendMode = BlendMode.srcIn);
    canvas.restore();

    // Wet-ink glint at the pen tip.
    if (tip != null) {
      final glow = math.sin(t * math.pi).clamp(0.0, 1.0);
      canvas.drawCircle(
        tip,
        7,
        Paint()
          ..shader = ui.Gradient.radial(tip, 7, [
            colors.first.withValues(alpha: 0.55 * glow),
            colors.first.withValues(alpha: 0),
          ]),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InkPainter old) =>
      old.progress != progress || old.colors != colors;

  static Path _buildOutline() {
    final path = Path()..fillType = PathFillType.nonZero;
    final o = scriptTitleOutline;
    var i = 0;
    while (i < o.length) {
      switch (o[i].toInt()) {
        case 0:
          path.moveTo(o[i + 1], o[i + 2]);
          i += 3;
        case 1:
          path.lineTo(o[i + 1], o[i + 2]);
          i += 3;
        case 2:
          path.quadraticBezierTo(o[i + 1], o[i + 2], o[i + 3], o[i + 4]);
          i += 5;
        case 3:
          path.cubicTo(
            o[i + 1],
            o[i + 2],
            o[i + 3],
            o[i + 4],
            o[i + 5],
            o[i + 6],
          );
          i += 7;
        default:
          path.close();
          i += 1;
      }
    }
    return path;
  }
}

/// The pen's journey: every stroke laid end to end, with time between
/// strokes for lifting the pen.
class _PenPath {
  _PenPath(this._segments, this.length);

  /// Pause for a pen lift, in em/100 units of writing.
  static const _lift = 10.0;

  /// Time spent on a dot, in em/100 units of writing.
  static const _dot = 8.0;

  final List<_Segment> _segments;
  final double length;

  static _PenPath build() {
    final segments = <_Segment>[];
    var at = 0.0;
    for (final (k, s) in scriptTitleStrokes.indexed) {
      if (k > 0) at += _lift;
      if (s.length == 3) {
        final p = Offset(s[0], s[1]);
        segments.add(_Segment(p, p, s[2], s[2], at, at + _dot));
        at += _dot;
        continue;
      }
      for (var i = 0; i + 5 < s.length; i += 3) {
        final a = Offset(s[i], s[i + 1]);
        final b = Offset(s[i + 3], s[i + 4]);
        final len = (b - a).distance;
        segments.add(_Segment(a, b, s[i + 2], s[i + 5], at, at + len));
        at += len;
      }
    }
    return _PenPath(segments, at);
  }

  /// Paints the pen's mark up to [distance]. Returns the pen tip, or null
  /// while the pen is lifted.
  Offset? paintUpTo(Canvas canvas, double distance, double margin) {
    final paint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final dab = Paint()..color = const Color(0xFFFFFFFF);
    Offset? tip;
    for (final seg in _segments) {
      if (seg.start >= distance) break;
      final f = seg.end == seg.start
          ? 1.0
          : ((distance - seg.start) / (seg.end - seg.start)).clamp(0.0, 1.0);
      final end = Offset.lerp(seg.a, seg.b, f)!;
      final r = ui.lerpDouble(seg.ra, seg.rb, f)! + margin;
      if (seg.a == seg.b) {
        // A dot grows as the pen presses down.
        canvas.drawCircle(seg.a, r * f, dab);
      } else {
        paint.strokeWidth = 2 * math.max(seg.ra + margin, r);
        canvas.drawLine(seg.a, end, paint);
      }
      tip = f < 1 ? end : null;
    }
    return tip;
  }
}

class _Segment {
  const _Segment(this.a, this.b, this.ra, this.rb, this.start, this.end);

  final Offset a;
  final Offset b;
  final double ra;
  final double rb;
  final double start;
  final double end;
}
