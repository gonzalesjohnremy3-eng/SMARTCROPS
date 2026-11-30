# On-device trained scan model behind a build flag

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

Scanning currently calls the `scan-crop` edge function, which needs provider API keys and a connection. A second path is needed that works without those keys and can later serve Farmers offline. There were no datasets or ML dependencies in the repo, and the AI path must stay available while the new one is trained and evaluated.

## Decision

Add `SCAN_ENGINE=local_ml` as a build-time flag. The default remains the existing edge-function path. The local path runs a bundled classifier on the device with `flutter_litert`, feeds it a 224x224 image in the model's expected range, and decides from a fixed crop taxonomy: fourteen classes in `ml/manifest.json`, with an eleven-class bootstrap model shipped first. A winner must be inside the selected crop's mask, at least 60% confident, and ahead of the runner-up by 15 points; otherwise the Scan is Inconclusive. Curated knowledge-base entries supply the treatment steps, so the model never writes crop advice.

## Consequences

- Inconclusive Scans are stored in the Health Log, excluded from statistics, and send no notification or confidence figure.
- A `scan_history.outcome` migration is required before a local-mode build can save a Scan.
- The bootstrap lacks rice tungro and pechay and was only an integration artifact; the full v1 model is now bundled as the default for local builds. Pechay still has no labelled export, so those Farmers get Inconclusive until images are supplied.
- Free Scan quota and Agri Pro are unchanged: an Inconclusive Scan still uses a scan.
- Taxonomy, label file, model output size, and curated knowledge are covered by contract tests.

## Considered alternatives

- **Keep only the API path:** continues to depend on provider keys and connectivity; rejected.
- **Replace the API path outright:** would remove a working, evaluated engine before the local model is ready; rejected. Web builds of `local_ml` fall back to the API engine because TFLite is not available there.
- **`tflite_flutter`:** no longer maintained; `flutter_litert` keeps the same interpreter API and is maintained.
