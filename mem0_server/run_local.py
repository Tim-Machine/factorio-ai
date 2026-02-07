#!/usr/bin/env python3
"""
Run the Mem0 REST server locally (no Docker).

Prerequisites:
  - Python 3.10+
  - pip install -r requirements.txt
  - Ollama running locally with nomic-embed-text: ollama pull nomic-embed-text
  - Qdrant on localhost:6333 (or start via docker compose up qdrant)
  - XAI_API_KEY in environment or in .env (e.g. agent_server/.env)

Usage:
  cd mem0_server
  pip install -r requirements.txt
  python run_local.py

Then open http://127.0.0.1:8000/docs
"""

import os
import sys

# Use local config (localhost for Ollama and Qdrant)
script_dir = os.path.dirname(os.path.abspath(__file__))
repo_root = os.path.dirname(script_dir)
local_config = os.path.join(repo_root, "mem0-config.local.yaml")
if os.path.exists(local_config):
    os.environ["MEM0_CONFIG_PATH"] = local_config
else:
    # Fallback to Docker-style config if local not found
    default_config = os.path.join(repo_root, "mem0-config.yaml")
    if os.path.exists(default_config):
        os.environ["MEM0_CONFIG_PATH"] = default_config
    print("Warning: No mem0-config.local.yaml or mem0-config.yaml found.", file=sys.stderr)

# Load .env from agent_server so XAI_API_KEY is set
env_path = os.path.join(repo_root, "agent_server", ".env")
if os.path.exists(env_path):
    from dotenv import load_dotenv
    load_dotenv(env_path)

import uvicorn

if __name__ == "__main__":
    print("Using config:", os.environ.get("MEM0_CONFIG_PATH", "(default)"))
    print("Mem0 API: http://127.0.0.1:8000  Docs: http://127.0.0.1:8000/docs")
    uvicorn.run(
        "main:app",
        app_dir=script_dir,
        host="127.0.0.1",
        port=8000,
        reload=True,
    )
