import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'widgets/onboarding_illustrations.dart';

class OnboardingSlide {
  const OnboardingSlide({
    required this.title,
    required this.body,
    required this.illustrationLabel,
    this.illustration,
    this.backdrop,
    this.scriptTitle,
    this.footnote,
    this.isDark = false,
  });

  /// Small letter-spaced label under [body], followed by the store logos.
  final String? footnote;

  /// Handwritten headline shown above [title], written out by a pen. Only
  /// "Make a wish" has pen strokes (see `tool/script_title/`).
  final String? scriptTitle;
  final String title;
  final String body;

  /// Art drawn above the text.
  final Widget? illustration;

  /// Full-bleed photo behind the top of the screen, instead of an
  /// [illustration].
  final String? backdrop;

  /// Screen reader description of [illustration].
  final String illustrationLabel;

  /// Dark slides use the plum hero background and white text.
  final bool isDark;
}

const onboardingSlides = <OnboardingSlide>[
  OnboardingSlide(
    isDark: true,
    scriptTitle: 'Make a wish',
    title: 'One wishlist for every store',
    body: 'Save what you love from any shopping app, all in one place.',
    footnote: 'Works with',
    backdrop: AppImages.heroGift,
    illustrationLabel: 'A gift wrapped in kraft paper and a red silk ribbon',
  ),
  OnboardingSlide(
    title: 'Share it on WhatsApp',
    body: "Send your list to family and friends. It opens in their browser, so they don't need the app.",
    illustration: ShareIllustration(),
    illustrationLabel: 'A wishlist link shared in a WhatsApp family group',
  ),
  OnboardingSlide(
    title: 'No more duplicate gifts',
    body: "Givers mark what they're buying, so nobody buys the same thing twice. You won't see who picked what.",
    illustration: NoDuplicatesIllustration(),
    illustrationLabel:
        'Two wishlist items. One says someone is buying it, hidden from you.',
  ),
  OnboardingSlide(
    title: 'Know when prices drop',
    body: "We'll tell you when something you saved gets cheaper, so you buy at the right time.",
    illustration: PriceDropIllustration(),
    illustrationLabel:
        'A price drop alert. Earphones went from 1,299 to 999 rupees.',
  ),
];
