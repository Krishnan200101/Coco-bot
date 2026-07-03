# Dataset Preparation for Model Retraining

This folder contains scripts and instructions for downloading non-leaf images and retraining the coconut disease classifier with a 6th class for non-coconut images.

## Quick Start

### Step 1: Install Requirements
```bash
pip install bing-image-downloader
```

### Step 2: Download Non-Leaf Images
```bash
python download_non_leaf_images.py
```

This will download ~4,500 images of non-leaf objects across 10 categories:
- Floor tiles
- Books
- Dustbins
- Concrete surfaces
- Brick walls
- Plastic bags
- Wood textures
- Metal surfaces
- Fabric textures
- Random household objects

**Estimated time:** 30-60 minutes (depends on internet speed)

### Step 3: Clean the Dataset (Optional but Recommended)
1. Open the `non_leaf_images` folder
2. Manually review and delete obviously:
   - Corrupted images
   - Duplicate images
   - Irrelevant images
3. Target: Keep ~3,000-4,000 cleaned images

### Step 4: Prepare for Model Retraining
Once you have the non-leaf images, you'll need to:

1. **Create training structure:**
   ```
   training_data/
   ├── class_0_disease1/
   ├── class_1_disease2/
   ├── class_2_disease3/
   ├── class_3_disease4/
   ├── class_4_disease5/
   └── class_5_not_a_coconut_leaf/  ← New class
   ```

2. **Move cleaned non-leaf images to** `class_5_not_a_coconut_leaf/`

3. **Run retraining script** (when ready - we'll create this)

## Model Update Summary

Current model: **5 classes**
- Healthy
- Leaf Scorch
- Brown Spot
- Cercospora Leaf Spot
- Ganoderma

New model: **6 classes** (add)
- Not A Coconut Leaf ← New

This ensures the model can confidently reject non-leaf images instead of misclassifying them.

## Troubleshooting

### Downloads are slow
- Try smaller `limit` values in the script (500 → 300)
- Or download in batches

### "bing-image-downloader not found" error
```bash
pip install --upgrade bing-image-downloader
```

### Some images fail to download
This is normal. The script will skip failed downloads and continue. The total will be slightly less than target.

### Want to add more categories?
Edit `categories` dict in `download_non_leaf_images.py` and add more entries.

## Next Steps

1. ✅ Run the download script
2. ⏳ Clean the dataset (manual review)
3. 📦 Organize into training structure
4. 🔄 Retrain model (we'll create retraining script)
5. 📱 Deploy updated model to app

---
For questions, check the main README.md in the project root.
