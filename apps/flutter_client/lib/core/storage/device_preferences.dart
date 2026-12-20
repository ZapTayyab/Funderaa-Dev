import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kHasSeenOnboardingKey = 'has_seen_onboarding_v1';
const String kHasCompletedOnboardingKey = 'has_completed_onboarding';
const String kSidebarCollapsedKey = 'sidebar_collapsed_v1';

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class OnboardingController extends ChangeNotifier {
  final SharedPreferences? _prefs;

  OnboardingController(this._prefs)
      : _hasSeenOnboarding = (_prefs?.getBool(kHasCompletedOnboardingKey) ??
                _prefs?.getBool(kHasSeenOnboardingKey)) ??
            false;

  bool _hasSeenOnboarding;

  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get hasCompletedOnboarding => _hasSeenOnboarding;

  Future<void> markSeen() async {
    if (_hasSeenOnboarding) return;

    _hasSeenOnboarding = true;
    notifyListeners();

    await _prefs?.setBool(kHasCompletedOnboardingKey, true);
    await _prefs?.setBool(kHasSeenOnboardingKey, true);
  }
}

final onboardingControllerProvider =
    ChangeNotifierProvider<OnboardingController>((ref) {
  return OnboardingController(ref.watch(sharedPreferencesProvider));
});

final hasSeenOnboardingProvider = Provider<bool>((ref) {
  return ref.watch(onboardingControllerProvider).hasSeenOnboarding;
});
