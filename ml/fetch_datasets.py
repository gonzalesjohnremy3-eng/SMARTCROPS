"""Prepare class-balanced training images for the bootstrap or full model.

Sources:
  * Bootstrap rice: huggingface.co/datasets/notnova/Rice_Leaf_Dataset (MIT)
  * Full rice: Zenodo records 15817084 and 17175416 (CC BY 4.0) plus HF rice
    images (MIT) so blast/healthy are not tied to one camera/source. A
    source-held-out HF slice goes to ml/data/external for honest evaluation.
  * Corn/tomato: github.com/spMohanty/PlantVillage-Dataset (CC BY-SA 3.0)
  * Pechay: manual export in ml/data/raw/pechay/{healthy,symptomatic}

Use --source full in Colab, where the Zenodo zips download quickly. Pass
--remote-zenodo to extract selected images directly from Zenodo with HTTP
ranges when the zips are not downloaded locally (slow outside Colab).
"""
import argparse
import json
import random
import shutil
import urllib.parse
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = json.loads((ROOT / "ml" / "manifest.json").read_text(encoding="utf-8"))
PREPARED = ROOT / "ml" / "data" / "prepared"
RAW = ROOT / "ml" / "data" / "raw"
PECHAY = RAW / "pechay"
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png"}

HF_REPO = "notnova/Rice_Leaf_Dataset"
HF_TREE = (
    "https://huggingface.co/api/datasets/"
    f"{HF_REPO}/tree/main/Dataset_clean_6class/train/{{folder}}"
)
HF_FILE = f"https://huggingface.co/datasets/{HF_REPO}/resolve/main/{{path}}"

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

ZENODO_FILES = {
    "rice_disease": (
        "rice_15817084.zip",
        "https://zenodo.org/api/records/15817084/files/"
        "Rice%20Leaf%20Disease%20Dataset.zip/content",
    ),
    "rice_healthy": (
        "rice_healthy.zip",
        "https://zenodo.org/api/records/17175416/files/"
        "ORYSA_healthy%20leaves.zip/content",
    ),
    "rice_tungro": (
        "rice_tungro.zip",
        "https://zenodo.org/api/records/17175416/files/"
        "ORYSA_RTBV00_Tungro%20virus%20disease.zip/content",
    ),
}

ZENODO_CLASSES = {
    "rice_blast": ("rice_disease", ("leaf blast",)),
    "rice_brown_spot": ("rice_disease", ("brown spot",)),
    "rice_bacterial_leaf_blight": (
        "rice_disease",
        ("bacterial leaf blight",),
    ),
    "rice_healthy": ("rice_healthy", ()),
    "rice_tungro": ("rice_tungro", ()),
}

PECHAY_FOLDERS = {
    "pechay_healthy": "healthy",
    "pechay_symptomatic": "symptomatic",
}

USER_AGENT = "smart-crops-dataset/1.0"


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


def already_downloaded(class_id: str, limit: int) -> bool:
    folder = PREPARED / class_id
    if not folder.is_dir():
        return False
    count = sum(
        1 for path in folder.iterdir() if path.suffix.lower() in IMAGE_SUFFIXES
    )
    return count >= limit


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


def fetch_pairs(
    folder: Path,
    pairs: list[tuple[str, str]],
    workers: int,
    label: str,
) -> None:
    """Download files into [folder], leaving files that already exist."""
    folder.mkdir(parents=True, exist_ok=True)
    missing = [
        pair for pair in pairs if not (folder / pair[1]).is_file()
    ]
    if not missing:
        print(f"skip {label} (already downloaded)")
        return
    print(f"download {label}: {len(missing)} files")

    def fetch(pair: tuple[str, str]) -> None:
        url, name = pair
        download(url, folder / name)

    with ThreadPoolExecutor(max_workers=workers) as pool:
        list(pool.map(fetch, missing))


def mix_hf_rice(
    class_id: str,
    folder: str,
    train_limit: int,
    holdout_limit: int,
    seed: int,
    workers: int,
    external_dir: Path,
) -> None:
    """Add a second rice source and keep a source-held-out eval slice.

    Training and evaluation images come from the same Hugging Face dataset but
    never overlap, so the eval still measures a source the model has not seen
    (the Zenodo rice images are a third source).
    """
    paths = [
        entry["path"]
        for entry in get_json(HF_TREE.format(folder=urllib.parse.quote(folder)))
        if entry.get("type") == "file"
        and Path(entry["path"]).suffix.lower() in IMAGE_SUFFIXES
    ]
    random.Random(seed).shuffle(paths)
    holdout = paths[:holdout_limit]
    training = paths[holdout_limit : holdout_limit + train_limit]

    if holdout:
        fetch_pairs(
            external_dir / class_id,
            [(HF_FILE.format(path=path), f"hf_{Path(path).name}") for path in holdout],
            workers,
            f"external {class_id}",
        )
    if training:
        fetch_pairs(
            PREPARED / class_id,
            [(HF_FILE.format(path=path), f"hf_{Path(path).name}") for path in training],
            workers,
            f"hf {class_id}",
        )


def fetch_zenodo_class(
    class_id: str,
    limit: int,
    seed: int,
    remote: bool,
) -> None:
    """Extract capped images from one Zenodo zip or directly via HTTP ranges."""
    key, keywords = ZENODO_CLASSES[class_id]
    archive_name, url = ZENODO_FILES[key]
    path = RAW / archive_name
    if not remote and not path.is_file():
        print(
            f"skip {class_id} (missing {path}; download it in Colab "
            "or pass --remote-zenodo)"
        )
        return
    if already_downloaded(class_id, limit):
        print(f"skip {class_id} (already prepared)")
        return

    if remote:
        from remotezip import RemoteZip

        archive = RemoteZip(url)
    else:
        archive = zipfile.ZipFile(path)

    folder = PREPARED / class_id
    folder.mkdir(parents=True, exist_ok=True)
    with archive:
        names = []
        for name in archive.namelist():
            if Path(name).suffix.lower() not in IMAGE_SUFFIXES:
                continue
            parent = str(Path(name).parent).lower()
            if keywords and not any(word in parent for word in keywords):
                continue
            names.append(name)
        random.Random(seed).shuffle(names)
        selected = names[:limit]
        print(f"extract {class_id}: {len(selected)} of {len(names)} images")
        for index, name in enumerate(selected):
            target = folder / f"{index:05d}_{Path(name).name}"
            target.write_bytes(archive.read(name))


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
    parser.add_argument("--source", choices=["bootstrap", "full"], default="bootstrap")
    parser.add_argument("--per-class", type=int, default=60)
    parser.add_argument("--workers", type=int, default=12)
    parser.add_argument("--seed", type=int, default=7)
    parser.add_argument("--remote-zenodo", action="store_true")
    parser.add_argument("--out", type=Path)
    parser.add_argument(
        "--mix-rice",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="add Hugging Face rice images to full-mode rice classes",
    )
    parser.add_argument("--hf-per-class", type=int, default=300)
    parser.add_argument("--external-dir", type=Path)
    parser.add_argument("--external-per-class", type=int, default=40)
    args = parser.parse_args()

    global PREPARED
    if args.out is not None:
        PREPARED = args.out.resolve()
    PREPARED.mkdir(parents=True, exist_ok=True)
    external_dir = (
        args.external_dir.resolve()
        if args.external_dir is not None
        else PREPARED.parent / "external"
    )
    known = {entry["id"] for entry in MANIFEST["classes"]}

    if args.source == "full":
        for index, class_id in enumerate(ZENODO_CLASSES):
            if class_id in known:
                fetch_zenodo_class(
                    class_id,
                    args.per_class,
                    args.seed + index,
                    args.remote_zenodo,
                )
        if args.mix_rice:
            for index, (class_id, folder) in enumerate(RICE_FOLDERS.items()):
                if class_id not in known:
                    continue
                mix_hf_rice(
                    class_id,
                    folder,
                    args.hf_per_class,
                    args.external_per_class,
                    args.seed + 200 + index,
                    args.workers,
                    external_dir,
                )
    else:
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
