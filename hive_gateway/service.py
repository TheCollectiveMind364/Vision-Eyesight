"""Authenticated Hive v1 HTTP transport for isolated staging.

Node public identities and per-node bearer tokens are provisioned out-of-band
through environment variables. There are no public enrollment/admin endpoints.
Private signing keys remain with nodes and are never accepted by this service.
"""
from __future__ import annotations

import hmac
import json
import os
from typing import Any

from fastapi import FastAPI, Header, HTTPException
from pydantic import BaseModel, ConfigDict

from .protocol_v1 import HiveProtocolV1Gateway, ProtocolError
from .registry import NodeRegistry


class MessageRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    envelope: dict[str, Any]


def _build_runtime(nodes_config: list[dict[str, Any]], tokens: dict[str, str], database: str):
    if not isinstance(nodes_config, list) or not isinstance(tokens, dict):
        raise ValueError("node configuration and token map must be JSON array/object values")
    registry = NodeRegistry()
    for item in nodes_config:
        node = registry.register(
            item["node_id"], item["tenant_id"], item["capabilities"], item["public_key_b64"]
        )
        registry.approve(node.node_id)
    if set(tokens) != {item["node_id"] for item in nodes_config}:
        raise ValueError("each provisioned node must have exactly one bearer token")
    if any(not isinstance(token, str) or len(token) < 32 for token in tokens.values()):
        raise ValueError("node bearer tokens must be at least 32 characters")
    return registry, HiveProtocolV1Gateway(registry, database)


def create_app(*, nodes_config=None, node_tokens=None, database=None) -> FastAPI:
    """Create an app; production config is loaded only from environment variables."""
    if nodes_config is None:
        raw_nodes = os.getenv("HIVE_NODES_JSON", "")
        raw_tokens = os.getenv("HIVE_NODE_TOKENS_JSON", "")
        try:
            nodes_config = json.loads(raw_nodes) if raw_nodes else []
            node_tokens = json.loads(raw_tokens) if raw_tokens else {}
        except json.JSONDecodeError as exc:
            raise RuntimeError("Hive node configuration is invalid JSON") from exc
    node_tokens = node_tokens or {}
    database = database or os.getenv("HIVE_DATABASE_PATH", "/var/data/hive-staging.sqlite3")
    runtime = None
    runtime_error = None
    if nodes_config and node_tokens:
        try:
            runtime = _build_runtime(nodes_config, node_tokens, database)
        except (KeyError, TypeError, ValueError) as exc:
            runtime_error = str(exc)

    api = FastAPI(title="The Collective Hive Staging", docs_url=None, redoc_url=None, openapi_url=None)

    @api.get("/healthz", include_in_schema=False)
    def healthz():
        return {"status": "ok", "service": "collective-hive-staging"}

    def require_runtime():
        if runtime is None:
            detail = "Hive transport is not provisioned"
            if runtime_error:
                detail = "Hive transport configuration is invalid"
            raise HTTPException(status_code=503, detail=detail)
        return runtime

    def authenticate(node_id: str, authorization: str | None):
        active_runtime = require_runtime()
        if not isinstance(node_id, str) or not node_id or len(node_id) > 128:
            raise HTTPException(status_code=401, detail="invalid node credentials")
        if not authorization or not authorization.startswith("Bearer "):
            raise HTTPException(status_code=401, detail="node bearer token required")
        supplied = authorization[7:]
        expected = node_tokens.get(node_id, "")
        if not expected or not hmac.compare_digest(supplied, expected):
            raise HTTPException(status_code=401, detail="invalid node credentials")
        try:
            active_runtime[0].require_active(node_id)
        except (ValueError, PermissionError):
            raise HTTPException(status_code=403, detail="node is not authorized")
        return active_runtime

    @api.post("/v1/messages")
    def submit_message(request: MessageRequest, authorization: str | None = Header(default=None)):
        envelope = request.envelope
        sender_id = envelope.get("sender_node_id", "")
        active_runtime = authenticate(sender_id, authorization)
        try:
            result = active_runtime[1].receive(envelope)
        except ProtocolError as exc:
            raise HTTPException(status_code=422, detail=str(exc)) from exc
        return result

    @api.get("/v1/nodes/{node_id}/inbox")
    def read_inbox(node_id: str, authorization: str | None = Header(default=None)):
        active_runtime = authenticate(node_id, authorization)
        try:
            messages = active_runtime[1].pending_for(node_id)
        except (ValueError, PermissionError) as exc:
            raise HTTPException(status_code=403, detail="node is not authorized") from exc
        return {"node_id": node_id, "messages": messages}

    return api


app = create_app()
