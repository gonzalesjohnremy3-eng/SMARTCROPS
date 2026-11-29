"""Download a small, class-balanced bootstrap set into ml/data/prepared.

Bootstrap sources (fast, no API key):
  * Rice: huggingface.co/datasets/notnova/Rice_Leaf_Dataset (MIT)
  * Corn/tomato: github.com/spMohanty/PlantVillage-Dataset (CC BY-SA 3.0)

The full run (ml/train.py --mode full) uses the larger Zenodo/TFDS sources
described in ml/NOTICE.md and ml/README.md.
"""
import argparse
import json
import random
import shutil
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = json.loads((ROOT / "ml" / "manifest.json").read_text(encoding="utf-8"))
PREPARED = ROOT / "ml" / "data" / "prepared"
PECHAY = ROOT / "ml" / "data" / "raw" / "pechay"
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png"}

HF_REPO = "notnova/Rice_Leaf_Dataset"
HF_TREE = (
    "https://huggingface.co/api/datasets/"
    f"{HF_REPO}/tree/main/Dataset_clean_6class/train/{{folder}}"
)
HF_FILE = (
    f"https://huggingface.co/datasets/{HF_REPO}/resolve/main/{{path}}"
)

RICE_FOLDERS = {
    "rice_blast": "blast",
    "rice_brown_spot": "brown_spot",
    "rice_bacterial_leaf_blight": "bacterial_blight",
    "rice_healthy": "healthy",
}

GITHUB_REPO = "spMohanty/PlantVillage-Dataset"
GITHUB_FOLDERS = {
    "corn_northern_leaf_blight": "Corn_(maize)___Northern_Leaf_Blight",
    "corn_common_rust": "Corn_(maize)___Common_rust_",
    "corn_gray_leaf_spot": "Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot",
    "corn_healthy": "Corn_(maize)___healthy",
    "tomato_early_blight": "Tomato___Early_blight",
    "tomato_late_blight": "Tomato___Late_blight",
    "tomato_healthy": "Tomato___healthy",
}

PECHAY_FOLDERS = {
    "pechay_healthy": "healthy",
    "pechay_symptomatic": "symptomatic",
}

USER_AGENT = "smart-crops-bootstrap/1.0"


def get_json(url: str):
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.loads(response.read().decode("utf-8"))


def download(url: str, destination: Path, attempts: int = 3) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(1, attempts + 1):
        try:
            request = urllib.request.Request(
                url, headers={"User-Agent": USER_AGENT}
            )
            with urllib.request.urlopen(request, timeout=120) as response:
                destination.write_bytes(response.read())
            if destination.stat().st_size > 0:
                return
        except Exception as error:  # noqa: BLE001 - retry any transport error
            if attempt == attempts:
                raise
            print(f"  retry {attempt}/{attempts}: {destination.name} ({error})")


def rice_urls(folder: str, limit: int, seed: int) -> list[tuple[str, str]]:
    entries = get_json(HF_TREE.format(folder=urllib.parse.quote(folder)))
    files = [
        entry["path"]
        for entry in entries
        if entry.get("type") == "file"
        and Path(entry["path"]).suffix.lower() in IMAGE_SUFFIXES
    ]
    random.Random(seed).shuffle(files)
    return [(HF_FILE.format(path=path), Path(path).name) for path in files[:limit]]


def github_urls(folder: str, limit: int, seed: int) -> list[tuple[str, str]]:
    api = (
        "https://api.github.com/repos/"
        f"{GITHUB_REPO}/contents/raw/color/{urllib.parse.quote(folder)}"
    )
    entries = get_json(api)
    files = [
        entry
        for entry in entries
        if entry.get("type") == "file"
        and Path(entry["name"]).suffix.lower() in IMAGE_SUFFIXES
    ]
    random.Random(seed).shuffle(files)
    return [(entry["download_url"], entry["name"]) for entry in files[:limit]]


def already_downloaded(class_id: str, per_class: int) -> bool:
    folder = PREPARED / class_id
    if not folder.is_dir():
        return False
    count = sum(
        1
        for path in folder.iterdir()
        if path.suffix.lower() in IMAGE_SUFFIXES
    )
    return count >= per_class


def fetch_class(
    class_id: str,
    pairs: list[tuple[str, str]],
    workers: int,
) -> None:
    if already_downloaded(class_id, len(pairs)):
        print(f"skip {class_id} (already prepared)")
        return
    folder = PREPARED / class_id
    folder.mkdir(parents=True, exist_ok=True)
    print(f"download {class_id}: {len(pairs)} files")

    def fetch(pair: tuple[str, str]) -> None:
        url, name = pair
        download(url, folder / name)

    with ThreadPoolExecutor(max_workers=workers) as pool:
        list(pool.map(fetch, pairs))


def copy_pechay(per_class: int) -> None:
    for class_id, folder_name in PECHAY_FOLDERS.items():
        source = PECHAY / folder_name
        if not source.is_dir():
            print(f"skip {class_id} (no manual export at {source})")
            continue
        images = sorted(
            path
            for path in source.iterdir()
            if path.suffix.lower() in IMAGE_SUFFIXES
        )[:per_class]
        target = PREPARED / class_id
        target.mkdir(parents=True, exist_ok=True)
        for image in images:
            shutil.copy2(image, target / image.name)
        print(f"copied {len(images)} pechay images into {class_id}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--per-class", type=int, default=60)
    parser.add_argument("--workers", type=int, default=12)
    parser.add_argument("--seed", type=int, default=7)
    args = parser.parse_args()

    PREPARED.mkdir(parents=True, exist_ok=True)
    known = {entry["id"] for entry in MANIFEST["classes"]}

    for index, (class_id, folder) in enumerate(RICE_FOLDERS.items()):
        if class_id not in known:
            continue
        fetch_class(
            class_id,
            rice_urls(folder, args.per_class, args.seed + index),
            args.workers,
        )

    for index, (class_id, folder) in enumerate(GITHUB_FOLDERS.items()):
        if class_id not in known:
            continue
        fetch_class(
            class_id,
            github_urls(folder, args.per_class, args.seed + 100 + index),
            args.workers,
        )

    copy_pechay(args.per_class)

    counts = {
        class_id: sum(
            1
            for path in (PREPARED / class_id).iterdir()
            if path.suffix.lower() in IMAGE_SUFFIXES
        )
        for class_id in sorted(known)
        if (PREPARED / class_id).is_dir()
    }
    (PREPARED / "counts.json").write_text(
        json.dumps(counts, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(counts, indent=2))


if __name__ == "__main__":
    main()
