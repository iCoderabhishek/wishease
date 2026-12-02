import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/constants.dart';
import '../../app/theme.dart';
import '../../app/widgets/brand.dart';
import 'onboarding_slides.dart';
import 'widgets/handwritten_title.dart';
import 'widgets/onboarding_illustrations.dart';

/// Text colour on the dark slide: warm off-white, like the paper.
const _cream = Color(0xFFF7EBDD);

/// Intro slides for first-time users. The last slide carries the sign-in
/// buttons, so there's no extra "Get started" tap (mobile flow doc 2.1).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onContinueWithGoogle,
    required this.onContinueWithPhone,
    this.slides = onboardingSlides,
  });

  final VoidCallback onContinueWithGoogle;
  final VoidCallback onContinueWithPhone;
  final List<OnboardingSlide> slides;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageDuration = Duration(milliseconds: 450);
  static const _pageCurve = Curves.easeOutCubic;

  final _controller = PageController();
  int _index = 0;

  int get _lastIndex => widget.slides.length - 1;
  bool get _isLast => _index == _lastIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the photos now, so they don't pop in mid-swipe.
    for (final asset in [
      AppImages.paper,
      AppImages.logo,
      ...onboardingPhotos,
    ]) {
      precacheImage(AssetImage(asset), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    _controller.animateToPage(
      index,
      duration: _pageDuration,
      curve: _pageCurve,
    );
  }

  double _page() =>
      _controller.hasClients && _controller.position.haveDimensions
      ? _controller.page ?? _index.toDouble()
      : _index.toDouble();

  /// 1 on a dark slide, 0 on a light one, in between while swiping.
  double _darkness() {
    final page = _page();
    final lower = page.floor().clamp(0, _lastIndex);
    final upper = page.ceil().clamp(0, _lastIndex);
    final a = widget.slides[lower].isDark ? 1.0 : 0.0;
    final b = widget.slides[upper].isDark ? 1.0 : 0.0;
    return a + (b - a) * (page - lower).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Android back goes to the previous slide before leaving the app.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1);
      },
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final dark = _darkness();
            final fg = Color.lerp(AppColors.ink, _cream, dark)!;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: dark > 0.5
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: Stack(
                children: [
                  const Positioned.fill(child: PaperBackground()),
                  Positioned.fill(
                    child: Opacity(
                      opacity: dark,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.heroGradient,
                        ),
                      ),
                    ),
                  ),
                  for (final (i, slide) in widget.slides.indexed)
                    if (slide.backdrop != null)
                      _HeroBackdrop(
                        asset: slide.backdrop!,
                        // How far this slide is from the centre, -1 to 1.
                        offset: (i - _page()).clamp(-1.0, 1.0),
                      ),
                  SafeArea(
                    child: Column(
                      children: [
                        _TopBar(
                          foreground: fg,
                          showSkip: !_isLast,
                          onSkip: () => _goTo(_lastIndex),
                        ),
                        Expanded(
                          child: PageView.builder(
                            controller: _controller,
                            itemCount: widget.slides.length,
                            onPageChanged: (i) => setState(() => _index = i),
                            itemBuilder: (context, i) => _SlidePage(
                              slide: widget.slides[i],
                              active: i == _index,
                            ),
                          ),
                        ),
                        _BottomControls(
                          count: widget.slides.length,
                          index: _index,
                          darkness: dark,
                          onNext: () => _goTo(_index + 1),
                          onContinueWithGoogle: widget.onContinueWithGoogle,
                          onContinueWithPhone: widget.onContinueWithPhone,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.foreground,
    required this.showSkip,
    required this.onSkip,
  });

  final Color foreground;
  final bool showSkip;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            const BrandMark(),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: showSkip ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !showSkip,
                child: TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: foreground.withValues(alpha: 0.8),
                    minimumSize: const Size(64, 44),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Skip'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide, required this.active});

  final OnboardingSlide slide;

  /// Whether this is the slide on screen. The handwriting plays when it is.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final titleColor = slide.isDark ? _cream : AppColors.ink;
    final bodyColor = slide.isDark ? const Color(0xC7F7EBDD) : AppColors.muted;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              image: true,
              label: slide.illustrationLabel,
              // A backdrop photo is drawn behind the page; keep its space.
              child: slide.illustration == null
                  ? const SizedBox.expand()
                  : ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          // The illustration scales as a picture, so the text
                          // inside it ignores the font size setting.
                          child: MediaQuery.withNoTextScaling(
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: slide.illustration,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          // Scrolls instead of overflowing at very large font sizes.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (slide.scriptTitle != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: HandwrittenTitle(
                          fontSize: 62,
                          play: active,
                          colors: slide.isDark
                              ? const [
                                  Color(0xFFF3D49B),
                                  AppColors.gold,
                                  Color(0xFFB98A4E),
                                ]
                              : const [AppColors.ribbon],
                        ),
                      ),
                    ),
                  Text(
                    slide.title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    slide.body,
                    style: TextStyle(
                      color: bodyColor,
                      fontSize: 15,
                      height: 1.55,
                    ),
                  ),
                  if (slide.footnote != null) ...[
                    const SizedBox(height: 18),
                    _Footnote(slide.footnote!, dark: slide.isDark),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A ribbon-thin rule and a letter-spaced line, like the small print on a
/// gift card.
class _Footnote extends StatelessWidget {
  const _Footnote(this.text, {required this.dark});

  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? AppColors.gold : AppColors.kraft;
    return Row(
      children: [
        Container(width: 22, height: 1, color: color.withValues(alpha: 0.7)),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            text.toUpperCase(),
            style: TextStyle(
              color: color.withValues(alpha: 0.85),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 2.2,
            ),
          ),
        ),
      ],
    );
  }
}

/// Full-bleed photo behind the top of a slide. It slides at half the page's
/// speed, zooms very slowly, and fades into the background at the bottom.
class _HeroBackdrop extends StatefulWidget {
  const _HeroBackdrop({required this.asset, required this.offset});

  final String asset;

  /// The slide's distance from the centre of the screen, -1 to 1.
  final double offset;

  @override
  State<_HeroBackdrop> createState() => _HeroBackdropState();
}

class _HeroBackdropState extends State<_HeroBackdrop>
    with SingleTickerProviderStateMixin {
  late final _zoom = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _zoom.stop();
    } else if (!_zoom.isAnimating) {
      _zoom.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final visible = 1 - widget.offset.abs();
    if (visible <= 0) return const SizedBox.shrink();

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: size.height * 0.66,
      child: IgnorePointer(
        child: Opacity(
          opacity: visible,
          child: Transform.translate(
            offset: Offset(widget.offset * size.width * 0.5, 0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                    stops: [0, 0.58, 1],
                  ).createShader(rect),
                  child: AnimatedBuilder(
                    animation: _zoom,
                    builder: (context, child) => Transform.scale(
                      scale:
                          1.04 + 0.06 * Curves.easeInOut.transform(_zoom.value),
                      alignment: const Alignment(0.1, 0),
                      child: child,
                    ),
                    child: Image.asset(
                      widget.asset,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, 0.4),
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
                // Keeps the status bar and logo readable over the photo.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment(0, -0.45),
                      colors: [Color(0xB3140F18), Color(0x00140F18)],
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

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.count,
    required this.index,
    required this.darkness,
    required this.onNext,
    required this.onContinueWithGoogle,
    required this.onContinueWithPhone,
  });

  final int count;
  final int index;
  final double darkness;
  final VoidCallback onNext;
  final VoidCallback onContinueWithGoogle;
  final VoidCallback onContinueWithPhone;

  bool get _isLast => index == count - 1;

  @override
  Widget build(BuildContext context) {
    final dots = _PageDots(count: count, index: index, darkness: darkness);

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _isLast
              ? Column(
                  key: const ValueKey('sign-in'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    dots,
                    const SizedBox(height: 20),
                    _GoogleButton(onPressed: onContinueWithGoogle),
                    const SizedBox(height: 12),
                    _GradientButton(
                      label: 'Continue with phone',
                      icon: HugeIcons.strokeRoundedSmartPhone01,
                      onPressed: onContinueWithPhone,
                    ),
                    const SizedBox(height: 14),
                    const _LegalLinks(),
                  ],
                )
              : Row(
                  key: const ValueKey('next'),
                  children: [
                    dots,
                    const Spacer(),
                    _NextButton(darkness: darkness, onPressed: onNext),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({
    required this.count,
    required this.index,
    required this.darkness,
  });

  final int count;
  final int index;
  final double darkness;

  @override
  Widget build(BuildContext context) {
    final active = Color.lerp(AppColors.ribbon, AppColors.gold, darkness)!;
    final inactive = Color.lerp(
      const Color(0xFFDCC8B2),
      const Color(0x40F7EBDD),
      darkness,
    )!;

    return Semantics(
      label: 'Slide ${index + 1} of $count',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.only(right: 6),
                width: i == index ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == index ? active : inactive,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({required this.darkness, required this.onPressed});

  /// Ribbon red on paper, gold on the dark slide.
  final double darkness;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final fill = Color.lerp(AppColors.ribbon, AppColors.gold, darkness)!;
    final arrow = Color.lerp(_cream, AppColors.night, darkness)!;
    return Semantics(
      button: true,
      label: 'Next',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: Ink(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            boxShadow: [
              BoxShadow(
                color: fill.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight02,
                color: arrow,
                size: 26,
                strokeWidth: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final List<List<dynamic>> icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: double.infinity, child: _buildButton());
  }

  Widget _buildButton() {
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      child: Ink(
        decoration: const ShapeDecoration(
          shape: StadiumBorder(),
          gradient: AppColors.ribbonGradient,
          shadows: [
            BoxShadow(
              color: Color(0x405A1A15),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HugeIcon(icon: icon, color: _cream, size: 20),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _cream,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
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

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.line),
          textStyle: const TextStyle(
            fontFamily: AppFonts.sans,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Google's sign-in branding asks for the full-colour "G".
            _GoogleMark(),
            SizedBox(width: 10),
            Flexible(
              child: Text('Continue with Google', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalLinks extends StatelessWidget {
  const _LegalLinks();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.muted, fontSize: 12);
    // TODO: open the Terms and Privacy policy pages once they exist.
    return const Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: 'Terms',
            style: TextStyle(decoration: TextDecoration.underline),
          ),
          TextSpan(text: '  ·  '),
          TextSpan(
            text: 'Privacy policy',
            style: TextStyle(decoration: TextDecoration.underline),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  // The standard "G" from Google's sign-in button.
  static const _svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
</svg>''';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: 20, height: 20);
  }
}
