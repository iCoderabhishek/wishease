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
