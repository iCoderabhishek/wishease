import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether this device has already seen the intro slides.
class OnboardingStorage {
  OnboardingStorage(this._prefs);

  static const _completedKey = 'onboarding_completed';

  /// Keys this class reads, for [SharedPreferencesWithCacheOptions.allowList].
  static const allowList = {_completedKey};

  final SharedPreferencesWithCache _prefs;

  bool get isCompleted => _prefs.getBool(_completedKey) ?? false;

  Future<void> markCompleted() => _prefs.setBool(_completedKey, true);

  Future<void> reset() => _prefs.remove(_completedKey);
}
