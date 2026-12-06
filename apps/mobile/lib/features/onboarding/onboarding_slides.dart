import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'widgets/onboarding_illustrations.dart';

class OnboardingSlide {
  const OnboardingSlide({
    required this.title,
    required this.body,
    required this.illustrationLabel,
    this.illustration,
    this.paperTint,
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

  /// A translucent wash over the paper background.
  final Color? paperTint;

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
    title: 'Share on WhatsApp',
    body: 'Send your list to friends and family. They can open it without the app.',
    paperTint: Color(0x605F7998),
    illustration: ShareIllustration(),
    illustrationLabel:
        'An envelope holding a note from Riya with her birthday wishlist',
  ),
  OnboardingSlide(
    title: 'No more duplicate gifts',
    body: 'Friends can claim a gift. You won’t see who picked it.',
    paperTint: Color(0x4DDD9D9B),
    illustration: NoDuplicatesIllustration(),
    illustrationLabel: 'A wrapped gift with a tag stamped Claimed',
  ),
  OnboardingSlide(
    title: 'Catch price drops',
    body: 'Get an alert when something you saved gets cheaper.',
    paperTint: Color(0x599EAF89),
    illustration: PriceDropIllustration(),
    illustrationLabel:
        'A price tag with 1,299 rupees crossed out and replaced by 999 rupees',
  ),
];
