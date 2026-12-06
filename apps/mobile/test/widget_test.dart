import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/onboarding/onboarding_screen.dart';
import 'package:mobile/features/onboarding/onboarding_slides.dart';
import 'package:mobile/features/onboarding/widgets/handwritten_title.dart';
import 'package:mobile/features/onboarding/widgets/intro_splash.dart';

/// Pumps the onboarding screen on a phone-sized surface (390 × 844 pt).
Future<void> pumpOnboarding(
  WidgetTester tester, {
  VoidCallback? onGoogle,
  bool playIntro = false,
  VoidCallback? onIntroShown,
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
        playIntro: playIntro,
        onIntroShown: onIntroShown,
        onContinueWithGoogle: onGoogle ?? () {},
        onContinueWithPhone: () {},
      ),
    ),
  );
}

/// Waits for a page animation to finish. The hero photo loops, so
/// pumpAndSettle would never return.
Future<void> settlePage(WidgetTester tester) async {
  await tester.pump();
  // First the page scrolls, then the bottom controls resize.
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('The opening writes once and revisiting shows finished ink', (
    tester,
  ) async {
    var shown = 0;
    await pumpOnboarding(tester, playIntro: true, onIntroShown: () => shown++);
    expect(shown, 1);
    expect(find.byType(IntroSplash), findsOneWidget);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final splash = tester.widget<IntroSplash>(find.byType(IntroSplash));
    final write = IntroTimeline.write.transform(splash.progress.value);
    expect(write, allOf(greaterThan(0), lessThan(1)));
    expect(splash.target, isNotNull);

    await tester.pump(IntroTimeline.duration);
    expect(find.byType(IntroSplash), findsNothing);
    expect(tester.widget<ScriptInk>(find.byType(ScriptInk)).write.value, 1);

    final pageView = find.byType(PageView);
    await tester.drag(pageView, const Offset(-230, 0));
    await settlePage(tester);
    expect(tester.widget<PageView>(pageView).controller!.page, 1);
    await tester.drag(pageView, const Offset(230, 0));
    await settlePage(tester);
    expect(tester.widget<PageView>(pageView).controller!.page, 0);
    expect(find.byType(IntroSplash), findsNothing);
    expect(tester.widget<ScriptInk>(find.byType(ScriptInk)).write.value, 1);
    expect(shown, 1);
  });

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

    await tester.tap(find.text('SKIP'));
    await settlePage(tester);

    expect(find.text(onboardingSlides.last.title), findsOneWidget);
    expect(find.text('Continue with phone'), findsOneWidget);
  });

  testWidgets('The page follows a drag and snaps in either direction', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    final pageView = find.byType(PageView);
    final controller = tester.widget<PageView>(pageView).controller!;

    final gesture = await tester.startGesture(tester.getCenter(pageView));
    await gesture.moveBy(const Offset(-42, 0));
    await tester.pump();
    expect(controller.offset, closeTo(42, 1));

    await gesture.moveBy(const Offset(-180, 0));
    await gesture.up();
    await settlePage(tester);
    expect(controller.page, 1);

    await tester.drag(pageView, const Offset(220, 0));
    await settlePage(tester);
    expect(controller.page, 0);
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
