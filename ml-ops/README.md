# ML Ops assignment in LSSA lecture

## Setup
To showcase a simple ML Ops pipeline, I serve two separate models via docker. The models are:
- A simple LLM model served via `ollama`. I use the `llama3.2:1B` model for this purpose.
- A simple image classification model served via `tf_serving`. I use a pre-trained `MobileNetV2` model for this purpose.

Both models are containerized using Docker and can be run locally but they require a GPU in this setup.

## Deployment

### Prerequisites
`tf_serving` expects a certain directory structure for the model. The `download-classifier.py` script
downloads the pre-trained `MobileNetV2` model and saves it in the required format. Run it first:
```bash
uv run download-classifier.py
```

### docker
To run the models using docker compose, run:
```bash
docker compose up -d
```

### slurm/enroot

To download enroot images and create the necessary folders, run [`slurm_setup.sh`](slurm_setup.sh).

Next, enter an interactive slurm session with GPU support:
```bash
srun --gpus=1 --cpus-per-task=4 --mem=16G --time=02:00:00 --pty --account=YOUR_ACCOUNT --partition=gpu-interactive bash -i
```
Replace `YOUR_ACCOUNT` with your actual account name.

When running the containers **for the first time**, you need to create them using:
```bash
enroot create --name ollama_interactive ollama.sqsh
enroot create --name tf_interactive tf_serving.sqsh
```

When you are done, exit the slurm session using:
```bash
exit
```
This will automatically stop the running containers.

#### LLM model via Ollama
To run the LLM model using enroot, execute:
```bash
enroot start \
    --rw \
    --mount $(pwd)/data/ollama_models:/root/.ollama \
    --env OLLAMA_HOST=0.0.0.0:11434 \
    ollama_interactive \
    serve &
```


#### Image Classification model via TensorFlow Serving
To run the image classification model using enroot, execute:
```bash
enroot start \
    --rw \
    --mount $(pwd)/models:/models \
    --env MODEL_NAME=classifier \
    --env TF_FORCE_GPU_ALLOW_GROWTH=true \
    --env NVIDIA_DRIVER_CAPABILITIES=all \
    --env NVIDIA_VISIBLE_DEVICES=all \
    tf_interactive \
    tensorflow_model_server \
    --port=8500 \
    --rest_api_port=8501 \
    --model_name=classifier \
    --model_base_path=/models/classifier &
```

## Usage
### LLM model via Ollama
Ollama requires downloading the model first. You can do this by running:
```bash
docker exec -it mlops_llm_engine ollama pull llama3.2:1B
```
or if using enroot:
```bash
enroot start \
    --rw \
    --mount $(pwd)/data/ollama_models:/root/.ollama \
    --env OLLAMA_HOST=0.0.0.0:11434 \
    ollama_interactive \
    pull llama3.2:1B
```

Alternatively, you can download a model via the API as well:
```bash
curl http://localhost:11434/api/models/pull -d '{
  "model": "llama3.2:1B"
}'
```

Once the model is downloaded, you can send requests to the LLM model using curl:
```bash
curl http://localhost:11434/api/generate -d '{
  "model": "llama3.2",
  "prompt": "What does a cat say?",
  "stream": false
}'
```
Alternatively use the `chat.py` script as a simple LLM chat client:
```bash
uv run chat.py
```

### Image Classification model via TensorFlow Serving
To classify an image, you can use the `classify.py` script:
```bash
uv run classify.py images/dog.jpg
```
