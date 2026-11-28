import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tells the router when a Supabase sign-in changes, loads the Farmer's data
/// when one arrives, and lets the app forget them when they leave.
///
/// Google and Facebook sign-in finish after the app has already drawn a screen:
/// the session comes in through a deep link. Without this nothing re-checks the
/// route guard, so the Farmer stays on the auth screen and only gets in on a
/// second attempt. Phone and email sign-in navigate themselves.
class AuthSessionBridge extends ChangeNotifier {
  AuthSessionBridge({
    required Stream<AuthState> changes,
    required Future<void> Function() onSignedIn,
    Future<void> Function()? onSignedOut,
  }) {
    _subscription = changes.listen((state) {
      if (state.event == AuthChangeEvent.signedIn) onSignedIn();
      if (state.event == AuthChangeEvent.signedOut) onSignedOut?.call();
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
