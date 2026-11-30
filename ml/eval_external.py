"""Evaluate an exported TFLite scan model on source-held-out images.

`ml/fetch_datasets.py --source full` writes those images to `ml/data/external`
by default. This is the honest check: the training run never saw them, and for
rice they come from a different source than the Zenodo training images.
"""
import argparse
import json
from collections import defaultdict
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = json.loads((ROOT / "ml" / "manifest.json").read_text(encoding="utf-8"))
IMAGE_SIZE = (224, 224)
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png"}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--model", type=Path, default=ROOT / "ml" / "out" / "crop_classifier_v1.tflite"
    )
    parser.add_argument(
        "--labels", type=Path, default=ROOT / "ml" / "out" / "labels_v1_model.json"
    )
    parser.add_argument(
        "--external", type=Path, default=ROOT / "ml" / "data" / "external"
    )
    parser.add_argument("--probability", type=float, default=0.60)
    parser.add_argument("--margin", type=float, default=0.15)
    args = parser.parse_args()

    if not args.external.is_dir():
        raise SystemExit(
            f"No external images under {args.external}. Run "
            "ml/fetch_datasets.py --source full first."
        )

    model_path = args.model.resolve()
    external = args.external.resolve()
    try:
        model_label = model_path.relative_to(ROOT)
    except ValueError:
        model_label = model_path

    labels = json.loads(args.labels.resolve().read_text(encoding="utf-8"))
    class_ids = [entry["id"] for entry in labels]
    crop_of = {entry["id"]: entry["crop"] for entry in MANIFEST["classes"]}
    allowed = defaultdict(list)
    for index, class_id in enumerate(class_ids):
        allowed[crop_of[class_id]].append(index)

    interpreter = tf.lite.Interpreter(
        model_path=str(args.model),
        experimental_op_resolver_type=(
            tf.lite.experimental.OpResolverType.BUILTIN_WITHOUT_DEFAULT_DELEGATES
        ),
    )
    interpreter.allocate_tensors()
    input_detail = interpreter.get_input_details()[0]
    output_detail = interpreter.get_output_details()[0]

    rows = []
    totals = {"images": 0, "top1": 0, "accepted": 0, "accepted_correct": 0}
    for class_id in class_ids:
        folder = args.external / class_id
        images = sorted(
            path
            for path in folder.iterdir()
            if path.suffix.lower() in IMAGE_SUFFIXES
        ) if folder.is_dir() else []
        if not images:
            continue

        candidates = allowed[crop_of[class_id]]
        top1 = accepted = accepted_correct = 0
        for path in images:
            image = Image.open(path).convert("RGB").resize(IMAGE_SIZE)
            tensor = (np.asarray(image, dtype=np.float32) / 127.5) - 1.0
            interpreter.set_tensor(input_detail["index"], tensor[None, ...])
            interpreter.invoke()
            probabilities = interpreter.get_tensor(output_detail["index"])[0]
            ranked = sorted(
                ((float(probabilities[index]), class_ids[index]) for index in candidates),
                reverse=True,
            )
            top_probability, top_id = ranked[0]
            runner_up = ranked[1][0] if len(ranked) > 1 else 0.0
            correct = top_id == class_id
            top1 += int(correct)
            if top_probability >= args.probability and (
                top_probability - runner_up
            ) >= args.margin:
                accepted += 1
                accepted_correct += int(correct)

        totals["images"] += len(images)
        totals["top1"] += top1
        totals["accepted"] += accepted
        totals["accepted_correct"] += accepted_correct
        rows.append(
            (
                class_id,
                len(images),
                top1 / len(images),
                accepted / len(images),
                accepted_correct / accepted if accepted else 0.0,
            )
        )

    if not rows:
        raise SystemExit(f"No labelled images found under {args.external}.")

    lines = [
        "# External (source-held-out) scan evaluation",
        "",
        f"- Model: `{model_label}`",
        f"- Images: {totals['images']}",
        f"- Thresholds: probability {args.probability:.2f}, margin {args.margin:.2f}",
        f"- Top-1 accuracy: **{totals['top1'] / totals['images']:.3f}**",
        f"- Accepted accuracy: "
        f"**{totals['accepted_correct'] / totals['accepted']:.3f}** "
        f"at {totals['accepted'] / totals['images']:.1%} coverage",
        "",
        "| class | images | top-1 | coverage | accepted accuracy |",
        "| --- | ---: | ---: | ---: | ---: |",
        *(
            f"| `{class_id}` | {count} | {top1:.2f} | {coverage:.1%} | {accuracy:.2f} |"
            for class_id, count, top1, coverage, accuracy in rows
        ),
        "",
    ]
    text = "\n".join(lines)
    print(text)

    out = ROOT / "ml" / "out"
    out.mkdir(parents=True, exist_ok=True)
    (out / "eval_external.md").write_text(text, encoding="utf-8")
    (out / "eval_external.json").write_text(
        json.dumps(
            {
                "thresholds": {"probability": args.probability, "margin": args.margin},
                "totals": totals,
                "classes": [
                    {
                        "id": class_id,
                        "images": count,
                        "top1": top1,
                        "coverage": coverage,
                        "accepted_accuracy": accuracy,
                    }
                    for class_id, count, top1, coverage, accuracy in rows
                ],
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
