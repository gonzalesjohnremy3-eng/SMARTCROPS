# Scan model v0-bootstrap (bootstrap)

Trained 2026-11-29T14:36:01.180005+00:00 from 528 images (11 classes); tested on 132.

> The bootstrap model is an integration artifact, not a shipping model.
> Rice tungro, pechay, and the full Zenodo/PlantVillage sets are absent.

- Test accuracy: **0.879**
- Model size: **5.78 MB**
- TFLite check: argmax 8/8, max abs diff 0.007541
- TFLite input [np.int32(1), np.int32(224), np.int32(224), np.int32(3)] → output [np.int32(1), np.int32(11)]

| class | support | precision | recall | f1 |
| --- | ---: | ---: | ---: | ---: |
| `rice_blast` | 12 | 0.77 | 0.83 | 0.80 |
| `rice_brown_spot` | 12 | 0.71 | 0.83 | 0.77 |
| `rice_bacterial_leaf_blight` | 12 | 1.00 | 0.75 | 0.86 |
| `rice_healthy` | 12 | 1.00 | 1.00 | 1.00 |
| `corn_northern_leaf_blight` | 12 | 0.80 | 1.00 | 0.89 |
| `corn_common_rust` | 12 | 1.00 | 0.83 | 0.91 |
| `corn_gray_leaf_spot` | 12 | 0.82 | 0.75 | 0.78 |
| `corn_healthy` | 12 | 1.00 | 1.00 | 1.00 |
| `tomato_early_blight` | 12 | 0.85 | 0.92 | 0.88 |
| `tomato_late_blight` | 12 | 1.00 | 0.75 | 0.86 |
| `tomato_healthy` | 12 | 0.86 | 1.00 | 0.92 |

Confusion matrix (rows = truth, columns = prediction):

```
     rice rice rice rice corn corn corn corn toma toma toma
rice   10    2    0    0    0    0    0    0    0    0    0
rice    2   10    0    0    0    0    0    0    0    0    0
rice    1    2    9    0    0    0    0    0    0    0    0
rice    0    0    0   12    0    0    0    0    0    0    0
corn    0    0    0    0   12    0    0    0    0    0    0
corn    0    0    0    0    0   10    2    0    0    0    0
corn    0    0    0    0    3    0    9    0    0    0    0
corn    0    0    0    0    0    0    0   12    0    0    0
toma    0    0    0    0    0    0    0    0   11    0    1
toma    0    0    0    0    0    0    0    0    2    9    1
toma    0    0    0    0    0    0    0    0    0    0   12
```
