#!/usr/bin/env python3
"""Christmas fridge PoC server: iPhone sends a glasses frame, this returns the food and drink it sees.

Standard library only. Run on a Mac on the same Wi-Fi as the iPhone:

    python3 server.py --fake                 # canned answers, no model needed
    python3 server.py                        # local Ollama, model qwen2.5vl:7b
    GEMINI_API_KEY=... python3 server.py --backend gemini   # optional free-tier fallback

Frames are handled in memory only. Nothing is written to disk and images are never logged.
"""

from __future__ import annotations

import argparse
import base64
import binascii
import json
import os
import sys
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any, Dict, List, Optional, Tuple

from fridge_parser import parse_items

DEFAULT_OLLAMA_URL = "http://127.0.0.1:11434/api/chat"
# Apache-2.0 licensed, about 6 GB. Do not default to qwen2.5vl:3b (non-commercial research licence).
DEFAULT_OLLAMA_MODEL = "qwen2.5vl:7b"
DEFAULT_GEMINI_MODEL = "gemini-3.5-flash-lite"
GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
MAX_BODY_BYTES = 10 * 1024 * 1024

PROMPT = (
    "You are looking through smart glasses into an open home refrigerator. "
    "List only the food and drink items you can actually see in this image. "
    "Use short everyday names such as \"milk\", \"eggs\", \"orange juice\", \"butter\", \"leftovers\". "
    "Count how many of each item are visible in this image; if unsure, use 1. "
    "Do not list shelves, the fridge itself, hands, people, or anything you cannot see. "
    "Reply with JSON only, exactly in this form: {\"items\": [{\"name\": \"milk\", \"count\": 1}]}. "
    "If you see no food or drink, reply {\"items\": []}."
)

FAKE_FRAMES: List[List[Dict[str, Any]]] = [
    [{"name": "milk carton", "count": 1}, {"name": "eggs", "count": 12}, {"name": "orange juice", "count": 1}],
    [{"name": "Milk", "count": 1}, {"name": "carton of eggs", "count": 12}, {"name": "butter", "count": 1},
     {"name": "orange juice bottle", "count": 1}],
    [{"name": "butter", "count": 1}, {"name": "strawberry yogurt", "count": 4}, {"name": "cheddar cheese", "count": 1}],
    [{"name": "yogurt cups", "count": 4}, {"name": "cheddar cheese", "count": 1}, {"name": "ketchup bottle", "count": 1},
     {"name": "strawberry yogurt", "count": 4}],
    [{"name": "leftovers container", "count": 2}, {"name": "ketchup", "count": 1}, {"name": "sparkling water", "count": 6}],
    [{"name": "leftovers", "count": 2}, {"name": "sparkling water cans", "count": 6}, {"name": "milk", "count": 1}],
]


class BackendError(Exception):
    """The vision backend could not answer. The message is safe to show and has no secrets."""


def _post_json(url: str, payload: Dict[str, Any], headers: Dict[str, str], timeout: float) -> Dict[str, Any]:
    data = json.dumps(payload).encode("utf-8")
    request = urllib.request.Request(url, data=data, method="POST",
                                     headers={"Content-Type": "application/json", **headers})
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        detail = ""
        try:
            detail = error.read().decode("utf-8", "replace")[:300]
        except Exception:
            pass
        raise BackendError(f"HTTP {error.code} from vision backend. {detail}".strip()) from None
    except (urllib.error.URLError, TimeoutError, OSError) as error:
        reason = getattr(error, "reason", error)
        raise BackendError(f"Could not reach vision backend: {reason}") from None
    except ValueError:
        raise BackendError("Vision backend returned something that is not JSON.") from None


class FakeBackend:
    name = "fake"
    model = "canned-fridge"

    def __init__(self) -> None:
        self._index = 0
        self._lock = threading.Lock()

    def describe(self, image: bytes, mime: str) -> str:
        with self._lock:
            frame = FAKE_FRAMES[self._index % len(FAKE_FRAMES)]
            self._index += 1
        return json.dumps({"items": frame})


class OllamaBackend:
    name = "ollama"

    def __init__(self, url: str, model: str, timeout: float) -> None:
        self.url = url
        self.model = model
        self.timeout = timeout

    def describe(self, image: bytes, mime: str) -> str:
        payload = {
            "model": self.model,
            "stream": False,
            "format": "json",
            "options": {"temperature": 0},
            "messages": [{"role": "user", "content": PROMPT,
                          "images": [base64.b64encode(image).decode("ascii")]}],
        }
        reply = _post_json(self.url, payload, {}, self.timeout)
        content = (reply.get("message") or {}).get("content")
        if not isinstance(content, str):
            raise BackendError("Ollama reply had no message content. Is the model pulled? Try: ollama pull " + self.model)
        return content


class GeminiBackend:
    name = "gemini"

    def __init__(self, api_key: str, model: str, timeout: float) -> None:
        if not api_key:
            raise BackendError("GEMINI_API_KEY is not set. Export it in your shell; never put it in a file in the repo.")
        self._api_key = api_key
        self.model = model
        self.timeout = timeout

    def describe(self, image: bytes, mime: str) -> str:
        payload = {
            "contents": [{"parts": [
                {"text": PROMPT},
                {"inline_data": {"mime_type": mime, "data": base64.b64encode(image).decode("ascii")}},
            ]}],
            "generationConfig": {"temperature": 0, "responseMimeType": "application/json"},
        }
        reply = _post_json(GEMINI_URL.format(model=self.model), payload,
                           {"x-goog-api-key": self._api_key}, self.timeout)
        try:
            parts = reply["candidates"][0]["content"]["parts"]
            return "".join(p.get("text", "") for p in parts)
        except (KeyError, IndexError, TypeError):
            raise BackendError("Gemini reply had no text. The image may have been blocked or the model name is wrong.") from None


def build_backend(name: str, timeout: float = 60.0) -> Any:
    if name == "fake":
        return FakeBackend()
    if name == "ollama":
        return OllamaBackend(os.environ.get("OLLAMA_URL", DEFAULT_OLLAMA_URL),
                             os.environ.get("OLLAMA_MODEL", DEFAULT_OLLAMA_MODEL), timeout)
    if name == "gemini":
        return GeminiBackend(os.environ.get("GEMINI_API_KEY", "").strip(),
                             os.environ.get("GEMINI_MODEL", DEFAULT_GEMINI_MODEL), timeout)
    raise BackendError(f"Unknown backend {name!r}. Use ollama, gemini or fake.")


def image_mime(data: bytes) -> Optional[str]:
    if data[:3] == b"\xff\xd8\xff":
        return "image/jpeg"
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return "image/png"
    return None


def decode_frame(body: bytes, content_type: str) -> Tuple[bytes, str]:
    """Raw image/jpeg body, or JSON {"image_base64": "..."} (data: URLs allowed)."""
    ctype = (content_type or "").split(";")[0].strip().lower()
    if ctype == "application/json" or body[:1] in (b"{", b" ", b"\n"):
        try:
            payload = json.loads(body.decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            raise ValueError("Body is not valid JSON.")
        encoded = payload.get("image_base64") if isinstance(payload, dict) else None
        if not isinstance(encoded, str) or not encoded.strip():
            raise ValueError("JSON body needs a non-empty \"image_base64\" field.")
        if encoded.startswith("data:") and "," in encoded:
            encoded = encoded.split(",", 1)[1]
        try:
            image = base64.b64decode(encoded, validate=False)
        except (binascii.Error, ValueError):
            raise ValueError("image_base64 is not valid base64.")
    else:
        image = body
    if not image:
        raise ValueError("Empty image.")
    mime = image_mime(image)
    if mime is None:
        raise ValueError("Image must be JPEG or PNG.")
    return image, mime


class FridgeHandler(BaseHTTPRequestHandler):
    server_version = "FridgePoC/1.0"
    backend: Any = None
    quiet = False

    def log_message(self, format: str, *args: Any) -> None:  # noqa: A002 - stdlib signature
        if not self.quiet:
            sys.stderr.write("%s - %s\n" % (self.address_string(), format % args))

    def _send(self, status: int, payload: Dict[str, Any]) -> None:
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:  # noqa: N802
        if self.path.split("?")[0] == "/health":
            self._send(200, {"status": "ok", "backend": self.backend.name, "model": self.backend.model})
        else:
            self._send(404, {"error": "Not found. Use GET /health or POST /fridge/frame."})

    def do_POST(self) -> None:  # noqa: N802
        if self.path.split("?")[0] != "/fridge/frame":
            self._send(404, {"error": "Not found. Use POST /fridge/frame."})
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            length = -1
        if length <= 0:
            self._send(400, {"error": "Send the image in the request body.", "items": []})
            return
        if length > MAX_BODY_BYTES:
            self._send(413, {"error": "Image too large (10 MB max).", "items": []})
            return
        body = self.rfile.read(length)
        try:
            image, mime = decode_frame(body, self.headers.get("Content-Type", ""))
        except ValueError as error:
            self._send(400, {"error": str(error), "items": []})
            return
        started = time.monotonic()
        try:
            raw = self.backend.describe(image, mime)
        except BackendError as error:
            self._send(502, {"error": str(error), "items": [], "backend": self.backend.name})
            return
        finally:
            del image
        latency = int((time.monotonic() - started) * 1000)
        items = parse_items(raw)
        if not self.quiet:
            sys.stderr.write(f"frame: {len(items)} items in {latency} ms via {self.backend.name}\n")
        self._send(200, {"items": items, "backend": self.backend.name, "latency_ms": latency})


def make_server(host: str, port: int, backend: Any, quiet: bool = False) -> ThreadingHTTPServer:
    handler = type("BoundFridgeHandler", (FridgeHandler,), {"backend": backend, "quiet": quiet})
    server = ThreadingHTTPServer((host, port), handler)
    server.daemon_threads = True
    return server


def main(argv: Optional[List[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Christmas fridge PoC vision server")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8787)
    parser.add_argument("--backend", choices=["ollama", "gemini", "fake"], default="ollama")
    parser.add_argument("--fake", action="store_true", help="same as --backend fake")
    parser.add_argument("--timeout", type=float, default=60.0, help="seconds to wait for the model")
    args = parser.parse_args(argv)
    try:
        backend = build_backend("fake" if args.fake else args.backend, args.timeout)
    except BackendError as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    server = make_server(args.host, args.port, backend)
    print(f"Fridge PoC server on http://{args.host}:{args.port} (backend={backend.name}, model={backend.model})")
    print("In the iPhone app, use http://<this Mac's IP>:%d" % args.port)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
