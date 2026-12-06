import 'package:material_ui/material_ui.dart';

import '../features/home/home_placeholder_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/onboarding_storage.dart';

abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const home = '/';
}

class AppRouter {
  AppRouter(this._onboarding);

  final OnboardingStorage _onboarding;
  bool _introShownThisLaunch = false;

  /// First-time users see the intro slides. Everyone else goes straight in.
  String get initialRoute =>
      _onboarding.isCompleted ? AppRoutes.home : AppRoutes.onboarding;

  Route<void> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.onboarding => _fade(
        settings,
        (context) => _buildOnboarding(context),
      ),
      _ => _fade(settings, (context) => _buildHome(context)),
    };
  }

  Widget _buildOnboarding(BuildContext context) {
    // TODO: start Google and phone sign-in (mobile flow doc 2.2) here.
    // Until then, both buttons finish the intro and open Home.
    Future<void> finish() async {
      await _onboarding.markCompleted();
      if (!context.mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }

    return OnboardingScreen(
      playIntro: !_introShownThisLaunch,
      onIntroShown: () => _introShownThisLaunch = true,
      onContinueWithGoogle: finish,
      onContinueWithPhone: finish,
    );
  }

  Widget _buildHome(BuildContext context) {
    return HomePlaceholderScreen(
      onShowIntroAgain: () async {
        await _onboarding.reset();
        if (!context.mounted) return;
        Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
      },
    );
  }

  PageRouteBuilder<void> _fade(RouteSettings settings, WidgetBuilder builder) {
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (context, _, _) => builder(context),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}
