#!/bin/bash

### Download Enroot images ###
if [ -f "ollama.sqsh" ]; then
    echo "Ollama image already exists, skipping download."
else
    echo "Downloading Ollama image..."
    enroot import -o ollama.sqsh docker://ollama/ollama:latest
fi

if [ -f "tf_serving.sqsh" ]; then
    echo "TensorFlow Serving image already exists, skipping download."
else
    echo "Downloading TensorFlow Serving image..."
    enroot import -o tf_serving.sqsh docker://tensorflow/serving:latest-gpu
fi

### Create folders ###
mkdir -p ./data/ollama_models
mkdir -p ./models

