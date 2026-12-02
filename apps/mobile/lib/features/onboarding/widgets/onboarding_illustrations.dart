import 'dart:math' as math;

import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

/// Every illustration is laid out on a fixed square canvas and scaled to fit
/// by the page, so it looks the same on small and large phones.
const double illustrationCanvas = 320;

/// Photos used by the slides, so the screen can decode them up front.
const onboardingPhotos = [
  AppImages.heroGift,
  AppImages.envelope,
  AppImages.giftTag,
  AppImages.priceTag,
];

// ---------------------------------------------------------------------------
// Slide 2: the list goes out like an invitation, over WhatsApp
// ---------------------------------------------------------------------------

class ShareIllustration extends StatelessWidget {
  const ShareIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: illustrationCanvas,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            left: 4,
            right: 4,
            top: 34,
            bottom: -26,
            child: _Photo(AppImages.envelope),
          ),
          // Written on the blank card inside the envelope.
          Positioned(
            left: 86,
            top: 112,
            child: Transform.rotate(
              angle: -0.13,
              child: const _Handwriting("Riya's wishlist", size: 25),
            ),
          ),
          const Positioned(
            left: 0,
            top: 0,
            child: _Float(child: _ChatBubble()),
          ),
          const Positioned(
            right: 4,
            bottom: 28,
            child: _Float(
              delay: 0.5,
              child: _IconBadge(
                icon: HugeIcons.strokeRoundedWhatsapp,
                color: Color(0xFF1FA855),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 214,
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: const BoxDecoration(
        color: Color(0xFFDCF5D2),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
          bottomLeft: Radius.circular(4),
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedLink04,
                color: AppColors.ribbon,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My birthday wishlist',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'wishease.app/riya · 8 gifts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFF4E7A5A), fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Slide 3: a claimed gift, with the giver kept secret
// ---------------------------------------------------------------------------

class NoDuplicatesIllustration extends StatelessWidget {
  const NoDuplicatesIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: illustrationCanvas,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            left: -6,
            right: 6,
            top: 8,
            bottom: -8,
            child: _Photo(AppImages.giftTag),
          ),
          // Written on the hanging tag.
          Positioned(
            left: 172,
            top: 222,
            child: Transform.rotate(
              angle: -0.32,
              child: const _Handwriting('Taken', size: 25),
            ),
          ),
          const Positioned(
            left: 0,
            top: 0,
            child: _Float(child: _ClaimedChip()),
          ),
          const Positioned(
            right: 2,
            top: 70,
            child: _Float(
              delay: 0.5,
              child: _IconBadge(
                icon: HugeIcons.strokeRoundedIncognito,
                color: AppColors.night,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaimedChip extends StatelessWidget {
  const _ClaimedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedPackageCheck,
                color: AppColors.ribbon,
                size: 17,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Someone is buying this',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                "We won't say who",
                style: TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Slide 4: the price on the tag drops
// ---------------------------------------------------------------------------

class PriceDropIllustration extends StatelessWidget {
  const PriceDropIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: illustrationCanvas,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            left: 0,
            right: 0,
            top: 12,
            bottom: -12,
            child: _Photo(AppImages.priceTag),
          ),
          // Written on the tag, old price crossed out.
          Positioned(
            left: 138,
            top: 172,
            child: Transform.rotate(angle: -0.34, child: const _TagPrices()),
          ),
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _Float(child: _PriceAlert()),
          ),
        ],
      ),
    );
  }
}

class _TagPrices extends StatelessWidget {
  const _TagPrices();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '₹1,299',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            decoration: TextDecoration.lineThrough,
            decorationColor: AppColors.ribbon,
            decorationThickness: 2,
          ),
        ),
        Text(
          '₹999',
          style: TextStyle(
            color: AppColors.ribbon,
            fontSize: 30,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

class _PriceAlert extends StatelessWidget {
  const _PriceAlert();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedChartDecrease,
                color: AppColors.success,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Price dropped',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'boAt Airdopes is now ₹999',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '−23%',
              style: TextStyle(
                color: AppColors.success,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared pieces
// ---------------------------------------------------------------------------

/// One of the cut-out onboarding photos.
class _Photo extends StatelessWidget {
  const _Photo(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// Handwritten note on paper, in the script face.
class _Handwriting extends StatelessWidget {
  const _Handwriting(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: AppFonts.script,
        fontSize: size,
        height: 1,
        color: AppColors.ribbon.withValues(alpha: 0.88),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});

  final List<List<dynamic>> icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: HugeIcon(icon: icon, color: Colors.white, size: 26),
      ),
    );
  }
}

/// Gently bobs its child up and down. Stays still when the user has asked
/// the OS to reduce motion.
class _Float extends StatefulWidget {
  const _Float({required this.child, this.delay = 0});

  final Widget child;

  /// Phase offset between 0 and 1, so neighbours don't move in sync.
  final double delay;

  @override
  State<_Float> createState() => _FloatState();
}

class _FloatState extends State<_Float> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final phase = (_controller.value + widget.delay) * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, math.sin(phase) * 5),
          child: child,
        );
      },
    );
  }
}
