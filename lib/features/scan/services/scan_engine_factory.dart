import 'package:smart_crops/app/build_config.dart';
import 'package:smart_crops/features/scan/domain/scan_engine.dart';
import 'package:smart_crops/features/scan/services/api_scan_engine.dart';
import 'package:smart_crops/features/scan/services/local_scan_engine.dart';
import 'package:smart_crops/services/smart_crops_service.dart';

final _engines = <SmartCropsService, ScanEngine>{};

/// One engine per service so the loaded model and interpreter are reused.
ScanEngine scanEngineFor(SmartCropsService service) {
  return _engines.putIfAbsent(
    service,
    () => kScanEngine == 'local_ml'
        ? LocalScanEngine(service)
        : ApiScanEngine(service),
  );
}
