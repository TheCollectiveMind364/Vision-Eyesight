"""Authenticated Hive v1 HTTP transport for isolated staging.

Node public identities, trusted roles, and per-node bearer tokens are provisioned
out-of-band through environment variables. Clients cannot self-enroll or self-assign
roles. Private signing keys remain with nodes and are never accepted by this service.
"""
from __future__ import annotations

import hmac
import json
import os
from typing import Any

from fastapi import FastAPI, Header, HTTPException, Query
from pydantic import BaseModel, ConfigDict

from .admin import transfer_primary_admin
from .protocol_v1 import HiveProtocolV1Gateway, ProtocolError
from .registry import Node, NodeRegistry


class MessageRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    envelope: dict[str, Any]


class AdminTransferRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    target_node_id: str


def _build_runtime(nodes_config: list[dict[str, Any]], tokens: dict[str, str], database: str):
    if not isinstance(nodes_config, list) or not isinstance(tokens, dict):
        raise ValueError("node configuration and token map must be JSON array/object values")
    registry = NodeRegistry()
    for item in nodes_config:
        if not isinstance(item, dict):
            raise ValueError("each node configuration must be an object")
        approval_required = item.get("approval_required", False)
        if not isinstance(approval_required, bool):
            raise ValueError("approval_required must be a boolean")
        if approval_required and item.get("role", "secondary") == "primary_admin":
            raise ValueError("the primary admin must be provisioned active out-of-band")
        node = registry.register(
            item["node_id"],
            item["tenant_id"],
            item["capabilities"],
            item["public_key_b64"],
            item.get("role", "secondary"),
        )
        if node.status == "pending" and not approval_required:
            registry.approve(node.node_id)
    if set(tokens) != {item["node_id"] for item in nodes_config}:
        raise ValueError("each provisioned node must have exactly one bearer token")
    if any(not isinstance(token, str) or len(token) < 32 for token in tokens.values()):
        raise ValueError("node bearer tokens must be at least 32 characters")

    # Persist and restore revocations so they survive process restarts.
    import sqlite3
    db = sqlite3.connect(str(database), check_same_thread=False)
    db.execute("""CREATE TABLE IF NOT EXISTS hive_revoked_nodes (
        node_id TEXT PRIMARY KEY,
        revoked_at TEXT NOT NULL
    )""")
    db.commit()
    revoked_ids = [row[0] for row in db.execute("SELECT node_id FROM hive_revoked_nodes")]
    registry.apply_persisted_revocations(revoked_ids)
    db.close()

    return registry, HiveProtocolV1Gateway(registry, database)


def create_app(*, nodes_config=None, node_tokens=None, database=None) -> FastAPI:
    """Create an app; production configuration is loaded only from environment variables."""
    if nodes_config is None:
        raw_nodes = os.getenv("HIVE_NODES_JSON", "")
        raw_tokens = os.getenv("HIVE_NODE_TOKENS_JSON", "")
        try:
            nodes_config = json.loads(raw_nodes) if raw_nodes else []
            node_tokens = json.loads(raw_tokens) if raw_tokens else {}
        except json.JSONDecodeError as exc:
            raise RuntimeError("Hive node configuration is invalid JSON") from exc
    node_tokens = node_tokens or {}
    database = database or os.getenv("HIVE_DATABASE_URL") or os.getenv("HIVE_DATABASE_PATH", "/tmp/hive-staging.sqlite3")
    runtime = None
    runtime_error = None
    if nodes_config and node_tokens:
        try:
            runtime = _build_runtime(nodes_config, node_tokens, database)
        except (KeyError, TypeError, ValueError) as exc:
            runtime_error = str(exc)

    api = FastAPI(title="The Collective Hive Staging", docs_url=None, redoc_url=None, openapi_url=None)
    api.state.runtime_error = runtime_error  # Internal diagnostic for tests; never returned by API routes.
    api.state.registry = runtime[0] if runtime is not None else None
    api.state.database = database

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

    def authenticate(node_id: str, authorization: str | None) -> tuple[Any, Node]:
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
            node = active_runtime[0].require_active(node_id)
        except (ValueError, PermissionError):
            raise HTTPException(status_code=403, detail="node is not authorized")
        return active_runtime, node

    @api.post("/v1/messages")
    def submit_message(request: MessageRequest, authorization: str | None = Header(default=None)):
        envelope = request.envelope
        sender_id = envelope.get("sender_node_id", "")
        active_runtime, _ = authenticate(sender_id, authorization)
        try:
            result = active_runtime[1].receive(envelope)
        except ProtocolError as exc:
            raise HTTPException(status_code=422, detail=str(exc)) from exc
        return result

    @api.get("/v1/nodes/{node_id}/inbox")
    def read_inbox(
        node_id: str,
        authorization: str | None = Header(default=None),
        limit: int = Query(default=50, ge=1, le=100),
        cursor: str | None = Query(default=None, max_length=512),
    ):
        active_runtime, _ = authenticate(node_id, authorization)
        try:
            page = active_runtime[1].pending_page_for(node_id, limit=limit, cursor=cursor)
        except ProtocolError as exc:
            raise HTTPException(status_code=400, detail=str(exc)) from exc
        except (ValueError, PermissionError) as exc:
            raise HTTPException(status_code=403, detail="node is not authorized") from exc
        return {"node_id": node_id, **page}

    @api.post("/v1/nodes/{node_id}/acks")
    def acknowledge_message(node_id: str, request: MessageRequest, authorization: str | None = Header(default=None)):
        active_runtime, _ = authenticate(node_id, authorization)
        ack = request.envelope
        if ack.get("sender_node_id") != node_id:
            raise HTTPException(status_code=403, detail="acknowledgement sender does not match authenticated node")
        try:
            return active_runtime[1].acknowledge(ack)
        except ProtocolError as exc:
            raise HTTPException(status_code=422, detail=str(exc)) from exc

    @api.post("/v1/nodes/{node_id}/heartbeat")
    def heartbeat(node_id: str, authorization: str | None = Header(default=None)):
        active_runtime, node = authenticate(node_id, authorization)
        try:
            updated = active_runtime[0].record_heartbeat(node.node_id)
        except (ValueError, PermissionError) as exc:
            raise HTTPException(status_code=403, detail="node is not authorized") from exc
        return {
            "node_id": updated.node_id,
            "role": updated.role,
            "status": updated.status,
            "last_seen_at": updated.last_seen_at,
        }

    @api.get("/v1/admin/nodes")
    def list_nodes(authorization: str | None = Header(default=None), x_hive_node_id: str | None = Header(default=None)):
        active_runtime, requester = authenticate(x_hive_node_id or "", authorization)
        if requester.role != "primary_admin":
            raise HTTPException(status_code=403, detail="primary admin role required")
        return {
            "nodes": [
                {
                    "node_id": node.node_id,
                    "role": node.role,
                    "status": node.status,
                    "capabilities": sorted(node.capabilities),
                    "key_fingerprint": node.key_fingerprint,
                    "approved_at": node.approved_at,
                    "last_seen_at": node.last_seen_at,
                }
                for node in active_runtime[0].list_for_tenant(requester.tenant_id)
            ]
        }

    @api.post("/v1/admin/transfer")
    def transfer_admin(
        request: AdminTransferRequest,
        authorization: str | None = Header(default=None),
        x_hive_node_id: str | None = Header(default=None),
    ):
        active_runtime, requester = authenticate(x_hive_node_id or "", authorization)
        if requester.role != "primary_admin":
            raise HTTPException(status_code=403, detail="primary admin role required")
        try:
            previous, successor = transfer_primary_admin(
                active_runtime[0], requester.node_id, request.target_node_id.strip()
            )
        except LookupError as exc:
            raise HTTPException(status_code=404, detail="node not found") from exc
        except PermissionError as exc:
            raise HTTPException(status_code=409, detail=str(exc)) from exc
        except ValueError as exc:
            raise HTTPException(status_code=409, detail=str(exc)) from exc
        return {
            "previous_admin": {"node_id": previous.node_id, "role": previous.role},
            "new_admin": {"node_id": successor.node_id, "role": successor.role},
            "status": "transferred",
        }

    @api.post("/v1/admin/nodes/{node_id}/approve")
    def approve_node(
        node_id: str,
        authorization: str | None = Header(default=None),
        x_hive_node_id: str | None = Header(default=None),
    ):
        active_runtime, requester = authenticate(x_hive_node_id or "", authorization)
        if requester.role != "primary_admin":
            raise HTTPException(status_code=403, detail="primary admin role required")
        try:
            target = active_runtime[0].get(node_id)
        except ValueError:
            raise HTTPException(status_code=404, detail="node not found")
        if target.tenant_id != requester.tenant_id:
            raise HTTPException(status_code=404, detail="node not found")
        if target.role != "secondary":
            raise HTTPException(status_code=403, detail="primary admin role cannot be changed through node approval")
        try:
            updated = active_runtime[0].approve(node_id, actor=requester.node_id)
        except ValueError as exc:
            raise HTTPException(status_code=409, detail=str(exc)) from exc
        return {"node_id": updated.node_id, "role": updated.role, "status": updated.status,
                "approved_at": updated.approved_at}

    @api.post("/v1/admin/nodes/{node_id}/revoke")
    def revoke_node(
        node_id: str,
        authorization: str | None = Header(default=None),
        x_hive_node_id: str | None = Header(default=None),
    ):
        active_runtime, requester = authenticate(x_hive_node_id or "", authorization)
        if requester.role != "primary_admin":
            raise HTTPException(status_code=403, detail="primary admin role required")
        try:
            target = active_runtime[0].get(node_id)
        except ValueError:
            raise HTTPException(status_code=404, detail="node not found")
        if target.tenant_id != requester.tenant_id:
            raise HTTPException(status_code=404, detail="node not found")
        if target.role != "secondary":
            raise HTTPException(status_code=403, detail="primary admin node cannot be revoked through this endpoint")
        updated = active_runtime[0].revoke(node_id, actor=requester.node_id)
        # Persist the revocation so it survives restarts.
        import sqlite3
        from datetime import datetime, timezone
        db_path = getattr(api.state, "database", None) or os.getenv("HIVE_DATABASE_PATH", "/tmp/hive-staging.sqlite3")
        try:
            db = sqlite3.connect(str(db_path), check_same_thread=False)
            db.execute(
                "INSERT OR REPLACE INTO hive_revoked_nodes (node_id, revoked_at) VALUES (?, ?)",
                (updated.node_id, updated.revoked_at or datetime.now(timezone.utc).isoformat()),
            )
            db.commit()
            db.close()
        except Exception:
            pass  # In-memory revocation still applies; persistence is best-effort for now.
        return {"node_id": updated.node_id, "role": updated.role, "status": updated.status,
                "revoked_at": updated.revoked_at}

    return api


app = create_app()
