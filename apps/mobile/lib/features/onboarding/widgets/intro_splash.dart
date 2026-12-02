import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import 'handwritten_title.dart';

/// Timeline of the opening sequence, as fractions of [IntroSplash.duration].
abstract final class IntroTimeline {
  static const duration = Duration(milliseconds: 4800);

  /// Warm glow rises out of the dark.
  static const glow = Interval(0, 0.16, curve: Curves.easeOut);

  /// The pen writes "Make a wish".
  static const write = Interval(0.06, 0.6, curve: Curves.easeInOutSine);

  /// Light runs across the wet ink.
  static const shine = Interval(0.58, 0.76, curve: Curves.easeInOut);

  /// The title glides to its place on the first slide.
  static const move = Interval(0.74, 1, curve: Curves.easeInOutCubic);

  /// The dark curtain lifts to show the slide.
  static const curtain = Interval(0.76, 0.97, curve: Curves.easeInOut);

  /// The rest of the slide rises in.
  static const reveal = Interval(0.82, 1, curve: Curves.easeOutCubic);

  /// Where a tap skips to: the title is written, the move begins.
  static const skipTo = 0.74;
}

/// Opening sequence: "Make a wish" written in gold on a dark screen, then
/// handed over to the first slide's title at [target].
class IntroSplash extends StatelessWidget {
  const IntroSplash({
    super.key,
    required this.progress,
    required this.target,
    required this.onSkip,
  });

  final Animation<double> progress;

  /// The first slide's title, in this widget's coordinates. Null until the
  /// slide has been laid out; the title then stays centred.
  final Rect? target;

  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    // drive() only listens to [progress] while the painter does.
    final write = progress.drive(CurveTween(curve: IntroTimeline.write));
    final shine = progress.drive(CurveTween(curve: IntroTimeline.shine));

    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = constraints.biggest;
        final width = (screen.width - 64).clamp(0.0, 440.0);
        final start = Rect.fromCenter(
          center: Offset(screen.width / 2, screen.height * 0.46),
          width: width,
          height: width / scriptTitleAspectRatio,
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSkip,
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, child) {
              final t = progress.value;
              final glow = IntroTimeline.glow.transform(t);
              final curtain = 1 - IntroTimeline.curtain.transform(t);
              final move = IntroTimeline.move.transform(t);
              final rect = Rect.lerp(start, target ?? start, move)!;
              // A slight lift mid-flight, so the move reads as a gesture.
              final lift = -18 * (1 - (2 * move - 1).abs());

              return Stack(
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: curtain,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.night,
                          gradient: RadialGradient(
                            center: const Alignment(0, -0.08),
                            radius: 0.9,
                            colors: [
                              Color.lerp(
                                AppColors.night,
                                const Color(0xFF3A2216),
                                glow,
                              )!,
                              AppColors.night,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: rect.shift(Offset(0, lift)),
                    child: child!,
                  ),
                ],
              );
            },
            child: ScriptInk(write: write, shine: shine, colors: goldInk),
          ),
        );
      },
    );
  }
}
