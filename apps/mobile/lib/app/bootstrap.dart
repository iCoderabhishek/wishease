import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/onboarding/onboarding_storage.dart';
import 'constants.dart';
import 'router.dart';
import 'theme.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: OnboardingStorage.allowList,
    ),
  );

  runApp(WisheaseApp(router: AppRouter(OnboardingStorage(prefs))));
}

class WisheaseApp extends StatelessWidget {
  const WisheaseApp({super.key, required this.router});

  final AppRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: router.initialRoute,
      onGenerateRoute: router.onGenerateRoute,
      // Open only the initial route. The default would also push "/" under
      // "/onboarding", so Back on the first slide would land on Home.
      onGenerateInitialRoutes: (name) => [
        router.onGenerateRoute(RouteSettings(name: name)),
      ],
    );
  }
}
