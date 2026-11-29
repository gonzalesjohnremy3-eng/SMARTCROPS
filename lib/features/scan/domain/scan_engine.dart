import 'package:image_picker/image_picker.dart';
import 'package:smart_crops/models/app_models.dart';

/// A local diagnosis needs a clear winner inside the crop mask.
const double kMinScanProbability = 0.60;
const double kMinScanMargin = 0.15;

/// Analyses one photo. The API engine calls the `scan-crop` edge function;
/// the local engine runs the bundled trained model on the device.
abstract class ScanEngine {
  /// Returns the saved scan, or null when the analysis could not run.
  Future<ScanHistoryItem?> scan({
    required XFile image,
    required String imageUrl,
    required String cropName,
    bool allowOfflineDemo = true,
  });
}
