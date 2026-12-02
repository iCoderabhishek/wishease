import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'script_title_paths.g.dart';

/// Gold ink for "Make a wish" on dark backgrounds.
const goldInk = [Color(0xFFF6DCA8), Color(0xFFD9B47A), Color(0xFFB0824A)];

/// Width over height of the "Make a wish" ink.
const scriptTitleAspectRatio = scriptTitleWidth / scriptTitleHeight;

/// "Make a wish" in ink, driven from outside.
///
/// [write] goes from 0 (blank) to 1 (fully written). A pen follows each
/// letter's centre line (see `tool/script_title/generate.py`) and reveals
/// the GreatVibes outline under it. [shine], when given, sweeps a band of
/// light across the finished letters as it goes from 0 to 1.
///
/// Fills the width it's given and sizes its height to match.
class ScriptInk extends StatelessWidget {
  const ScriptInk({
    super.key,
    required this.write,
    required this.colors,
    this.shine,
  });

  final Animation<double> write;
  final Animation<double>? shine;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: scriptTitleText,
      header: true,
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: scriptTitleAspectRatio,
          child: CustomPaint(
            painter: _InkPainter(write: write, shine: shine, colors: colors),
          ),
        ),
      ),
    );
  }
}

/// "Make a wish" that writes itself each time [play] turns true.
class HandwrittenTitle extends StatefulWidget {
  const HandwrittenTitle({
    super.key,
    required this.width,
    required this.colors,
    this.play = true,
    this.written = false,
  });

  final double width;
  final List<Color> colors;

  /// Writes the title each time this turns true.
  final bool play;

  /// Starts fully written, instead of writing on first show.
  final bool written;

  @override
  State<HandwrittenTitle> createState() => _HandwrittenTitleState();
}

class _HandwrittenTitleState extends State<HandwrittenTitle>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
    value: widget.written ? 1 : 0,
  );
  late final _write = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutSine,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play && !widget.written) _start();
  }

  @override
  void didUpdateWidget(HandwrittenTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) _start();
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _write.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: ScriptInk(write: _write, colors: widget.colors),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({required this.write, required this.shine, required this.colors})
    : super(repaint: Listenable.merge([write, ?shine]));

  final Animation<double> write;
  final Animation<double>? shine;
  final List<Color> colors;

  static final _outline = _buildOutline();
  static final _pen = _PenPath.build();

  /// The pen is wider than the ink, so anti-aliased edges and the thick
  /// parts of each stroke are fully revealed as it passes.
  static const _penScale = 1.35;
  static const _penMargin = 1.6;

  /// Over the last part of the writing, any ink the pen missed (stroke
  /// tips, joins) fades in, so the title settles instead of snapping.
  static const _settleFrom = 0.78;

  static const _bounds = Rect.fromLTWH(
    0,
    0,
    scriptTitleWidth,
    scriptTitleHeight,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final t = write.value;
    if (t <= 0) return;

    canvas.save();
    canvas.scale(size.width / scriptTitleWidth);

    final ink = Paint()
      ..shader = ui.Gradient.linear(
        _bounds.topLeft,
        _bounds.bottomRight,
        colors,
        colors.length == 1
            ? null
            : List.generate(colors.length, (i) => i / (colors.length - 1)),
      );

    Offset? tip;
    if (t < 1) {
      // Pen marks as a mask, then only the ink under them.
      canvas.saveLayer(_bounds.inflate(10), Paint());
      tip = _pen.paintUpTo(canvas, t * _pen.length, _penScale, _penMargin);
      canvas.drawPath(
        _outline,
        Paint()
          ..shader = ink.shader
          ..blendMode = BlendMode.srcIn,
      );
      canvas.restore();

      final settle = ((t - _settleFrom) / (1 - _settleFrom)).clamp(0.0, 1.0);
      if (settle > 0) {
        final a = Curves.easeIn.transform(settle);
        canvas.saveLayer(
          _bounds.inflate(10),
          Paint()..color = Color.fromRGBO(0, 0, 0, a),
        );
        canvas.drawPath(_outline, ink);
        canvas.restore();
      }
    } else {
      canvas.drawPath(_outline, ink);
    }

    // Soft wet-ink glow at the pen tip. Fades out before the end.
    if (tip != null) {
      final glow = (1 - t / 0.9).clamp(0.0, 1.0) * math.min(1, t * 8);
      if (glow > 0) {
        canvas.drawCircle(
          tip,
          6,
          Paint()
            ..shader = ui.Gradient.radial(tip, 6, [
              colors.first.withValues(alpha: 0.45 * glow),
              colors.first.withValues(alpha: 0),
            ]),
        );
      }
    }

    final s = shine?.value ?? 0;
    if (s > 0 && s < 1) {
      // A diagonal band of light, clipped to the letters.
      const band = 70.0;
      final x = ui.lerpDouble(-band, _bounds.width + band, s)!;
      canvas.drawPath(
        _outline,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            Offset(x - band / 2, 0),
            Offset(x + band / 2, _bounds.height * 0.4),
            const [Color(0x00FFFFFF), Color(0x8CFFF4DD), Color(0x00FFFFFF)],
            const [0, 0.5, 1],
          ),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_InkPainter old) =>
      old.write != write || old.shine != shine || old.colors != colors;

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
  static const _lift = 8.0;

  /// Time spent on a dot, in em/100 units of writing.
  static const _dot = 10.0;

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
  Offset? paintUpTo(
    Canvas canvas,
    double distance,
    double scale,
    double margin,
  ) {
    final line = Paint()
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
      if (seg.a == seg.b) {
        // A dot swells as the pen presses down.
        canvas.drawCircle(
          seg.a,
          (seg.ra * scale + margin) * Curves.easeOut.transform(f),
          dab,
        );
      } else {
        line.strokeWidth = 2 * (math.max(seg.ra, seg.rb) * scale + margin);
        canvas.drawLine(seg.a, end, line);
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
