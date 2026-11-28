import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:smart_crops/features/scan/domain/scan_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('the AI being unavailable may fall back to a preliminary result', () {
    test('waiting too long', () {
      expect(scanFailureMeansUnavailable(TimeoutException('slow')), isTrue);
    });

    test('no network', () {
      expect(
        scanFailureMeansUnavailable(const SocketException('offline')),
        isTrue,
      );
    });

    test('a failed web request', () {
      expect(
        scanFailureMeansUnavailable(http.ClientException('offline')),
        isTrue,
      );
    });

    test('the function saying the AI is unavailable (503)', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 503)),
        isTrue,
      );
    });

    test('every key being rate limited (429)', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 429)),
        isTrue,
      );
    });

    test('the platform timing out in front of the function (504)', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 504)),
        isTrue,
      );
    });
  });

  group('real problems must not be dressed up as a result', () {
    test('a refused photo address (400)', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 400)),
        isFalse,
      );
    });

    test('an expired sign-in (401)', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 401)),
        isFalse,
      );
    });

    test('a user mismatch (403)', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 403)),
        isFalse,
      );
    });

    test('the function crashing (500) is a bug to see, not to hide', () {
      expect(
        scanFailureMeansUnavailable(const FunctionException(status: 500)),
        isFalse,
      );
    });

    test('an unexpected error in the app', () {
      expect(scanFailureMeansUnavailable(StateError('bug')), isFalse);
    });
  });
}
