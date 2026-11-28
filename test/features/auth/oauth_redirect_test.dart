import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/app/deep_link_handler.dart';
import 'package:smart_crops/features/auth/domain/oauth_redirect.dart';

void main() {
  group('where Google and Facebook send the Farmer back', () {
    test('on the phone it is the app\'s own sign-in link', () {
      expect(oauthRedirectUrl(isWeb: false), 'smartcrops://login-callback');
    });

    test('in a browser it is the page the app is served from', () {
      expect(
        oauthRedirectUrl(isWeb: true, webOrigin: 'http://localhost:8080'),
        'http://localhost:8080/',
      );
    });
  });

  group('deep links reaching the router', () {
    test('the sign-in link is left to Supabase, not routed as a page', () {
      expect(
        deepLinkPath(Uri.parse('smartcrops://login-callback?code=abc')),
        isNull,
      );
    });

    test('a bare app link still opens Home', () {
      expect(deepLinkPath(Uri.parse('smartcrops://home')), '/home');
    });
  });

  test('Android accepts smartcrops links whatever the host', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(manifest, isNot(contains('android:host=')));
  });

  test('Android still declares the smartcrops link scheme', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(manifest, contains('android:scheme="smartcrops"'));
  });
}
