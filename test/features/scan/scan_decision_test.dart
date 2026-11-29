import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/features/scan/domain/scan_taxonomy.g.dart';
import 'package:smart_crops/features/scan/services/local_scan_engine.dart';

ScanClass _class(String id) =>
    scanTaxonomy.firstWhere((entry) => entry.id == id);

void main() {
  final model = [
    _class('rice_blast'),
    _class('rice_healthy'),
    _class('corn_common_rust'),
  ];
  final rice = classesForCrop('Rice');

  test('a confident, clearly separated crop diagnosis is accepted', () {
    final decision = decideScan(
      probabilities: [0.82, 0.10, 0.08],
      modelClasses: model,
      allowedClasses: rice,
    );

    expect(decision.isInconclusive, isFalse);
    expect(decision.scanClass?.id, 'rice_blast');
    expect(decision.confidence, closeTo(0.82, 1e-9));
  });

  test('a top probability below 0.60 is inconclusive', () {
    final decision = decideScan(
      probabilities: [0.55, 0.30, 0.15],
      modelClasses: model,
      allowedClasses: rice,
    );

    expect(decision.isInconclusive, isTrue);
  });

  test('a thin margin between the top two is inconclusive', () {
    final decision = decideScan(
      probabilities: [0.70, 0.60, 0.10],
      modelClasses: model,
      allowedClasses: rice,
    );

    expect(decision.isInconclusive, isTrue);
  });

  test('a winner outside the crop mask cannot be diagnosed', () {
    final decision = decideScan(
      probabilities: [0.05, 0.05, 0.90],
      modelClasses: model,
      allowedClasses: rice,
    );

    expect(decision.isInconclusive, isTrue);
  });

  test('a crop with no model classes is inconclusive', () {
    final decision = decideScan(
      probabilities: [0.9, 0.05, 0.05],
      modelClasses: model,
      allowedClasses: classesForCrop('Mango'),
    );

    expect(decision.isInconclusive, isTrue);
  });

  test('the thresholds can be tightened for a stricter model', () {
    final decision = decideScan(
      probabilities: [0.82, 0.10, 0.08],
      modelClasses: model,
      allowedClasses: rice,
      minProbability: 0.90,
    );

    expect(decision.isInconclusive, isTrue);
  });
}
