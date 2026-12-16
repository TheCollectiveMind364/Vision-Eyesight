"""Tests for the fridge PoC server and parser. Run: python3 -m unittest discover -v"""

import base64
import json
import os
import threading
import unittest
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from unittest import mock

import server
from fridge_parser import FridgeListMerger, canonical_key, display_name, extract_json, parse_items, validate_count

# Smallest useful JPEG header bytes; the server only checks the magic number, the fake backend ignores pixels.
JPEG = b"\xff\xd8\xff\xe0" + b"\x00" * 64
PNG = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32


class ExtractJsonTests(unittest.TestCase):
    def test_plain_json(self):
        self.assertEqual(extract_json('{"items": []}'), {"items": []})

    def test_markdown_fence(self):
        text = "Here you go:\n\x60\x60\x60json\n{\"items\": [{\"name\": \"milk\", \"count\": 1}]}\n\x60\x60\x60"
        self.assertEqual(extract_json(text)["items"][0]["name"], "milk")

    def test_chatty_prefix_and_suffix(self):
        text = 'Sure! {"items": [{"name": "eggs", "count": 6}]} Let me know if you need more.'
        self.assertEqual(extract_json(text)["items"][0]["count"], 6)

    def test_bare_list(self):
        self.assertEqual(parse_items('[{"name": "butter", "count": 1}]'), [{"name": "Butter", "count": 1}])

    def test_garbage_and_empty(self):
        for value in ["", "no food here", "{not json", None, 42, "{\"items\": \"milk\"}"]:
            self.assertEqual(parse_items(value), [], value)

    def test_truncated_json_falls_back_to_inner_object(self):
        self.assertIsNone(extract_json('{"items": [{"name": "milk"'))
        self.assertEqual(parse_items('{"items": [{"name": "milk"'), [])


class CanonicalNameTests(unittest.TestCase):
    def test_wrappers_and_fillers(self):
        cases = {
            "milk carton": "milk", "Milk": "milk", "  carton of   MILK ": "milk", "a jug of milk": "milk",
            "bottle of ketchup": "ketchup", "ketchup bottle": "ketchup", "pack of sparkling water": "sparkling water",
            "sparkling water cans": "sparkling water", "eggs": "egg", "carton of eggs": "egg", "egg carton": "egg",
            "strawberries": "strawberry", "tomatoes": "tomato", "OJ": "orange juice", "3 apples": "apple",
            "leftovers container": "leftovers", "hummus": "hummus", "swiss cheese": "swiss cheese",
            "half gallon of milk": "milk", "the butter": "butter", "2x yogurt cups": "yogurt", "7up": "7up",
        }
        for raw, expected in cases.items():
            self.assertEqual(canonical_key(raw), expected, raw)

    def test_display_names_keep_plural(self):
        self.assertEqual(display_name("carton of eggs"), "Eggs")
        self.assertEqual(display_name("milk carton"), "Milk")
        self.assertEqual(display_name("oj"), "Orange Juice")
        self.assertEqual(display_name("sparkling water cans"), "Sparkling Water")

    def test_wrapper_alone_is_kept(self):
        self.assertEqual(canonical_key("box"), "box")

    def test_non_strings(self):
        self.assertEqual(canonical_key(None), "")
        self.assertEqual(canonical_key(5), "")


class CountTests(unittest.TestCase):
    def test_counts(self):
        self.assertEqual(validate_count(3), 3)
        self.assertEqual(validate_count(2.6), 3)
        self.assertEqual(validate_count("4 bottles"), 4)
        self.assertEqual(validate_count(None), 1)
        self.assertEqual(validate_count("some"), 1)
        self.assertEqual(validate_count(True), 1)
        self.assertEqual(validate_count(1000), 99)
        self.assertIsNone(validate_count(0))
        self.assertIsNone(validate_count(-2))
        self.assertEqual(validate_count(float("nan")), 1)

    def test_parse_sums_duplicates_within_one_frame_and_drops_zero(self):
        text = json.dumps({"items": [
            {"name": "milk carton", "count": 1}, {"name": "Milk", "count": 1},
            {"name": "butter", "count": 0}, {"name": "", "count": 2}, {"item": "eggs", "quantity": "6"}, "cheese",
        ]})
        self.assertEqual(parse_items(text), [
            {"name": "Milk", "count": 2}, {"name": "Eggs", "count": 6}, {"name": "Cheese", "count": 1},
        ])


class MergerTests(unittest.TestCase):
    def test_three_seconds_of_one_milk_is_one(self):
        merger = FridgeListMerger()
        for _ in range(30):
            merger.ingest([{"name": "milk carton", "count": 1}])
        self.assertEqual(merger.item_count, 1)
        self.assertEqual(merger.total_count, 1)

    def test_needs_two_sightings(self):
        merger = FridgeListMerger()
        merger.ingest([{"name": "pickles", "count": 1}])
        self.assertEqual(merger.item_count, 0)
        self.assertEqual(merger.pending_names, ["Pickles"])
        merger.ingest([{"name": "jar of pickles", "count": 1}])
        self.assertEqual([i.name for i in merger.items], ["Pickles"])

    def test_peak_count_and_look_away(self):
        merger = FridgeListMerger()
        merger.ingest([{"name": "eggs", "count": 6}])
        merger.ingest([{"name": "eggs", "count": 12}])
        merger.ingest([{"name": "eggs", "count": 4}])
        merger.ingest([])
        merger.ingest([{"name": "butter", "count": 1}])
        self.assertEqual(merger.items[0].count, 12)
        self.assertEqual(merger.item_count, 1)

    def test_manual_edits(self):
        merger = FridgeListMerger(confirm_threshold=1)
        merger.ingest([{"name": "yogurt", "count": 4}])
        merger.decrement("yogurt")
        merger.ingest([{"name": "yogurt", "count": 4}])
        self.assertEqual(merger.items[0].count, 3)
        for _ in range(5):
            merger.decrement("yogurt")
        self.assertEqual(merger.items[0].count, 1)
        merger.increment("yogurt")
        self.assertEqual(merger.total_count, 2)

    def test_remove_keeps_it_off_until_clear(self):
        merger = FridgeListMerger(confirm_threshold=1)
        merger.ingest([{"name": "fridge shelf", "count": 1}])
        merger.remove("fridge shelf")
        merger.ingest([{"name": "fridge shelf", "count": 1}])
        self.assertEqual(merger.item_count, 0)
        merger.clear()
        merger.ingest([{"name": "fridge shelf", "count": 1}])
        self.assertEqual(merger.item_count, 1)

    def test_rename_and_merge(self):
        merger = FridgeListMerger(confirm_threshold=1)
        merger.ingest([{"name": "white bottle", "count": 1}, {"name": "milk", "count": 2}])
        old_key = canonical_key("white bottle")
        self.assertEqual(old_key, "white")
        new_key = merger.rename(old_key, "Ranch dressing")
        self.assertEqual(new_key, "ranch dressing")
        merger.ingest([{"name": "white bottle", "count": 1}])
        self.assertEqual([(i.name, i.count) for i in merger.items], [("Ranch dressing", 1), ("Milk", 2)])
        merger.rename("ranch dressing", "milk")
        self.assertEqual([(i.key, i.count) for i in merger.items], [("milk", 2)])
        merger.ingest([{"name": "white bottle", "count": 1}])
        self.assertEqual(merger.item_count, 1)
        self.assertIsNone(merger.rename("missing", "x"))
        self.assertIsNone(merger.rename("milk", "   "))


def start(httpd):
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    return "http://127.0.0.1:%d" % httpd.server_address[1]


def call(url, data=None, headers=None, method=None):
    request = urllib.request.Request(url, data=data, headers=headers or {}, method=method)
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            return response.status, json.loads(response.read())
    except urllib.error.HTTPError as error:
        return error.code, json.loads(error.read())


class FakeServerTests(unittest.TestCase):
    def setUp(self):
        self.httpd = server.make_server("127.0.0.1", 0, server.FakeBackend(), quiet=True)
        self.base = start(self.httpd)

    def tearDown(self):
        self.httpd.shutdown()
        self.httpd.server_close()

    def test_health(self):
        status, body = call(self.base + "/health")
        self.assertEqual((status, body["status"], body["backend"]), (200, "ok", "fake"))
        self.assertIn("model", body)

    def test_raw_jpeg_frame(self):
        status, body = call(self.base + "/fridge/frame", JPEG, {"Content-Type": "image/jpeg"})
        self.assertEqual(status, 200)
        self.assertEqual(body["backend"], "fake")
        self.assertIsInstance(body["latency_ms"], int)
        self.assertEqual(body["items"][0], {"name": "Milk", "count": 1})
        self.assertTrue(all(isinstance(i["count"], int) and i["count"] >= 1 for i in body["items"]))

    def test_json_base64_frame_and_data_url(self):
        for encoded in [base64.b64encode(JPEG).decode(), "data:image/jpeg;base64," + base64.b64encode(JPEG).decode(),
                        base64.b64encode(PNG).decode()]:
            payload = json.dumps({"image_base64": encoded}).encode()
            status, body = call(self.base + "/fridge/frame", payload, {"Content-Type": "application/json"})
            self.assertEqual(status, 200, body)
            self.assertTrue(body["items"])

    def test_fake_frames_feed_the_merger(self):
        merger = FridgeListMerger()
        for _ in range(len(server.FAKE_FRAMES)):
            _, body = call(self.base + "/fridge/frame", JPEG, {"Content-Type": "image/jpeg"})
            merger.ingest(body["items"])
        names = {i.key: i.count for i in merger.items}
        self.assertEqual(names["milk"], 1)
        self.assertEqual(names["egg"], 12)
        self.assertEqual(names["strawberry yogurt"], 4)
        self.assertEqual(names["sparkling water"], 6)

    def test_bad_requests(self):
        cases = [
            (b"", {"Content-Type": "image/jpeg"}, 400),
            (b"hello", {"Content-Type": "image/jpeg"}, 400),
            (b"{bad json", {"Content-Type": "application/json"}, 400),
            (json.dumps({"image_base64": ""}).encode(), {"Content-Type": "application/json"}, 400),
            (json.dumps({"image_base64": base64.b64encode(b"text").decode()}).encode(),
             {"Content-Type": "application/json"}, 400),
        ]
        for data, headers, expected in cases:
            status, body = call(self.base + "/fridge/frame", data, headers, method="POST")
            self.assertEqual(status, expected, (data[:20], body))
            self.assertEqual(body["items"], [])

    def test_unknown_paths(self):
        self.assertEqual(call(self.base + "/nope")[0], 404)
        self.assertEqual(call(self.base + "/nope", JPEG, {"Content-Type": "image/jpeg"})[0], 404)

    def test_too_large(self):
        with mock.patch.object(server, "MAX_BODY_BYTES", 10):
            status, _ = call(self.base + "/fridge/frame", JPEG, {"Content-Type": "image/jpeg"})
        self.assertEqual(status, 413)


class StubModelHandler(BaseHTTPRequestHandler):
    reply = {}
    status = 200
    seen = []

    def log_message(self, *args):
        pass

    def do_POST(self):
        length = int(self.headers["Content-Length"])
        StubModelHandler.seen.append((self.path, {k.lower(): v for k, v in self.headers.items()},
                                      json.loads(self.rfile.read(length))))
        body = json.dumps(self.reply).encode()
        self.send_response(self.status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


class BackendTests(unittest.TestCase):
    def setUp(self):
        StubModelHandler.seen = []
        StubModelHandler.status = 200
        self.stub = ThreadingHTTPServer(("127.0.0.1", 0), StubModelHandler)
        self.stub_base = start(self.stub)

    def tearDown(self):
        self.stub.shutdown()
        self.stub.server_close()

    def test_ollama_request_and_fenced_reply(self):
        StubModelHandler.reply = {"message": {"content": "\x60\x60\x60json\n{\"items\":[{\"name\":\"butter\",\"count\":1}]}\n\x60\x60\x60"}}
        with mock.patch.dict(os.environ, {"OLLAMA_URL": self.stub_base + "/api/chat"}, clear=False):
            os.environ.pop("OLLAMA_MODEL", None)
            backend = server.build_backend("ollama")
        self.assertEqual(backend.model, "qwen2.5vl:7b")
        httpd = server.make_server("127.0.0.1", 0, backend, quiet=True)
        base = start(httpd)
        try:
            status, body = call(base + "/fridge/frame", JPEG, {"Content-Type": "image/jpeg"})
        finally:
            httpd.shutdown()
            httpd.server_close()
        self.assertEqual((status, body["items"], body["backend"]), (200, [{"name": "Butter", "count": 1}], "ollama"))
        path, _, sent = StubModelHandler.seen[0]
        self.assertEqual(path, "/api/chat")
        self.assertEqual(sent["model"], "qwen2.5vl:7b")
        self.assertFalse(sent["stream"])
        self.assertEqual(base64.b64decode(sent["messages"][0]["images"][0]), JPEG)
        self.assertIn("JSON", sent["messages"][0]["content"])

    def test_ollama_unreachable_is_502(self):
        with mock.patch.dict(os.environ, {"OLLAMA_URL": "http://127.0.0.1:9/api/chat"}):
            backend = server.build_backend("ollama", timeout=2)
        httpd = server.make_server("127.0.0.1", 0, backend, quiet=True)
        base = start(httpd)
        try:
            status, body = call(base + "/fridge/frame", JPEG, {"Content-Type": "image/jpeg"})
        finally:
            httpd.shutdown()
            httpd.server_close()
        self.assertEqual(status, 502)
        self.assertEqual(body["items"], [])
        self.assertIn("reach", body["error"])

    def test_ollama_http_error_is_backend_error(self):
        StubModelHandler.status = 404
        StubModelHandler.reply = {"error": "model not found"}
        backend = server.OllamaBackend(self.stub_base + "/api/chat", "qwen2.5vl:7b", 5)
        with self.assertRaises(server.BackendError):
            backend.describe(JPEG, "image/jpeg")

    def test_gemini_requires_key_from_environment(self):
        with mock.patch.dict(os.environ, {}, clear=True):
            with self.assertRaises(server.BackendError) as ctx:
                server.build_backend("gemini")
            with mock.patch("sys.stderr"):
                self.assertEqual(server.main(["--backend", "gemini"]), 2)
        self.assertIn("GEMINI_API_KEY", str(ctx.exception))

    def test_gemini_request_shape_and_default_model(self):
        StubModelHandler.reply = {"candidates": [{"content": {"parts": [{"text": "{\"items\":[{\"name\":\"OJ\",\"count\":1}]}"}]}}]}
        with mock.patch.dict(os.environ, {"GEMINI_API_KEY": "test-key-not-real"}, clear=True), \
                mock.patch.object(server, "GEMINI_URL", self.stub_base + "/v1beta/models/{model}:generateContent"):
            backend = server.build_backend("gemini")
            self.assertEqual(backend.model, "gemini-3.5-flash-lite")
            raw = backend.describe(JPEG, "image/jpeg")
        self.assertEqual(server.parse_items(raw), [{"name": "Orange Juice", "count": 1}])
        path, headers, sent = StubModelHandler.seen[0]
        self.assertEqual(path, "/v1beta/models/gemini-3.5-flash-lite:generateContent")
        self.assertEqual(headers.get("x-goog-api-key"), "test-key-not-real")
        self.assertNotIn("key=", path)
        self.assertEqual(sent["contents"][0]["parts"][1]["inline_data"]["mime_type"], "image/jpeg")

    def test_gemini_model_override(self):
        with mock.patch.dict(os.environ, {"GEMINI_API_KEY": "x", "GEMINI_MODEL": "other-model"}, clear=True):
            self.assertEqual(server.build_backend("gemini").model, "other-model")

    def test_gemini_empty_reply(self):
        StubModelHandler.reply = {"candidates": []}
        with mock.patch.object(server, "GEMINI_URL", self.stub_base + "/m/{model}"):
            backend = server.GeminiBackend("x", "m", 5)
            with self.assertRaises(server.BackendError):
                backend.describe(JPEG, "image/jpeg")

    def test_unknown_backend(self):
        with self.assertRaises(server.BackendError):
            server.build_backend("cloud")


if __name__ == "__main__":
    unittest.main()
