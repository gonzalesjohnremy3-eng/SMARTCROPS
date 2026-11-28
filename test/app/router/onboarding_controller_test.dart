import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/app/router/onboarding_controller.dart';
import 'package:smart_crops/models/app_models.dart';

UserProfile _profile({String? farmName, String? location}) => UserProfile(
  id: 'u',
  fullName: 'Maria',
  email: 'm@example.com',
  farmName: farmName,
  location: location,
);

void main() {
  test('a profile with farm and place makes setup complete', () {
    final controller = OnboardingController();

    controller.syncProfile(
      _profile(farmName: 'Santos Farm', location: 'Matti'),
    );

    expect(controller.profileComplete, isTrue);
  });

  test('a new account with an empty profile still needs setup', () {
    final controller = OnboardingController(profileComplete: true);

    controller.syncProfile(_profile());

    expect(controller.profileComplete, isFalse);
  });

  test('signing out forgets that the last account was set up', () {
    final controller = OnboardingController(profileComplete: true);

    controller.syncProfile(null);

    expect(controller.profileComplete, isFalse);
  });

  test('the router is told when the answer changes', () {
    final controller = OnboardingController();
    var told = 0;
    controller.addListener(() => told++);

    controller.syncProfile(
      _profile(farmName: 'Santos Farm', location: 'Matti'),
    );

    expect(told, 1);
  });

  test('the router is not told when nothing changed', () {
    final controller = OnboardingController();
    var told = 0;
    controller.addListener(() => told++);

    controller.syncProfile(_profile());

    expect(told, 0);
  });
}
