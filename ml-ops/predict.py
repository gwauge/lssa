#!/usr/bin/env python3

import argparse
import json
import sys
from typing import Dict, Generator, List
import requests

OLLAMA_URL = "http://localhost:11434/api/chat"
DEFAULT_SYSTEM_PROMPT = "You are a concise and helpful assistant."
DEFAULT_MODEL_NAME = "llama3.2:1B"


def send_chat(messages: List[Dict[str, str]], model: str) -> str:
    payload = {
        "model": model,
        "messages": messages,
        "stream": False,
    }
    response = requests.post(OLLAMA_URL, json=payload, timeout=120)
    response.raise_for_status()
    data = response.json()
    if "message" not in data or "content" not in data["message"]:
        raise ValueError("Unexpected response format from Ollama.")
    return data["message"]["content"]


def stream_chat(messages: List[Dict[str, str]], model: str) -> Generator[str, None, None]:
    payload = {
        "model": model,
        "messages": messages,
        "stream": True,
    }
    with requests.post(OLLAMA_URL, json=payload, stream=True, timeout=120) as response:
        response.raise_for_status()
        for line in response.iter_lines(decode_unicode=True):
            if not line:
                continue
            event = json.loads(line)
            if event.get("error"):
                raise RuntimeError(event["error"])
            chunk = event.get("message", {}).get("content")
            if chunk:
                yield chunk
            if event.get("done"):
                break


def main() -> None:
    parser = argparse.ArgumentParser(description="Simple Ollama chat client.")
    parser.add_argument(
        "--system-prompt",
        default=DEFAULT_SYSTEM_PROMPT,
        help="Override the default system prompt.",
    )
    parser.add_argument(
        "--model",
        default=DEFAULT_MODEL_NAME,
        help="Name of the locally available Ollama model to use.",
    )
    parser.add_argument(
        "--no-stream",
        action="store_true",
        help="Disable streaming output and wait for full responses.",
    )
    args = parser.parse_args()

    messages: List[Dict[str, str]] = [{"role": "system", "content": args.system_prompt}]

    print("Type your message and press Enter. Ctrl+C or Ctrl+D to exit.")
    while True:
        try:
            user_input = input("You: ").strip()
        except (KeyboardInterrupt, EOFError):
            print("\nBye.")
            break

        if not user_input:
            continue

        messages.append({"role": "user", "content": user_input})
        try:
            if args.no_stream:
                reply = send_chat(messages, args.model)
                print(f"Bot: {reply}")
            else:
                print("Bot: ", end="", flush=True)
                reply_parts: List[str] = []
                for chunk in stream_chat(messages, args.model):
                    reply_parts.append(chunk)
                    print(chunk, end="", flush=True)
                print()
                reply = "".join(reply_parts)
        except Exception as exc:
            print(f"Error contacting Ollama: {exc}", file=sys.stderr)
            messages.pop()  # remove the last user message on failure
            continue

        messages.append({"role": "assistant", "content": reply})


if __name__ == "__main__":
    main()
