"""
Download non-leaf images from Bing for model retraining.
This script downloads various non-leaf object images to create a 6th class
for the coconut disease classifier model.

Usage:
    python download_non_leaf_images.py

Requirements:
    pip install bing-image-downloader
"""

import os
from pathlib import Path

try:
    from bing_image_downloader import downloader
except ImportError:
    print("ERROR: bing-image-downloader not installed.")
    print("Install it with: pip install bing-image-downloader")
    exit(1)


def download_non_leaf_dataset():
    """Download non-leaf images organized by category."""
    
    # Create output directory
    output_dir = Path(__file__).parent / "non_leaf_images"
    output_dir.mkdir(exist_ok=True)
    
    print(f"📁 Downloading to: {output_dir}\n")
    
    # Categories of non-leaf objects
    categories = {
        "floor_tiles": 500,
        "books": 400,
        "dustbin": 300,
        "concrete": 300,
        "brick_wall": 300,
        "plastic_bags": 300,
        "wood_texture": 300,
        "metal_surface": 300,
        "fabric_texture": 300,
        "random_objects": 500,
    }
    
    total_images = sum(categories.values())
    print(f"🎯 Total target: {total_images} images across {len(categories)} categories\n")
    
    for idx, (category, limit) in enumerate(categories.items(), 1):
        print(f"[{idx}/{len(categories)}] Downloading {category} ({limit} images)...")
        
        try:
            downloader.download(
                query=category.replace("_", " "),
                limit=limit,
                output_dir=str(output_dir),
                adult_filter_off=True,
                force_replace=False,
                timeout=15,
                verbose=False,
            )
            print(f"✅ {category}: Done\n")
        except Exception as e:
            print(f"⚠️  {category}: Failed - {str(e)}\n")
            continue
    
    # Count downloaded images
    total_downloaded = len(list(output_dir.rglob("*.jpg"))) + len(list(output_dir.rglob("*.png")))
    print(f"\n{'='*50}")
    print(f"✨ Download complete!")
    print(f"📊 Total images downloaded: {total_downloaded}")
    print(f"📁 Location: {output_dir}\n")
    print("Next steps:")
    print("1. Review and clean up duplicate/irrelevant images")
    print("2. Move cleaned images to model training directory")
    print("3. Retrain model with 6 classes (5 diseases + 'not_a_coconut_leaf')")
    print(f"{'='*50}\n")


if __name__ == "__main__":
    download_non_leaf_dataset()
