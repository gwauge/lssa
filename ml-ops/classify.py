import requests
import numpy as np
import tensorflow as tf
from tensorflow.keras.preprocessing import image
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input, decode_predictions
from pathlib import Path
import argparse

IMAGE_DIRECTORY = Path.cwd() / "images"
INFERENCE_URL = 'http://localhost:8501/v1/models/classifier:predict'

def classify_image(image_path: Path):
    # load local image
    img = image.load_img(image_path, target_size=(224, 224))

    # preprocess the image (Convert to Array & Batch)
    img_array = image.img_to_array(img)
    img_batch = np.expand_dims(img_array, axis=0)  # Make it (1, 224, 224, 3)
    img_preprocessed = preprocess_input(img_batch) # Normalize colors

    # create the JSON Payload
    # TensorFlow Serving expects a JSON object with an "instances" key
    payload = {
        "instances": img_preprocessed.tolist()
    }

    # send request to container
    try:
        response = requests.post(INFERENCE_URL, json=payload)
        response.raise_for_status() # Check for errors

        # decode response
        predictions = response.json()['predictions']
        # Convert raw probabilities back to labels (e.g., "0.98" -> "Egyptian Cat")
        decoded = decode_predictions(np.array(predictions), top=3)[0]

        print(f"--- Results for {image_path.name} ---")
        for i, (id, label, prob) in enumerate(decoded):
            print(f"\t{i+1}: {label} ({prob*100:.2f}%)")

    except Exception as e:
        print(f"Error: {e}")

def main():
    parser = argparse.ArgumentParser(description="Classify an image with the deployed model.")
    parser.add_argument("image_path", nargs="?", type=Path, default=IMAGE_DIRECTORY / "cat.webp")
    args = parser.parse_args()

    # check if path exists
    image_path = args.image_path
    if not image_path.exists():
        image_path = IMAGE_DIRECTORY / image_path
        if not image_path.exists():
            print(f"Image not found: {image_path}")
            return

    classify_image(image_path)

if __name__ == "__main__":
    main()
