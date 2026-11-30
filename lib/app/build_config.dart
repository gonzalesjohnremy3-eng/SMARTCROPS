/// Build-time constants used by instrumentation so they do not depend on
/// platform APIs. Keep [kAppVersion] in sync with `pubspec.yaml`.
const String kAppVersion = '1.0.0+1';

/// Set to true after the `analytics_events` migration is pushed. Until
/// then, events are printed to the debug console instead of the network.
const bool kRemoteAnalyticsEnabled = true;

/// `--dart-define=SCAN_ENGINE=local_ml` runs the bundled trained model
/// on-device. Anything else keeps the Supabase `scan-crop` edge function.
const String kScanEngine = String.fromEnvironment(
  'SCAN_ENGINE',
  defaultValue: 'api',
);
/// The trained v1 model is the default for `local_ml`; the dart-defines allow
/// experiments with a replacement or with the older bootstrap model.
const String kLocalModelAsset = String.fromEnvironment(
  'SCAN_MODEL_ASSET',
  defaultValue: 'assets/models/crop_classifier_v1.tflite',
);
const String kLocalLabelsAsset = String.fromEnvironment(
  'SCAN_LABELS_ASSET',
  defaultValue: 'assets/models/labels_v1_model.json',
);
const String kLocalMetaAsset = String.fromEnvironment(
  'SCAN_META_ASSET',
  defaultValue: 'assets/models/model_meta_v1.json',
);

/// Thresholds are whole percentages so they stay compile-time constants.
const int kScanMinProbabilityPercent = int.fromEnvironment(
  'SCAN_MIN_PROBABILITY_PERCENT',
  defaultValue: 60,
);
const int kScanMinMarginPercent = int.fromEnvironment(
  'SCAN_MIN_MARGIN_PERCENT',
  defaultValue: 15,
);
const double kScanMinProbability = kScanMinProbabilityPercent / 100;
const double kScanMinMargin = kScanMinMarginPercent / 100;
