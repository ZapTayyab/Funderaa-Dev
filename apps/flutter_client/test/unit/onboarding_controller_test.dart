import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/storage/device_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('onboarding defaults to unseen and persists when marked', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = OnboardingController(prefs);

    expect(controller.hasSeenOnboarding, isFalse);

    await controller.markSeen();

    expect(controller.hasSeenOnboarding, isTrue);
    expect(prefs.getBool(kHasSeenOnboardingKey), isTrue);
  });

  test('onboarding initializes from an existing persisted flag', () async {
    SharedPreferences.setMockInitialValues({
      kHasSeenOnboardingKey: true,
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = OnboardingController(prefs);

    expect(controller.hasSeenOnboarding, isTrue);
  });
}
