import 'package:image_picker/image_picker.dart';
import 'package:smart_crops/features/scan/domain/scan_engine.dart';
import 'package:smart_crops/models/app_models.dart';
import 'package:smart_crops/services/smart_crops_service.dart';

class ApiScanEngine implements ScanEngine {
  ApiScanEngine(this._service);

  final SmartCropsService _service;

  @override
  Future<ScanHistoryItem?> scan({
    required XFile image,
    required String imageUrl,
    required String cropName,
    bool allowOfflineDemo = true,
  }) {
    return _service.performAiScan(
      imageUrl,
      cropName,
      allowOfflineDemo: allowOfflineDemo,
    );
  }
}
