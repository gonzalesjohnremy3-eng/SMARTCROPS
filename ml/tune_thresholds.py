"""Suggest scan thresholds from a model evaluation dump.

Run after `ml/train.py --mode full`:
    python ml/tune_thresholds.py

The search maximises accuracy among accepted scans while keeping at least
--min-coverage of the test set accepted, mirroring the app's crop mask.
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = json.loads((ROOT / "ml" / "manifest.json").read_text(encoding="utf-8"))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--predictions",
        type=Path,
        default=ROOT / "ml" / "out" / "eval_predictions.json",
    )
    parser.add_argument("--min-coverage", type=float, default=0.5)
    args = parser.parse_args()

    data = json.loads(args.predictions.read_text(encoding="utf-8"))
    classes = data["classes"]
    labels = data["labels"]
    probabilities = data["probabilities"]

    crop_of = {
        entry["id"]: entry["crop"] for entry in MANIFEST["classes"]
    }
    cases = []
    for truth, values in zip(labels, probabilities):
        crop = crop_of.get(classes[truth])
        allowed = [index for index, name in enumerate(classes) if crop_of.get(name) == crop]
        if not allowed:
            continue
        top_index = max(allowed, key=lambda index: values[index])
        ranked = sorted((values[index] for index in allowed), reverse=True)
        cases.append(
            (
                truth,
                classes[truth],
                classes[top_index],
                ranked[0],
                ranked[1] if len(ranked) > 1 else 0.0,
            )
        )

    best = None
    for probability in [round(0.30 + step * 0.05, 2) for step in range(14)]:
        for margin in [round(step * 0.05, 2) for step in range(11)]:
            accepted = [
                case
                for case in cases
                if case[3] >= probability and case[3] - case[4] >= margin
            ]
            if not accepted:
                continue
            coverage = len(accepted) / len(cases)
            if coverage < args.min_coverage:
                continue
            accuracy = sum(case[1] == case[2] for case in accepted) / len(accepted)
            candidate = (accuracy, coverage, probability, margin)
            if best is None or candidate > best:
                best = candidate

    if best is None:
        raise SystemExit(
            f"No thresholds reach {args.min_coverage:.0%} coverage; "
            "lower --min-coverage or improve the model."
        )

    accuracy, coverage, probability, margin = best
    print(f"cases: {len(cases)}")
    print(f"accepted accuracy: {accuracy:.3f}")
    print(f"coverage: {coverage:.3f}")
    probability_percent = round(probability * 100)
    margin_percent = round(margin * 100)
    print(f"SCAN_MIN_PROBABILITY_PERCENT={probability_percent}")
    print(f"SCAN_MIN_MARGIN_PERCENT={margin_percent}")
    print(
        "flutter build apk --dart-define=SCAN_ENGINE=local_ml "
        f"--dart-define=SCAN_MIN_PROBABILITY_PERCENT={probability_percent} "
        f"--dart-define=SCAN_MIN_MARGIN_PERCENT={margin_percent}"
    )


if __name__ == "__main__":
    main()
