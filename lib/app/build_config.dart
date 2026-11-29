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

const String kLocalModelAsset =
    'assets/models/crop_classifier_v0_bootstrap.tflite';
const String kLocalLabelsAsset = 'assets/models/labels_v0_bootstrap.json';
