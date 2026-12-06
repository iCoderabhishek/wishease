import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

/// Photos used by the slides, so the screen can decode them up front.
const onboardingPhotos = [
  AppImages.heroGift,
  AppImages.envelope,
  AppImages.giftTag,
  AppImages.priceTag,
];

class ShareIllustration extends StatelessWidget {
  const ShareIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return _StillLife(
      asset: AppImages.envelope,
      inscription: Positioned(
        left: 66,
        top: 92,
        width: 156,
        child: Transform.rotate(
          angle: -0.15,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My birthday list',
                style: TextStyle(
                  fontFamily: AppFonts.script,
                  fontSize: 26,
                  height: 1,
                  color: AppColors.ribbon,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(left: 4, top: 4),
                child: Text(
                  'Love, Riya',
                  style: TextStyle(
                    fontFamily: AppFonts.script,
                    fontSize: 19,
                    height: 1,
                    color: AppColors.ribbon,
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

class NoDuplicatesIllustration extends StatelessWidget {
  const NoDuplicatesIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return _StillLife(
      asset: AppImages.giftTag,
      inscription: Positioned(
        left: 166,
        top: 193,
        width: 63,
        child: Transform.rotate(
          angle: -0.42,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.ribbon),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  child: Text(
                    'CLAIMED',
                    style: TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 10,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: AppColors.ribbon,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Shh…',
                style: TextStyle(
                  fontFamily: AppFonts.script,
                  fontSize: 22,
                  height: 1,
                  color: AppColors.ribbon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PriceDropIllustration extends StatelessWidget {
  const PriceDropIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return _StillLife(
      asset: AppImages.priceTag,
      inscription: Positioned(
        left: 115,
        top: 157,
        width: 126,
        child: Transform.rotate(
          angle: -0.31,
          child: const Column(
            children: [
              CustomPaint(
                foregroundPainter: _PriceStrike(),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '₹1,299',
                    style: TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 19,
                      height: 1.1,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 4),
              Text(
                '₹999',
                style: TextStyle(
                  fontFamily: AppFonts.sans,
                  fontSize: 36,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.6,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceStrike extends CustomPainter {
  const _PriceStrike();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Path()
      ..moveTo(1, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.46,
        size.height * 0.43,
        size.width - 1,
        size.height * 0.37,
      );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.ribbon
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(_PriceStrike oldDelegate) => false;
}

/// A square keeps each inscription registered to its photo as the page scales.
class _StillLife extends StatelessWidget {
  const _StillLife({required this.asset, required this.inscription});

  final String asset;
  final Widget inscription;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 320,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(asset, filterQuality: FilterQuality.medium),
          ),
          inscription,
        ],
      ),
    );
  }
}
