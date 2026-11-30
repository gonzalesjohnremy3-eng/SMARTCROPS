import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/features/scan/services/scan_engine_factory.dart';

void main() {
  test('local_ml uses the bundled model on native platforms', () {
    expect(
      shouldUseLocalScanEngine(engine: 'local_ml', isWeb: false),
      isTrue,
    );
  });

  test('local_ml falls back to the API engine on web', () {
    expect(
      shouldUseLocalScanEngine(engine: 'local_ml', isWeb: true),
      isFalse,
    );
  });

  test('api stays on the API engine everywhere', () {
    expect(shouldUseLocalScanEngine(engine: 'api', isWeb: false), isFalse);
    expect(shouldUseLocalScanEngine(engine: 'api', isWeb: true), isFalse);
  });
}
