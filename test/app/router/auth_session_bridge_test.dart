import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/app/router/auth_session_bridge.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late StreamController<AuthState> changes;
  late int loads;
  late int signOuts;
  late AuthSessionBridge bridge;

  setUp(() {
    changes = StreamController<AuthState>.broadcast(sync: true);
    loads = 0;
    signOuts = 0;
    bridge = AuthSessionBridge(
      changes: changes.stream,
      onSignedIn: () async => loads++,
      onSignedOut: () async => signOuts++,
    );
  });

  tearDown(() async {
    bridge.dispose();
    await changes.close();
  });

  test('signing in loads the Farmer\'s data', () {
    changes.add(AuthState(AuthChangeEvent.signedIn, null));

    expect(loads, 1);
  });

  test('signing out does not load anything', () {
    changes.add(AuthState(AuthChangeEvent.signedOut, null));

    expect(loads, 0);
  });

  test('the router is told about every sign-in change', () {
    var told = 0;
    bridge.addListener(() => told++);

    changes.add(AuthState(AuthChangeEvent.signedIn, null));
    changes.add(AuthState(AuthChangeEvent.signedOut, null));

    expect(told, 2);
  });

  test('signing out lets the app forget the Farmer who left', () {
    changes.add(AuthState(AuthChangeEvent.signedOut, null));

    expect(signOuts, 1);
  });

  test('signing in does not run the sign-out hook', () {
    changes.add(AuthState(AuthChangeEvent.signedIn, null));

    expect(signOuts, 0);
  });
}
