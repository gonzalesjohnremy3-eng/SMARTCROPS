import 'package:flutter/foundation.dart';
import 'package:smart_crops/models/app_models.dart';

/// In-memory onboarding/profile completion state shared by the router and the
/// setup screens. Onboarding is seeded from SharedPreferences at startup;
/// profile setup follows the signed-in account (see [syncProfile]). Screens
/// call [completeOnboarding]/[completeProfile] after persisting, so the router
/// re-evaluates its guards with the fresh state instead of the values captured
/// when it was built.
class OnboardingController extends ChangeNotifier {
  OnboardingController({
    bool onboardingComplete = false,
    bool profileComplete = false,
  }) : _onboardingComplete = onboardingComplete,
       _profileComplete = profileComplete;

  bool _onboardingComplete;
  bool _profileComplete;

  bool get onboardingComplete => _onboardingComplete;
  bool get profileComplete => _profileComplete;

  void completeOnboarding() {
    if (_onboardingComplete) return;
    _onboardingComplete = true;
    notifyListeners();
  }

  void completeProfile() {
    if (_profileComplete) return;
    _profileComplete = true;
    notifyListeners();
  }

  /// Follows the signed-in account: setup is done when that account's profile
  /// says so, and not done when nobody is signed in. A saved device flag
  /// cannot say this, because a phone can sign in as more than one account.
  void syncProfile(UserProfile? profile) {
    final complete = profile?.isComplete ?? false;
    if (complete == _profileComplete) return;
    _profileComplete = complete;
    notifyListeners();
  }
}
