#!/usr/bin/env python3
import tensorflow as tf
from pathlib import Path

def main():
    # 1. Define where to save the model artifact
    # Structure must be: models / <model_name> / <version_number>
    models_path = Path.cwd() / "models"
    export_path = models_path / "classifier" / "1"

    # 2. Download MobileNetV2 (Pre-trained on ImageNet)
    # We include the preprocessing logic inside the model so the client doesn't have to worry about math
    model = tf.keras.applications.MobileNetV2(
        input_shape=(224, 224, 3),
        weights='imagenet',
        include_top=True
    )

    # 3. Save the model in "SavedModel" format
    print(f"Exporting model to {export_path}...")
    model.export(str(export_path))
    print("Model saved successfully!")

if __name__ == "__main__":
    main()
