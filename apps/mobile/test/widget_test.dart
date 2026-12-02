import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/onboarding/onboarding_screen.dart';
import 'package:mobile/features/onboarding/onboarding_slides.dart';

/// Pumps the onboarding screen on a phone-sized surface (390 × 844 pt).
Future<void> pumpOnboarding(
  WidgetTester tester, {
  VoidCallback? onGoogle,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      home: OnboardingScreen(
        onContinueWithGoogle: onGoogle ?? () {},
        onContinueWithPhone: () {},
      ),
    ),
  );
}

/// Waits for a page animation to finish. The illustrations loop forever, so
/// pumpAndSettle would never return.
Future<void> settlePage(WidgetTester tester) async {
  await tester.pump();
  // First the page scrolls, then the bottom controls resize.
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('Onboarding walks through every slide to the sign-in buttons', (
    tester,
  ) async {
    var googleTaps = 0;
    await pumpOnboarding(tester, onGoogle: () => googleTaps++);

    expect(find.text(onboardingSlides.first.title), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);

    for (var i = 1; i < onboardingSlides.length; i++) {
      await tester.tap(find.bySemanticsLabel('Next'));
      await settlePage(tester);
      expect(find.text(onboardingSlides[i].title), findsOneWidget);
    }

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with phone'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    expect(googleTaps, 1);
  });

  testWidgets('Skip jumps to the last slide', (tester) async {
    await pumpOnboarding(tester);

    await tester.tap(find.text('Skip'));
    await settlePage(tester);

    expect(find.text(onboardingSlides.last.title), findsOneWidget);
    expect(find.text('Continue with phone'), findsOneWidget);
  });

  testWidgets('Every slide lays out at 2x text size', (tester) async {
    await pumpOnboarding(tester, textScale: 2);

    for (var i = 1; i < onboardingSlides.length; i++) {
      await tester.tap(find.bySemanticsLabel('Next'));
      await settlePage(tester);
    }
    // Overflow errors fail the test on their own.
  });
}
