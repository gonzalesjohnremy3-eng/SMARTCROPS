import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_crops/app/build_config.dart';
import 'package:smart_crops/features/scan/domain/diagnosis_knowledge_base.dart';
import 'package:smart_crops/features/scan/domain/scan_engine.dart';
import 'package:smart_crops/features/scan/domain/scan_taxonomy.g.dart';
import 'package:smart_crops/models/app_models.dart';
import 'package:smart_crops/services/smart_crops_service.dart';

class ScanPrediction {
  const ScanPrediction({required this.probabilities, required this.classes});

  final List<double> probabilities;
  final List<ScanClass> classes;
}

abstract class ScanClassifier {
  Future<ScanPrediction> classify(Uint8List imageBytes);
}

class ScanDecision {
  const ScanDecision({
    required this.isInconclusive,
    this.scanClass,
    this.confidence = 0,
  });

  final bool isInconclusive;
  final ScanClass? scanClass;
  final double confidence;
}

/// Picks a diagnosis only when the winner is in the crop's mask, clears
/// [kMinScanProbability], and beats the runner-up by [kMinScanMargin].
ScanDecision decideScan({
  required List<double> probabilities,
  required List<ScanClass> modelClasses,
  required List<ScanClass> allowedClasses,
  double minProbability = kMinScanProbability,
  double minMargin = kMinScanMargin,
}) {
  if (allowedClasses.isEmpty) return const ScanDecision(isInconclusive: true);

  final allowedIds = allowedClasses.map((entry) => entry.id).toSet();
  ScanClass? winner;
  var top = -1.0;
  var second = -1.0;
  final limit = probabilities.length < modelClasses.length
      ? probabilities.length
      : modelClasses.length;
  for (var index = 0; index < limit; index++) {
    final entry = modelClasses[index];
    if (!allowedIds.contains(entry.id)) continue;
    final probability = probabilities[index];
    if (probability > top) {
      second = top;
      top = probability;
      winner = entry;
    } else if (probability > second) {
      second = probability;
    }
  }

  if (winner == null || top < minProbability) {
    return const ScanDecision(isInconclusive: true);
  }
  if (second >= 0 && (top - second) < minMargin) {
    return const ScanDecision(isInconclusive: true);
  }
  return ScanDecision(
    isInconclusive: false,
    scanClass: winner,
    confidence: top,
  );
}

class LocalScanEngine implements ScanEngine {
  LocalScanEngine(this._service, {ScanClassifier? classifier})
    : _classifier = classifier ?? TfliteScanClassifier();

  final SmartCropsService _service;
  final ScanClassifier _classifier;

  @override
  Future<ScanHistoryItem?> scan({
    required XFile image,
    required String imageUrl,
    required String cropName,
    bool allowOfflineDemo = true,
  }) async {
    final bytes = await image.readAsBytes();

    ScanPrediction prediction;
    try {
      prediction = await _classifier.classify(bytes);
    } catch (error) {
      // Debug builds fail fast so a broken model is caught in development;
      // release builds still record an honest Inconclusive Scan.
      assert(false, 'Bundled scan model failed: $error');
      return _saveInconclusive(imageUrl: imageUrl, cropName: cropName);
    }

    final decision = decideScan(
      probabilities: prediction.probabilities,
      modelClasses: prediction.classes,
      allowedClasses: classesForCrop(cropName),
    );
    if (decision.isInconclusive) {
      return _saveInconclusive(
        imageUrl: imageUrl,
        cropName: cropName,
        confidence: decision.confidence,
      );
    }

    final entry = decision.scanClass!;
    final details = knowledgeFor(
      diseaseDetected: entry.knowledge,
      cropName: cropName,
    );
    return _service.saveLocalScan(
      imageUrl: imageUrl,
      cropName: cropName,
      diseaseDetected: entry.diagnosis,
      confidenceScore: (decision.confidence * 100).clamp(0, 100),
      recommendedActions: details.immediateActions,
      outcome: 'diagnosis',
    );
  }

  Future<ScanHistoryItem?> _saveInconclusive({
    required String imageUrl,
    required String cropName,
    double confidence = 0,
  }) {
    return _service.saveLocalScan(
      imageUrl: imageUrl,
      cropName: cropName,
      diseaseDetected: 'Inconclusive',
      confidenceScore: (confidence * 100).clamp(0, 100),
      recommendedActions: const [],
      outcome: 'inconclusive',
      notify: false,
    );
  }
}

/// Runs the bundled TFLite classifier. The model expects 224x224 RGB scaled
/// to [-1, 1] and returns one probability per label in the labels asset.
class TfliteScanClassifier implements ScanClassifier {
  TfliteScanClassifier({
    this.modelAsset = kLocalModelAsset,
    this.labelsAsset = kLocalLabelsAsset,
  });

  final String modelAsset;
  final String labelsAsset;

  Interpreter? _interpreter;
  List<ScanClass>? _classes;

  @override
  Future<ScanPrediction> classify(Uint8List imageBytes) async {
    final interpreter = _interpreter ??= await Interpreter.fromAsset(
      modelAsset,
    );
    final classes = _classes ??= await _loadClasses();

    final inputShape = interpreter.getInputTensor(0).shape;
    final height = inputShape.length == 4 && inputShape[1] > 0
        ? inputShape[1]
        : 224;
    final width = inputShape.length == 4 && inputShape[2] > 0
        ? inputShape[2]
        : 224;

    final pixels = await _decode(imageBytes, width, height);
    final input = Float32List(width * height * 3);
    for (var index = 0; index < width * height; index++) {
      final rgba = index * 4;
      input[index * 3] = pixels[rgba] / 127.5 - 1;
      input[index * 3 + 1] = pixels[rgba + 1] / 127.5 - 1;
      input[index * 3 + 2] = pixels[rgba + 2] / 127.5 - 1;
    }

    final outputSize = interpreter.getOutputTensor(0).shape.last;
    if (outputSize != classes.length) {
      throw StateError(
        'Model returns $outputSize classes but labels has ${classes.length}',
      );
    }
    final output = List.filled(outputSize, 0.0).reshape([1, outputSize]);
    interpreter.run(input.reshape(inputShape), output);

    return ScanPrediction(
      probabilities: List<double>.from(output[0] as List),
      classes: classes,
    );
  }

  Future<List<ScanClass>> _loadClasses() async {
    final raw = await rootBundle.loadString(labelsAsset);
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) {
          final id = (item as Map<String, dynamic>)['id'] as String;
          return scanTaxonomy.firstWhere(
            (entry) => entry.id == id,
            orElse: () => throw StateError('Unknown scan class $id'),
          );
        })
        .toList(growable: false);
  }

  Future<Uint8List> _decode(Uint8List bytes, int width, int height) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: width,
      targetHeight: height,
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final data = await frame.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (data == null) throw StateError('Could not read image pixels');
        return data.buffer.asUint8List();
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
