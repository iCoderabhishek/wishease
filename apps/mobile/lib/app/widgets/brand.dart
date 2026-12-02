import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Handmade paper texture used behind light screens.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.canvas,
        image: DecorationImage(
          image: AssetImage(AppImages.paper),
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// The gold bow-and-star logo on its dark tile.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      // The mark sits small in the middle of the source image, so zoom in.
      child: Transform.scale(
        scale: 1.9,
        child: Image.asset(
          AppImages.logo,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
