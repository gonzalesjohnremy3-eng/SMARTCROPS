import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/services/smart_crops_service.dart';

/// The Farmer's wait must outlast the function's own time budget. If the app
/// gives up first, the function can still save a scan afterwards, and the app
/// has already shown its own fallback: two results for one photo.
int _serverBudgetMs() {
  final source = File(
    'supabase/functions/scan-crop/index.ts',
  ).readAsStringSync();
  final match = RegExp(
    r'AI_TOTAL_BUDGET_MS\s*=\s*([\d_]+)',
  ).firstMatch(source)!;
  return int.parse(match.group(1)!.replaceAll('_', ''));
}

void main() {
  test('the app waits longer than the scan function takes at most', () {
    expect(aiScanTimeout.inMilliseconds, greaterThan(_serverBudgetMs() + 5000));
  });
}
