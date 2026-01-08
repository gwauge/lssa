# ML Ops assignment in LSSA lecture

## Setup
To showcase a simple ML Ops pipeline, I serve two separate models via docker. The models are:
- A simple LLM model served via `ollama`. I use the `llama3.2:1B` model for this purpose.
- A simple image classification model served via `tf_serving`. I use a pre-trained `MobileNetV2` model for this purpose.

Both models are containerized using Docker and can be run locally but they require a GPU in this setup.

## Running the models
To run the models, we need to start the respective docker containers.
```bash
docker compose up -d
```

### LLM model via Ollama
Ollama requires downloading the model first. You can do this by running:
```bash
docker exec -it mlops_llm_engine ollama pull llama3.2:1B
```

Once the model is downloaded, you can send requests to the LLM model using curl:
```bash
curl http://localhost:11434/api/generate -d '{
  "model": "llama3.2",
  "prompt": "What does a cat say?",
  "stream": false
}'
```
Alternatively use the `predict.py` script as a simple LLM chat client:
```bash
uv run predict.py
```

### Image Classification model via TensorFlow Serving
`tf_serving` expects a certain directory structure for the model. The `download-classifier.py` script
downloads the pre-trained `MobileNetV2` model and saves it in the required format.
This directory is mounted into the docker container.

To classify an image, you can use the `classify.py` script:
```bash
uv run classify.py images/dog.jpg
```
