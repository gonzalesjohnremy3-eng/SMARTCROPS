import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:smart_crops/app/build_config.dart';
import 'package:smart_crops/features/scan/domain/scan_engine.dart';
import 'package:smart_crops/features/scan/services/api_scan_engine.dart';
import 'package:smart_crops/features/scan/services/local_scan_engine.dart';
import 'package:smart_crops/services/smart_crops_service.dart';

final _engines = <SmartCropsService, ScanEngine>{};

/// Web has no usable TFLite interpreter, so `local_ml` builds use the
/// Supabase scan function there instead.
bool shouldUseLocalScanEngine({
  required String engine,
  required bool isWeb,
}) =>
    engine == 'local_ml' && !isWeb;

/// One engine per service so the loaded model and interpreter are reused.
ScanEngine scanEngineFor(SmartCropsService service) {
  return _engines.putIfAbsent(
    service,
    () => shouldUseLocalScanEngine(engine: kScanEngine, isWeb: kIsWeb)
        ? LocalScanEngine(service)
        : ApiScanEngine(service),
  );
}
