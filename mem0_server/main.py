"""
Mem0 REST API Server for Factorio AI Agent.

Loads configuration from /app/config.yaml (Docker) or MEM0_CONFIG_PATH (local).
Supports Qdrant vector store, Ollama embeddings, and xAI/Grok LLM for fact extraction.
"""

import logging
import os
from typing import Any, Dict, List, Optional

import yaml
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.responses import JSONResponse, RedirectResponse
from pydantic import BaseModel, Field

# Apply xAI config fix before importing Memory: mem0's BaseLlmConfig has no xai_base_url.
# Ensure the xAI LLM config has xai_base_url so the client does not AttributeError.
def _patch_mem0_xai_config():
    try:
        import mem0.llms.xai as xai_module
        _orig_init = xai_module.XAILLM.__init__
        def _patched_init(self, config=None):
            if config is not None and not getattr(config, "xai_base_url", None):
                setattr(
                    config,
                    "xai_base_url",
                    os.getenv("XAI_API_BASE", "https://api.x.ai/v1"),
                )
            _orig_init(self, config)
        xai_module.XAILLM.__init__ = _patched_init
    except Exception as e:
        logging.warning("Could not patch mem0 xAI config: %s", e)

_patch_mem0_xai_config()

from mem0 import Memory

logging.basicConfig(level=logging.INFO, format="%(asctime)s - %(levelname)s - %(message)s")

load_dotenv()

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

CONFIG_PATH = os.environ.get("MEM0_CONFIG_PATH", "/app/config.yaml")


def load_config() -> dict:
    """Load config from YAML file, falling back to a minimal default."""
    if os.path.exists(CONFIG_PATH):
        logging.info("Loading Mem0 config from %s", CONFIG_PATH)
        with open(CONFIG_PATH) as f:
            config = yaml.safe_load(f)
        logging.info("Config loaded: providers = llm:%s, embedder:%s, vector_store:%s",
                      config.get("llm", {}).get("provider", "?"),
                      config.get("embedder", {}).get("provider", "?"),
                      config.get("vector_store", {}).get("provider", "?"))
        return config
    else:
        logging.warning("No config file at %s, using mem0 defaults", CONFIG_PATH)
        return {"version": "v1.1"}


config = load_config()
MEMORY_INSTANCE = Memory.from_config(config)

# ---------------------------------------------------------------------------
# FastAPI app
# ---------------------------------------------------------------------------

app = FastAPI(
    title="Mem0 REST API (Factorio AI)",
    description="Long-term memory for the Factorio AI Agent.",
    version="1.0.0",
)


# -- Models ------------------------------------------------------------------

class Message(BaseModel):
    role: str = Field(..., description="Role of the message (user or assistant).")
    content: str = Field(..., description="Message content.")


class MemoryCreate(BaseModel):
    messages: List[Message] = Field(..., description="List of messages to store.")
    user_id: Optional[str] = None
    agent_id: Optional[str] = None
    run_id: Optional[str] = None
    metadata: Optional[Dict[str, Any]] = None


class SearchRequest(BaseModel):
    query: str = Field(..., description="Search query.")
    user_id: Optional[str] = None
    run_id: Optional[str] = None
    agent_id: Optional[str] = None
    filters: Optional[Dict[str, Any]] = None


# -- Endpoints ---------------------------------------------------------------

@app.post("/configure", summary="Reconfigure Mem0 at runtime")
def set_config(new_config: Dict[str, Any]):
    global MEMORY_INSTANCE
    MEMORY_INSTANCE = Memory.from_config(new_config)
    return {"message": "Configuration updated"}


@app.post("/memories", summary="Create memories")
def add_memory(body: MemoryCreate):
    if not any([body.user_id, body.agent_id, body.run_id]):
        raise HTTPException(400, "At least one of user_id, agent_id, or run_id is required.")
    params = {k: v for k, v in body.model_dump().items() if v is not None and k != "messages"}
    try:
        result = MEMORY_INSTANCE.add(
            messages=[m.model_dump() for m in body.messages], **params
        )
        return JSONResponse(content=result)
    except Exception as e:
        logging.exception("Error in add_memory:")
        raise HTTPException(500, str(e))


@app.get("/memories", summary="List memories")
def get_all_memories(
    user_id: Optional[str] = None,
    run_id: Optional[str] = None,
    agent_id: Optional[str] = None,
):
    if not any([user_id, run_id, agent_id]):
        raise HTTPException(400, "At least one identifier is required.")
    params = {k: v for k, v in {"user_id": user_id, "run_id": run_id, "agent_id": agent_id}.items() if v}
    try:
        return MEMORY_INSTANCE.get_all(**params)
    except Exception as e:
        logging.exception("Error in get_all_memories:")
        raise HTTPException(500, str(e))


@app.get("/memories/{memory_id}", summary="Get a memory")
def get_memory(memory_id: str):
    try:
        return MEMORY_INSTANCE.get(memory_id)
    except Exception as e:
        logging.exception("Error in get_memory:")
        raise HTTPException(500, str(e))


@app.post("/search", summary="Search memories")
def search_memories(body: SearchRequest):
    params = {k: v for k, v in body.model_dump().items() if v is not None and k != "query"}
    try:
        return MEMORY_INSTANCE.search(query=body.query, **params)
    except Exception as e:
        logging.exception("Error in search_memories:")
        raise HTTPException(500, str(e))


@app.put("/memories/{memory_id}", summary="Update a memory")
def update_memory(memory_id: str, data: Dict[str, Any]):
    try:
        return MEMORY_INSTANCE.update(memory_id=memory_id, data=data)
    except Exception as e:
        logging.exception("Error in update_memory:")
        raise HTTPException(500, str(e))


@app.get("/memories/{memory_id}/history", summary="Memory history")
def memory_history(memory_id: str):
    try:
        return MEMORY_INSTANCE.history(memory_id=memory_id)
    except Exception as e:
        logging.exception("Error in memory_history:")
        raise HTTPException(500, str(e))


@app.delete("/memories/{memory_id}", summary="Delete a memory")
def delete_memory(memory_id: str):
    try:
        MEMORY_INSTANCE.delete(memory_id=memory_id)
        return {"message": "Memory deleted"}
    except Exception as e:
        logging.exception("Error in delete_memory:")
        raise HTTPException(500, str(e))


@app.delete("/memories", summary="Delete all memories")
def delete_all_memories(
    user_id: Optional[str] = None,
    run_id: Optional[str] = None,
    agent_id: Optional[str] = None,
):
    if not any([user_id, run_id, agent_id]):
        raise HTTPException(400, "At least one identifier is required.")
    params = {k: v for k, v in {"user_id": user_id, "run_id": run_id, "agent_id": agent_id}.items() if v}
    try:
        MEMORY_INSTANCE.delete_all(**params)
        return {"message": "All matching memories deleted"}
    except Exception as e:
        logging.exception("Error in delete_all_memories:")
        raise HTTPException(500, str(e))


@app.post("/reset", summary="Reset all memories")
def reset_memory():
    try:
        MEMORY_INSTANCE.reset()
        return {"message": "All memories reset"}
    except Exception as e:
        logging.exception("Error in reset_memory:")
        raise HTTPException(500, str(e))


@app.get("/", include_in_schema=False)
def home():
    return RedirectResponse(url="/docs")
