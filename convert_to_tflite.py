"""
Coconut Disease CNN → TFLite Converter
======================================
Converts coconut_custom_cnn.keras to coconut_model.tflite
and generates labels.txt for use in the Flutter app.

Run: python convert_to_tflite.py
"""

import os
os.environ['WRAPT_DISABLE_EXTENSIONS'] = 'true'

import numpy as np
import shutil

# ─── Step 1: Load the Keras model ───────────────────────────────────────────
print("Loading Keras model...")
try:
    import tensorflow as tf
    from tensorflow.keras.applications.mobilenet_v2 import preprocess_input
    model = tf.keras.models.load_model("mobilenetv2.keras", custom_objects={'preprocess_input': preprocess_input}, safe_mode=False)
    print("[OK] Model loaded successfully")
    print(f"   Input shape : {model.input_shape}")
    print(f"   Output shape: {model.output_shape}")
    print(f"   Parameters  : {model.count_params():,}")
except ModuleNotFoundError:
    print("[FAIL] TensorFlow is not installed in this Python environment.")
    print("Install with (recommended): pip install tensorflow pillow numpy")
    print("If you use Conda: conda create -n tf python=3.10 && conda activate tf && pip install tensorflow pillow numpy")
    raise
except Exception as e:
    print(f"[FAIL] Failed to load model: {e}")
    raise

# ─── Step 2: Convert to TFLite ──────────────────────────────────────────────
print("\nConverting to TFLite...")

saved_model_dir = "temp_saved_model"
if os.path.exists(saved_model_dir):
    shutil.rmtree(saved_model_dir)

try:
    print("Exporting model to SavedModel...")
    model.export(saved_model_dir)
    print("Converting SavedModel to TFLite...")
    converter = tf.lite.TFLiteConverter.from_saved_model(saved_model_dir)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    tflite_model = converter.convert()
    print(f"[OK] Conversion successful -- model size: {len(tflite_model) / 1024 / 1024:.2f} MB")
    
    # Clean up temp SavedModel directory
    shutil.rmtree(saved_model_dir)
except Exception as e:
    print(f"[FAIL] Conversion failed: {e}")
    if os.path.exists(saved_model_dir):
        shutil.rmtree(saved_model_dir)
    raise

# ─── Step 3: Save .tflite file ──────────────────────────────────────────────
output_path = "coconut_model.tflite"
with open(output_path, "wb") as f:
    f.write(tflite_model)
print(f"[OK] Saved: {output_path}")

# ─── Step 4: Generate labels.txt ────────────────────────────────────────────
labels = [
    "Black Veevil",
    "Caterpillar",
    "Good Leaves",
    "Others",
    "Red Veevil",
    "White Fly",
]

# If your model outputs more/fewer classes, edit the list above to match.
with open("labels.txt", "w") as f:
    for label in labels:
        f.write(label + "\n")
print(f"[OK] Saved: labels.txt  ({len(labels)} classes)")

# ─── Step 5: Verify the TFLite model ────────────────────────────────────────
print("\nVerifying TFLite model...")
interpreter = tf.lite.Interpreter(model_path=output_path)
interpreter.allocate_tensors()

input_details  = interpreter.get_input_details()
output_details = interpreter.get_output_details()

print(f"   TFLite input shape : {input_details[0]['shape']}")
print(f"   TFLite output shape: {output_details[0]['shape']}")

# Quick smoke test with a random image
input_shape = input_details[0]['shape']   # e.g. [1, 224, 224, 3]
dummy_input = np.random.rand(*input_shape).astype(np.float32)
interpreter.set_tensor(input_details[0]['index'], dummy_input)
interpreter.invoke()
output = interpreter.get_tensor(output_details[0]['index'])
predicted_idx = np.argmax(output[0])
print(f"   Smoke test output  : {output[0]}")
print(f"   Predicted class    : {labels[predicted_idx]} (idx {predicted_idx})")

print("\n[DONE] Done! Copy these files to your Flutter project:")
print(f"   assets/models/coconut_model.tflite")
print(f"   assets/models/labels.txt")
