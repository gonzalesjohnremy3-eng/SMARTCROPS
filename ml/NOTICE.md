# Dataset and model attribution

The bootstrap and full models are trained on third-party data. Keep this file with the model assets.

## PlantVillage (corn and tomato)

- Dataset: PlantVillage, Mohanty et al., 2016.
- License: CC BY-SA 3.0.
- Bootstrap source: `spMohanty/PlantVillage-Dataset`, `raw/color/` folder. The mirror has no LICENSE file; attribution follows the original dataset.
- Full source: TensorFlow Datasets `plant_village`.
- Classes used: Northern Corn Leaf Blight, Common Rust, Gray Leaf Spot, healthy corn, Tomato Early Blight, Tomato Late Blight, healthy tomato.
- Assumption: a "Corn Leaf Blight" label in an alternative corn source is mapped to Northern Corn Leaf Blight.

## Rice leaf images

- Bootstrap source: `notnova/Rice_Leaf_Dataset` on Hugging Face, MIT license. Classes used: bacterial_blight, blast, brown_spot, healthy.
- Full source: Zenodo record 15817084, "Rice Leaf Disease", CC BY 4.0.
- Full source: Zenodo record 17175416, "Image dataset of healthy and pathogen-affected rice leaves with suggested control measures", CC BY 4.0. Used for healthy leaves and tungro.

## Pechay

- Planned source: a Roboflow pechay export or a manual export supplied by the project, placed in `ml/data/raw/pechay/`.
- Pechay is trained as healthy vs symptomatic only. It never names a pechay disease. Confirm the export's licence before including it in a release.

## Pretrained weights

- MobileNetV3-Large ImageNet weights from Keras, Apache 2.0. The bundled bootstrap model is a derivative of these weights and of the CC BY-SA 3.0 PlantVillage images; share-alike obligations apply to the model artifact.
