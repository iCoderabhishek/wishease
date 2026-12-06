import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets/brand.dart';
import 'onboarding_slides.dart';
import 'widgets/handwritten_title.dart';
import 'widgets/intro_splash.dart';
import 'widgets/onboarding_illustrations.dart';

/// Text colour on the dark slide: warm off-white, like the paper.
const _cream = Color(0xFFF7EBDD);
const _controlDuration = Duration(milliseconds: 160);

/// Intro slides for first-time users. The last slide carries the sign-in
/// buttons, so there's no extra "Get started" tap (mobile flow doc 2.1).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onContinueWithGoogle,
    required this.onContinueWithPhone,
    this.slides = onboardingSlides,
    this.playIntro = true,
    this.onIntroShown,
  });

  final VoidCallback onContinueWithGoogle;
  final VoidCallback onContinueWithPhone;
  final List<OnboardingSlide> slides;

  /// Opens with "Make a wish" written full-screen before the first slide.
  final bool playIntro;

  /// Called when the first onboarding frame has been shown.
  final VoidCallback? onIntroShown;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const _pageDuration = Duration(milliseconds: 240);
  static const _pageCurve = Curves.easeOutCubic;
  static const _revealOffset = 24.0;

  final _controller = PageController();
  int _index = 0;

  late final _intro = AnimationController(
    vsync: this,
    duration: IntroTimeline.duration,
  );
  bool get _wantsIntro =>
      widget.playIntro && widget.slides.first.scriptTitle != null;
  late bool _introDone = !_wantsIntro;

  // Where the first slide's title sits, so the intro can land on it.
  final _stackKey = GlobalKey();
  final _titleKey = GlobalKey();
  Rect? _titleRect;

  int get _lastIndex => widget.slides.length - 1;
  bool get _isLast => _index == _lastIndex;

  @override
  void initState() {
    super.initState();
    _intro.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _introDone = true);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback(_startIntro);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.stop();
      _introDone = true;
    }
    // Decode the photos now, so they don't pop in mid-swipe.
    for (final asset in [AppImages.paper, ...onboardingPhotos]) {
      precacheImage(AssetImage(asset), context);
    }
  }

  void _startIntro(Duration _) {
    if (!mounted || !_wantsIntro) return;
    widget.onIntroShown?.call();
    if (_introDone) return;

    final title = _titleKey.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (title != null && title.hasSize && stack != null) {
      _titleRect = MatrixUtils.transformRect(
        title.getTransformTo(stack),
        Offset.zero & title.size,
      ).shift(const Offset(0, -_revealOffset));
    }
    _intro.forward();
  }

  void _skipIntro() {
    if (_intro.value < IntroTimeline.skipTo) {
      _intro.forward(from: IntroTimeline.skipTo);
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(index);
      return;
    }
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
          animation: Listenable.merge([_controller, _intro]),
          child: PageView.builder(
            controller: _controller,
            physics: const _OnboardingScrollPhysics(),
            dragStartBehavior: DragStartBehavior.down,
            itemCount: widget.slides.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => _SlidePage(
              slide: widget.slides[i],
              titleKey: i == 0 ? _titleKey : null,
              titleVisible: _introDone,
            ),
          ),
          builder: (context, pages) {
            final page = _page().clamp(0.0, _lastIndex.toDouble());
            final left = widget.slides[page.floor()];
            final right = widget.slides[page.ceil()];
            final blend = page - page.floor();
            final a = left.isDark ? 1.0 : 0.0;
            final b = right.isDark ? 1.0 : 0.0;
            final dark = a + (b - a) * blend;
            final paperTint = Color.lerp(
              left.paperTint,
              right.paperTint,
              blend,
            );
            final t = _introDone ? 1.0 : _intro.value;
            final curtain = IntroTimeline.curtain.transform(t);
            final reveal = IntroTimeline.reveal.transform(t);
            final fg = Color.lerp(AppColors.ink, _cream, dark)!;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: dark > 0.5 || !_introDone
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: Stack(
                key: _stackKey,
                children: [
                  const Positioned.fill(child: PaperBackground()),
                  if (paperTint != null)
                    Positioned.fill(child: ColoredBox(color: paperTint)),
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
                        offset: (i - page).clamp(-1.0, 1.0),
                        // Settles in from a closer crop as the intro lifts.
                        zoom: 1 + 0.14 * (1 - curtain),
                      ),
                  SafeArea(
                    child: Opacity(
                      opacity: reveal,
                      child: Transform.translate(
                        offset: Offset(0, _revealOffset * (1 - reveal)),
                        child: Column(
                          children: [
                            _TopBar(
                              foreground: fg,
                              showSkip: !_isLast,
                              onSkip: () => _controller.jumpToPage(_lastIndex),
                            ),
                            Expanded(child: pages!),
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
                    ),
                  ),
                  if (!_introDone)
                    Positioned.fill(
                      child: IntroSplash(
                        progress: _intro,
                        target: _titleRect,
                        onSkip: _skipIntro,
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

class _OnboardingScrollPhysics extends ScrollPhysics {
  const _OnboardingScrollPhysics({super.parent});

  static final _snapSpring = SpringDescription.withDampingRatio(
    mass: 0.5,
    stiffness: 150,
    ratio: 1,
  );

  @override
  _OnboardingScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _OnboardingScrollPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring => _snapSpring;

  @override
  double get minFlingVelocity => math.min(super.minFlingVelocity, 65);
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
      child: SizedBox(
        height: 48,
        child: Align(
          alignment: Alignment.centerRight,
          child: AnimatedOpacity(
            opacity: showSkip ? 1 : 0,
            duration: _controlDuration,
            child: IgnorePointer(
              ignoring: !showSkip,
              child: TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  foregroundColor: foreground.withValues(alpha: 0.75),
                  minimumSize: const Size(64, 44),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontFamily: AppFonts.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.8,
                  ),
                ),
                child: const Text('SKIP'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({
    required this.slide,
    this.titleKey,
    this.titleVisible = true,
  });

  final OnboardingSlide slide;

  /// Lets the intro find the handwritten title, to land on it.
  final Key? titleKey;

  /// Hides the handwritten title while the intro is carrying it in.
  final bool titleVisible;

  @override
  Widget build(BuildContext context) {
    final titleColor = slide.isDark ? _cream : AppColors.ink;
    final hasTintedPaper = slide.paperTint != null;
    final bodyColor = slide.isDark
        ? const Color(0xC7F7EBDD)
        : hasTintedPaper
        ? const Color(0xFF605047)
        : AppColors.muted;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: hasTintedPaper ? 3 : 1,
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
            flex: hasTintedPaper ? 2 : 1,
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
                        child: Opacity(
                          opacity: titleVisible ? 1 : 0,
                          child: HandwrittenTitle(
                            key: titleKey,
                            width: 286,
                            colors: slide.isDark
                                ? goldInk
                                : const [AppColors.ribbon],
                          ),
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

/// A ribbon-thin rule, a letter-spaced label, and the stores we save from.
class _Footnote extends StatelessWidget {
  const _Footnote(this.text, {required this.dark});

  final String text;
  final bool dark;

  static const _stores = [
    ('Flipkart', StoreLogos.flipkart),
    ('Amazon', StoreLogos.amazon),
    ('Myntra', StoreLogos.myntra),
    ('Meesho', StoreLogos.meesho),
  ];

  @override
  Widget build(BuildContext context) {
    final color = dark ? AppColors.gold : AppColors.kraft;
    return Semantics(
      label: '$text ${_stores.map((s) => s.$1).join(', ')}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Container(
              width: 22,
              height: 1,
              color: color.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                text.toUpperCase(),
                maxLines: 1,
                style: TextStyle(
                  color: color.withValues(alpha: 0.85),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 2.2,
                ),
              ),
            ),
            const SizedBox(width: 14),
            for (final (i, (_, asset)) in _stores.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              _StoreLogo(asset),
            ],
          ],
        ),
      ),
    );
  }
}

/// A store mark on a small cream disc with a hairline gold rim.
class _StoreLogo extends StatelessWidget {
  const _StoreLogo(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) {
    final logo = asset.endsWith('.svg')
        ? SvgPicture.asset(asset, width: 17, height: 17)
        : Image.asset(
            asset,
            width: 19,
            height: 19,
            filterQuality: FilterQuality.medium,
          );
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _cream,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
      ),
      child: logo,
    );
  }
}

/// Full-bleed photo behind the top of a slide. It slides at half the page's
/// speed, zooms very slowly, and fades into the background at the bottom.
class _HeroBackdrop extends StatefulWidget {
  const _HeroBackdrop({
    required this.asset,
    required this.offset,
    this.zoom = 1,
  });

  final String asset;

  /// Extra zoom on top of the slow drift.
  final double zoom;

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
                          widget.zoom *
                          (1.04 +
                              0.06 * Curves.easeInOut.transform(_zoom.value)),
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
        duration: _controlDuration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: _isLast
            ? Column(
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
                children: [
                  dots,
                  const Spacer(),
                  _NextButton(
                    darkness: darkness,
                    progress: (index + 1) / count,
                    onPressed: onNext,
                  ),
                ],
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
                duration: _controlDuration,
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

/// A disc with a thin ring around it. The ring fills as the slides go by.
class _NextButton extends StatefulWidget {
  const _NextButton({
    required this.darkness,
    required this.progress,
    required this.onPressed,
  });

  /// Gold on the dark slide, ribbon red on paper.
  final double darkness;

  /// Share of the slides seen so far, 0 to 1.
  final double progress;
  final VoidCallback onPressed;

  @override
  State<_NextButton> createState() => _NextButtonState();
}

class _NextButtonState extends State<_NextButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.darkness;
    final accent = Color.lerp(AppColors.ribbon, AppColors.gold, d)!;
    final arrow = Color.lerp(_cream, AppColors.night, d)!;

    return Semantics(
      button: true,
      label: 'Next',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onPressed();
        },
        child: SizedBox.square(
          dimension: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: widget.progress),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => CustomPaint(
                  size: const Size.square(64),
                  painter: _RingPainter(progress: value, color: accent),
                ),
              ),
              AnimatedScale(
                scale: _pressed ? 0.88 : 1,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                  child: Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedArrowRight01,
                      color: arrow,
                      size: 22,
                      strokeWidth: 1.8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.28),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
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
