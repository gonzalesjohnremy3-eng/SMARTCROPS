import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The scan function downloads a photo only from the Farmer's own folder in
/// this bucket. If the app ever uploads somewhere else or sends a signed link,
/// every scan is refused with a 400, and the app would hide that behind a
/// fallback result that looks real.
String _acceptedBucket() {
  final auth = File('supabase/functions/scan-crop/auth.ts').readAsStringSync();
  return RegExp(
    r'/storage/v1/object/public/([\w-]+)/\$\{userId\}/',
  ).firstMatch(auth)!.group(1)!;
}

Matcher _uploadsWhereTheFunctionAccepts() => allOf(
  contains(".from('${_acceptedBucket()}')"),
  contains('getPublicUrl'),
  contains(r"'${session.user.id}/"),
);

void main() {
  test('the direct scan upload matches what the function accepts', () {
    expect(
      File(
        'lib/features/scan/screens/scan_review_screen.dart',
      ).readAsStringSync(),
      _uploadsWhereTheFunctionAccepts(),
    );
  });

  test('the queued scan upload matches what the function accepts', () {
    expect(
      File(
        'lib/features/scan/services/scan_queue_provider.dart',
      ).readAsStringSync(),
      _uploadsWhereTheFunctionAccepts(),
    );
  });
}
