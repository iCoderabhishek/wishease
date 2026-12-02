import 'package:material_ui/material_ui.dart';

/// Brand colours, sampled from the onboarding art in `assets/onboarding/`:
/// kraft paper, a burgundy silk ribbon, the gold logo line, and the
/// near-black behind the logo and the hero gift.
abstract final class AppColors {
  /// The silk ribbon. Primary actions and accents.
  static const ribbon = Color(0xFF7A2620);
  static const ribbonDeep = Color(0xFF5A1A15);

  /// The logo line. Accents on dark surfaces.
  static const gold = Color(0xFFD9B47A);

  /// Wrapping paper and gift tags.
  static const kraft = Color(0xFFB38552);

  /// Background behind the logo.
  static const night = Color(0xFF140F18);

  static const ink = Color(0xFF2B1F1A);
  static const muted = Color(0xFF85725F);
  static const canvas = Color(0xFFF4E8DA);
  static const card = Color(0xFFFFFBF5);
  static const line = Color(0xFFE3D3BF);
  static const blush = Color(0xFFF1DCD3);

  // Green is only used for price drops (mobile flow doc 13.5).
  static const success = Color(0xFF2F7A4B);
  static const successSoft = Color(0xFFE2EEDD);

  static const ribbonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF94332B), ribbonDeep],
  );

  /// Matches the dark backdrop of `hero_gift.png`, so the photo's edges
  /// fade into the page.
  static const heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1E110B), Color(0xFF190E0B), night],
  );

  static const cardShadow = [
    BoxShadow(color: Color(0x1F4A2A16), blurRadius: 24, offset: Offset(0, 10)),
  ];
}

abstract final class AppImages {
  static const _dir = 'assets/onboarding';
  static const logo = '$_dir/logo.png';
  static const paper = '$_dir/paper.png';
  static const heroGift = '$_dir/hero_gift.png';
  static const envelope = '$_dir/envelope.png';
  static const giftTag = '$_dir/gift_tag.png';
  static const priceTag = '$_dir/price_tag.png';
  static const giftsStack = '$_dir/gifts_stack.png';
}

/// Store marks. Flipkart and Amazon from Simple Icons (CC0), Myntra and
/// Meesho from Wikimedia Commons. Trademarks of their owners.
abstract final class StoreLogos {
  static const _dir = 'assets/brands';
  static const flipkart = '$_dir/flipkart.svg';
  static const amazon = '$_dir/amazon.svg';
  static const myntra = '$_dir/myntra.png';
  static const meesho = '$_dir/meesho.png';
}

abstract final class AppFonts {
  static const sans = 'Poppins';
  static const script = 'GreatVibes';
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.ribbon,
    primary: AppColors.ribbon,
    secondary: AppColors.kraft,
    surface: AppColors.canvas,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: AppFonts.sans,
    scaffoldBackgroundColor: AppColors.canvas,
  );
}
