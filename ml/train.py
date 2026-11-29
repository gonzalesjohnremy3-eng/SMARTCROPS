"""Train the Smart Crops leaf classifier.

Bootstrap (CPU, this machine):
    python ml/fetch_datasets.py --per-class 60
    python ml/train.py --mode bootstrap

Full (Colab, GPU): point --data at the prepared Zenodo/TFDS set and run
    python ml/train.py --mode full
"""
import argparse
import json
import random
import shutil
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import tensorflow as tf

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = json.loads((ROOT / "ml" / "manifest.json").read_text(encoding="utf-8"))
PREPARED = ROOT / "ml" / "data" / "prepared"
ASSETS = ROOT / "assets" / "models"
OUT = ROOT / "ml" / "out"
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png"}
IMAGE_SIZE = (224, 224)
AUTOTUNE = tf.data.AUTOTUNE


def prepared_classes(data_dir: Path) -> list[dict]:
    classes = []
    for entry in MANIFEST["classes"]:
        folder = data_dir / entry["id"]
        if not folder.is_dir():
            continue
        if any(path.suffix.lower() in IMAGE_SUFFIXES for path in folder.iterdir()):
            classes.append(entry)
    return classes


def load_split(data_dir: Path, classes: list[dict], test_fraction: float, seed: int):
    train_paths, train_labels, test_paths, test_labels = [], [], [], []
    rng = random.Random(seed)
    for index, entry in enumerate(classes):
        paths = sorted(
            path
            for path in (data_dir / entry["id"]).iterdir()
            if path.suffix.lower() in IMAGE_SUFFIXES
        )
        rng.shuffle(paths)
        test_count = max(1, int(len(paths) * test_fraction))
        test_paths.extend(paths[:test_count])
        test_labels.extend([index] * test_count)
        train_paths.extend(paths[test_count:])
        train_labels.extend([index] * (len(paths) - test_count))
    return (
        (train_paths, train_labels),
        (test_paths, test_labels),
    )


def decode(path, label):
    raw = tf.io.read_file(path)
    image = tf.io.decode_image(raw, channels=3, expand_animations=False)
    image = tf.image.resize(image, IMAGE_SIZE)
    image = tf.cast(image, tf.float32) / 127.5 - 1.0
    image.set_shape((*IMAGE_SIZE, 3))
    return image, label


def make_dataset(paths, labels, batch_size: int, shuffle: bool):
    dataset = tf.data.Dataset.from_tensor_slices(
        ([str(path) for path in paths], np.asarray(labels, dtype=np.int32))
    )
    if shuffle:
        dataset = dataset.shuffle(
            min(len(paths), 2000), seed=7, reshuffle_each_iteration=False
        )
    dataset = dataset.map(decode, num_parallel_calls=AUTOTUNE)
    return dataset.batch(batch_size).prefetch(AUTOTUNE)


def one_hot(labels, count: int) -> np.ndarray:
    return tf.keras.utils.to_categorical(labels, num_classes=count)


def per_class_report(y_true, y_pred, class_ids):
    matrix = np.zeros((len(class_ids), len(class_ids)), dtype=int)
    for truth, predicted in zip(y_true, y_pred):
        matrix[truth][predicted] += 1
    rows = []
    for index, class_id in enumerate(class_ids):
        true_positive = matrix[index][index]
        support = matrix[index].sum()
        predicted_count = matrix[:, index].sum()
        precision = true_positive / predicted_count if predicted_count else 0.0
        recall = true_positive / support if support else 0.0
        f1 = (
            2 * precision * recall / (precision + recall)
            if precision + recall
            else 0.0
        )
        rows.append(
            f"| `{class_id}` | {support} | {precision:.2f} | {recall:.2f} | {f1:.2f} |"
        )
    return rows, matrix


def build_head(num_classes: int) -> tf.keras.Model:
    return tf.keras.Sequential(
        [
            tf.keras.layers.Input((960,)),
            tf.keras.layers.Dropout(0.2),
            tf.keras.layers.Dense(num_classes, activation="softmax", name="head"),
        ]
    )


def write_labels(path: Path, classes: list[dict]) -> None:
    path.write_text(
        json.dumps(
            [
                {
                    "id": entry["id"],
                    "crop": entry["crop"],
                    "diagnosis": entry["diagnosis"],
                    "knowledge": entry["knowledge"],
                }
                for entry in classes
            ],
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


def write_meta(path: Path, classes, version: str, mode: str, counts) -> None:
    path.write_text(
        json.dumps(
            {
                "version": version,
                "mode": mode,
                "created_at": datetime.now(timezone.utc).isoformat(),
                "input": {"shape": [1, *IMAGE_SIZE, 3], "range": [-1, 1]},
                "output": {"shape": [1, len(classes)]},
                "num_classes": len(classes),
                "classes": [entry["id"] for entry in classes],
                "counts": counts,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


def verify_tflite(tflite_model: bytes, keras_model, test_images, test_labels):
    # XNNPACK cannot prepare some fully integer graphs on all CPUs; use the
    # reference resolver so verification measures the model, not the delegate.
    interpreter = tf.lite.Interpreter(
        model_content=tflite_model,
        experimental_op_resolver_type=(
            tf.lite.experimental.OpResolverType.BUILTIN_WITHOUT_DEFAULT_DELEGATES
        ),
    )
    interpreter.allocate_tensors()
    input_detail = interpreter.get_input_details()[0]
    output_detail = interpreter.get_output_details()[0]

    matches = 0
    max_diff = 0.0
    keras_probs = keras_model.predict(test_images, verbose=0)
    for index in range(len(test_images)):
        interpreter.set_tensor(input_detail["index"], test_images[index : index + 1])
        interpreter.invoke()
        probabilities = interpreter.get_tensor(output_detail["index"])[0]
        max_diff = max(max_diff, float(np.max(np.abs(probabilities - keras_probs[index]))))
        if int(np.argmax(probabilities)) == int(np.argmax(keras_probs[index])):
            matches += 1
    return {
        "input_shape": list(input_detail["shape"]),
        "output_shape": list(output_detail["shape"]),
        "argmax_matches": f"{matches}/{len(test_images)}",
        "max_abs_diff": round(max_diff, 6),
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--mode", choices=["bootstrap", "full"], default="bootstrap")
    parser.add_argument("--data", type=Path, default=PREPARED)
    parser.add_argument("--epochs", type=int, default=40)
    parser.add_argument("--batch-size", type=int, default=32)
    parser.add_argument("--test-fraction", type=float, default=0.2)
    parser.add_argument("--seed", type=int, default=7)
    parser.add_argument("--unfreeze-layers", type=int, default=40)
    parser.add_argument("--finetune-epochs", type=int, default=10)
    parser.add_argument("--finetune-lr", type=float, default=1e-4)
    parser.add_argument("--representative-images", type=int, default=100)
    parser.add_argument(
        "--quantize",
        choices=["int8", "dynamic", "float16"],
        default="dynamic",
    )
    args = parser.parse_args()

    classes = prepared_classes(args.data)
    if not classes:
        raise SystemExit(
            f"No prepared classes under {args.data}. Run ml/fetch_datasets.py first."
        )
    class_ids = [entry["id"] for entry in classes]
    print(f"classes ({len(classes)}): {', '.join(class_ids)}")

    (train_paths, train_labels), (test_paths, test_labels) = load_split(
        args.data, classes, args.test_fraction, args.seed
    )
    print(f"train {len(train_paths)} / test {len(test_paths)}")
    if not train_paths or not test_paths:
        raise SystemExit("Not enough images for a train/test split.")

    train_ds = make_dataset(train_paths, train_labels, args.batch_size, True)
    test_ds = make_dataset(test_paths, test_labels, args.batch_size, False)
    train_images = train_ds.map(lambda image, _: image)
    test_images = test_ds.map(lambda image, _: image)

    # Labels must follow the shuffled dataset order, not the original lists.
    train_labels = np.concatenate(
        [labels.numpy() for _, labels in train_ds], axis=0
    )
    test_labels = np.concatenate(
        [labels.numpy() for _, labels in test_ds], axis=0
    )

    base = tf.keras.applications.MobileNetV3Large(
        include_top=False,
        weights="imagenet",
        pooling="avg",
        include_preprocessing=False,
    )
    base.trainable = False

    print("extracting ImageNet features")
    train_features = base.predict(train_images, verbose=1)
    test_features = base.predict(test_images, verbose=1)

    head = build_head(len(classes))
    head.compile(
        optimizer=tf.keras.optimizers.Adam(1e-3),
        loss="categorical_crossentropy",
        metrics=["accuracy"],
    )
    counts = np.bincount(train_labels, minlength=len(classes))
    class_weight = {
        index: float(len(train_labels) / (len(classes) * max(1, count)))
        for index, count in enumerate(counts)
    }
    head.fit(
        train_features,
        one_hot(train_labels, len(classes)),
        validation_data=(
            test_features,
            one_hot(test_labels, len(classes)),
        ),
        epochs=args.epochs,
        batch_size=args.batch_size,
        class_weight=class_weight,
        callbacks=[
            tf.keras.callbacks.EarlyStopping(
                monitor="val_accuracy", patience=6, restore_best_weights=True
            )
        ],
        verbose=2,
    )

    inputs = tf.keras.Input((*IMAGE_SIZE, 3))
    features = base(inputs, training=False)
    outputs = head(features)
    model = tf.keras.Model(inputs, outputs)

    if args.mode == "full" and args.finetune_epochs > 0:
        for layer in base.layers[: -args.unfreeze_layers]:
            layer.trainable = False
        base.trainable = True

        def one_hot_label(image, label):
            return image, tf.one_hot(label, len(classes))

        def augment(image, label):
            image = tf.image.random_flip_left_right(image)
            image = tf.image.random_brightness(image, 0.1)
            image = tf.image.random_contrast(image, 0.8, 1.2)
            return image, label

        tune_train = (
            train_ds.map(one_hot_label)
            .map(augment, num_parallel_calls=AUTOTUNE)
            .prefetch(AUTOTUNE)
        )
        tune_test = test_ds.map(one_hot_label).prefetch(AUTOTUNE)
        model.compile(
            optimizer=tf.keras.optimizers.Adam(args.finetune_lr),
            loss="categorical_crossentropy",
            metrics=["accuracy"],
        )
        print(f"fine-tuning last {args.unfreeze_layers} base layers")
        model.fit(
            tune_train,
            validation_data=tune_test,
            epochs=args.finetune_epochs,
            callbacks=[
                tf.keras.callbacks.EarlyStopping(
                    monitor="val_accuracy", patience=4, restore_best_weights=True
                )
            ],
            verbose=2,
        )

    if args.mode == "full":
        probabilities = model.predict(test_images, verbose=0)
    else:
        probabilities = head.predict(test_features, verbose=0)
    predictions = np.argmax(probabilities, axis=1)
    accuracy = float(np.mean(predictions == np.asarray(test_labels)))
    rows, matrix = per_class_report(test_labels, predictions, class_ids)

    if args.mode == "full":
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / "eval_predictions.json").write_text(
            json.dumps(
                {
                    "classes": class_ids,
                    "labels": [int(value) for value in np.asarray(test_labels)],
                    "probabilities": probabilities.tolist(),
                }
            ),
            encoding="utf-8",
        )

    version = "v0-bootstrap" if args.mode == "bootstrap" else "v1"
    if args.mode == "bootstrap":
        model_path = ASSETS / "crop_classifier_v0_bootstrap.tflite"
        labels_path = ASSETS / "labels_v0_bootstrap.json"
        meta_path = ASSETS / "model_meta_v0_bootstrap.json"
    else:
        OUT.mkdir(parents=True, exist_ok=True)
        model_path = OUT / "crop_classifier_v1.tflite"
        labels_path = OUT / "labels_v1_model.json"
        meta_path = OUT / "model_meta_v1.json"

    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    quantize = "float16" if args.mode == "bootstrap" else args.quantize
    if quantize == "float16":
        # Float16 keeps the confidence values close to the evaluated model.
        converter.target_spec.supported_types = [tf.float16]
        quantisation = "float16 weights, float32 I/O"
    elif quantize == "dynamic":
        quantisation = "dynamic-range INT8 weights, float32 I/O"
    else:
        # Full integer quantisation with float I/O keeps the app's input and
        # output contract while quantising the internal tensors.
        def representative_dataset():
            yielded = 0
            for batch in train_images:
                for image in batch:
                    yield [tf.expand_dims(image, 0).numpy()]
                    yielded += 1
                    if yielded >= args.representative_images:
                        return

        converter.representative_dataset = representative_dataset
        converter.target_spec.supported_ops = [
            tf.lite.OpsSet.TFLITE_BUILTINS_INT8
        ]
        converter.inference_input_type = tf.float32
        converter.inference_output_type = tf.float32
        quantisation = "INT8 weights and activations, float32 I/O"
    tflite_model = converter.convert()
    model_path.parent.mkdir(parents=True, exist_ok=True)
    model_path.write_bytes(tflite_model)
    write_labels(labels_path, classes)
    write_meta(meta_path, classes, version, args.mode, dict(zip(class_ids, counts.tolist())))

    sample = np.concatenate(
        [batch[0].numpy() for batch in test_ds.take(1)], axis=0
    )[:8]
    verification = verify_tflite(
        tflite_model, model, sample, test_labels[: len(sample)]
    )

    report = [
        f"# Scan model {version} ({args.mode})",
        "",
        f"Trained {datetime.now(timezone.utc).isoformat()} from {len(train_paths)} images "
        f"({len(classes)} classes); tested on {len(test_paths)}.",
        "",
        *(
            f"> {note}"
            for note in (
                [
                    "The bootstrap model is an integration artifact, not a shipping model.",
                    "Rice tungro, pechay, and the full Zenodo/PlantVillage sets are absent.",
                ]
                if args.mode == "bootstrap"
                else ["Confirm pechay coverage before shipping."]
            )
        ),
        "",
        f"- Test accuracy: **{accuracy:.3f}**",
        f"- Quantisation: **{quantisation}**",
        *(
            [
                f"- Fine-tuned last {args.unfreeze_layers} base layers for "
                f"{args.finetune_epochs} epochs at lr {args.finetune_lr}"
            ]
            if args.mode == "full" and args.finetune_epochs > 0
            else []
        ),
        f"- Model size: **{len(tflite_model) / 1024 / 1024:.2f} MB**",
        f"- TFLite check: argmax {verification['argmax_matches']}, "
        f"max abs diff {verification['max_abs_diff']}",
        f"- TFLite input {verification['input_shape']} → "
        f"output {verification['output_shape']}",
        "",
        "| class | support | precision | recall | f1 |",
        "| --- | ---: | ---: | ---: | ---: |",
        *rows,
        "",
        "Confusion matrix (rows = truth, columns = prediction):",
        "",
        "```",
        " ".join(f"{entry:>4}" for entry in [""] + [c[:4] for c in class_ids]),
        *[
            " ".join(f"{value:>4}" for value in [class_ids[index][:4]] + list(row))
            for index, row in enumerate(matrix)
        ],
        "```",
        "",
    ]
    report_path = ROOT / "ml" / ("eval_report_bootstrap.md" if args.mode == "bootstrap" else "eval_report.md")
    report_path.write_text("\n".join(report), encoding="utf-8")
    print(f"wrote {model_path.relative_to(ROOT)} ({len(tflite_model)} bytes)")
    print(f"wrote {labels_path.relative_to(ROOT)}")
    print(f"wrote {meta_path.relative_to(ROOT)}")
    print(f"wrote {report_path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
