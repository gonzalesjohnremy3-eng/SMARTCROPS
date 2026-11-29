import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/features/scan/domain/diagnosis_knowledge_base.dart';
import 'package:smart_crops/features/scan/domain/scan_taxonomy.g.dart';

List<dynamic> _labels(String path) =>
    jsonDecode(File(path).readAsStringSync()) as List<dynamic>;

void main() {
  test('the app taxonomy matches labels_v1.json', () {
    final labels = _labels('assets/models/labels_v1.json');

    expect(
      labels.map((entry) => entry['id']),
      scanTaxonomy.map((entry) => entry.id),
    );
  });

  test('the bootstrap labels are a subset of the taxonomy', () {
    final bootstrap = _labels('assets/models/labels_v0_bootstrap.json');
    final known = scanTaxonomy.map((entry) => entry.id).toSet();

    for (final entry in bootstrap) {
      expect(known, contains(entry['id']));
    }
  });

  test('the bootstrap model agrees with its labels and meta', () {
    final bootstrap = _labels('assets/models/labels_v0_bootstrap.json');
    final meta =
        jsonDecode(
              File(
                'assets/models/model_meta_v0_bootstrap.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;

    expect(meta['num_classes'], bootstrap.length);
    expect(meta['classes'], bootstrap.map((entry) => entry['id']));
    expect((meta['output']['shape'] as List).last, bootstrap.length);
  });

  test('the bundled model is a TFLite flatbuffer', () {
    final bytes = File(
      'assets/models/crop_classifier_v0_bootstrap.tflite',
    ).readAsBytesSync();

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.sublist(4, 8)), 'TFL3');
  });

  test('every named diagnosis has curated guidance', () {
    final curated = allCuratedDetails;

    for (final entry in scanTaxonomy) {
      if (entry.id == 'pechay_symptomatic') continue;
      final details = knowledgeFor(
        diseaseDetected: entry.knowledge,
        cropName: entry.crop,
      );
      if (entry.knowledge == 'Healthy crop') continue;
      expect(
        curated,
        contains(details),
        reason: '${entry.id} needs a knowledge-base entry',
      );
    }
  });

  test('crop names and aliases resolve to the taxonomy', () {
    expect(canonicalCrop('Palay'), 'rice');
    expect(canonicalCrop('Maize'), 'corn');
    expect(
      classesForCrop('Rice').map((entry) => entry.id),
      containsAll([
        'rice_blast',
        'rice_brown_spot',
        'rice_bacterial_leaf_blight',
        'rice_tungro',
        'rice_healthy',
      ]),
    );
    expect(classesForCrop('Mango'), isEmpty);
  });
}
