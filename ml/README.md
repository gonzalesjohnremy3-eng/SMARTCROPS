# Scan model pipeline

`ml/` builds the classifier used by the `local_ml` scan engine (ADR 0018). Nothing here runs at app launch; the app only reads the generated assets.

## Commands

```sh
python ml/gen_taxonomy.py                       # manifest -> app taxonomy + labels_v1.json
python ml/fetch_datasets.py --per-class 60      # bootstrap images into ml/data/prepared/
python ml/train.py --mode bootstrap             # assets/models/crop_classifier_v0_bootstrap.tflite
```

For the full set, open `ml/full_dataset_colab.ipynb` in Colab. It installs `ml/requirements.txt`, downloads the Zenodo zips, then runs:

```sh
python ml/fetch_datasets.py --source full --per-class 400
python ml/train.py --mode full                  # full model into ml/out/
python ml/eval_external.py                      # source-held-out check
```

`--remote-zenodo` extracts images directly from Zenodo with HTTP ranges when the zips are not downloaded locally (works anywhere, but slow outside Colab). `--out` redirects the prepared folder for experiments and tests.

Full mode mixes a second rice source (Hugging Face) into the Zenodo rice classes and holds back `--external-per-class` images (default 40) per rice class in `ml/data/external/`. Use `--no-mix-rice` to reproduce the earlier single-source run.

`ml/data/` and `ml/out/` are gitignored. The bootstrap model, its labels, and its metadata are checked in under `assets/models/`.

## Bootstrap model

The bootstrap is an integration artifact, not a shipping model. It has 11 classes (rice blast, brown spot, bacterial leaf blight, healthy; corn NCLB, common rust, gray leaf spot, healthy; tomato early and late blight, healthy). It uses MobileNetV3-Large ImageNet features with a trained head and float16 TFLite weights, about 5.8 MB. Test accuracy is 87.9%; see `ml/eval_report_bootstrap.md`. Rice tungro and pechay are absent, so those scans return Inconclusive until the full run.

Sources for the bootstrap are the Hugging Face rice dataset and the GitHub PlantVillage mirror; see `ml/NOTICE.md`. Zenodo is too slow from a normal connection for a quick bootstrap.

## Full model

The full run adds rice tungro and pechay (healthy vs symptomatic) and trains on a larger set. It trains the head, then fine-tunes the last 40 base layers with flip/brightness/contrast augmentation at a low learning rate. The exported model uses dynamic-range INT8 weights with float32 I/O; `--quantize float16` or `--quantize int8` are available for comparison. Full INT8 activations are experimental: in local validation they changed confidence values substantially (argmax 5/8, max difference 0.69), so they are not the default. It writes `ml/out/crop_classifier_v1.tflite`, `labels_v1_model.json`, `model_meta_v1.json`, and `ml/eval_report.md`. To ship it, replace the bootstrap asset, point `kLocalModelAsset` in `lib/app/build_config.dart` at the new file, and re-check the thresholds against the new evaluation report. Pechay needs a manual export placed in `ml/data/raw/pechay/{healthy,symptomatic}/`. The Roboflow API key path is not automated yet.

## External evaluation

The normal report uses a random split, so training and test images share the same cameras and backgrounds. The first v1 (Zenodo rice, PlantVillage corn/tomato) scored about 99% there but only 70% on held-out rice blast and 38% on held-out rice healthy from a different source — corn/tomato stayed at 96–100%. That is why full mode now mixes rice sources and why `ml/eval_external.py` is part of the run. Ship only when the external table is acceptable for every class; a model that only scores well on its own source is not shippable.

## Using v1 in the app

The v1 assets in `assets/models/` are the defaults for `local_ml` on native platforms (web falls back to the API engine), so this is all a local build needs:

```sh
flutter run --dart-define=SCAN_ENGINE=local_ml
```

The dart-defines `SCAN_MODEL_ASSET`, `SCAN_LABELS_ASSET`, and `SCAN_META_ASSET` remain available for experiments. Thresholds are whole-percent defines: `SCAN_MIN_PROBABILITY_PERCENT` (default 60) and `SCAN_MIN_MARGIN_PERCENT` (default 15). The v1 report and a phone smoke test support 60/15; the tuner's higher suggestions assume the clean evaluation set matches field photos, which is not true. After a full run writes `ml/out/eval_predictions.json`, `python ml/tune_thresholds.py` sweeps both values with the same crop mask as the app and prints a ready-to-use build command. The contract test reads these paths from build config, so pass the same defines when checking a swapped model.

## Contract

`test/features/scan/scan_taxonomy_contract_test.dart` checks that the generated Dart taxonomy matches `labels_v1.json`, that the bootstrap labels are a subset of it, that the model metadata agrees with the labels, and that the bundled file is a TFLite flatbuffer. `test/features/scan/scan_decision_test.dart` covers the confidence, margin, and crop-mask rules without loading native libraries.
