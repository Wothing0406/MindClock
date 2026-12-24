"""Integration checks for the local-only Cafe preview bridge."""

from functools import partial
from http.client import HTTPConnection
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import tempfile
import threading
import unittest

from local_cafe_preview import LocalCafeHandler, MAX_BODY_BYTES


class FakeApi(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass

    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"]))
        response = b'{"received":' + str(len(body)).encode() + b'}'
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(response)))
        self.end_headers()
        self.wfile.write(response)


class TestLocalPreview(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        Path(cls.temp.name, "index.html").write_text("preview ready", encoding="utf-8")
        cls.backend = ThreadingHTTPServer(("127.0.0.1", 0), FakeApi)
        cls.backend_thread = threading.Thread(target=cls.backend.serve_forever, daemon=True)
        cls.backend_thread.start()
        class Handler(LocalCafeHandler):
            api_port = cls.backend.server_port
        cls.handler = Handler
        cls.preview = ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=cls.temp.name))
        cls.preview_thread = threading.Thread(target=cls.preview.serve_forever, daemon=True)
        cls.preview_thread.start()

    @classmethod
    def tearDownClass(cls):
        cls.preview.shutdown()
        cls.preview.server_close()
        cls.backend.shutdown()
        cls.backend.server_close()
        cls.temp.cleanup()

    def request(self, method, path, body=None, headers=None):
        conn = HTTPConnection("127.0.0.1", self.preview.server_port, timeout=3)
        try:
            conn.request(method, path, body=body, headers=headers or {})
            resp = conn.getresponse()
            return resp.status, resp.read(), resp.getheader("Cache-Control")
        finally:
            conn.close()

    def test_static_page_has_no_cache(self):
        status, body, cache = self.request("GET", "/index.html")
        self.assertEqual(status, 200)
        self.assertIn(b"preview ready", body)
        self.assertEqual(cache, "no-store")

    def test_guest_routes_forward_to_fixed_api(self):
        for path in ("/v1/cafe/npc/ask-guest", "/v1/exams/generate-practice"):
            status, body, _ = self.request("POST", path, b'{}', {"Content-Type": "application/json"})
            self.assertEqual(status, 200)
            self.assertEqual(body, b'{"received":2}')

    def test_unknown_route_and_invalid_content_are_rejected(self):
        self.assertEqual(self.request("POST", "/v1/auth/login", b'{}', {"Content-Type": "application/json"})[0], 404)
        self.assertEqual(self.request("POST", "/v1/cafe/npc/ask-guest", b'x', {"Content-Type": "text/plain"})[0], 415)

    def test_wrong_host_and_origin_are_rejected(self):
        self.assertEqual(self.request("GET", "/index.html", headers={"Host": "evil.example"})[0], 403)
        self.assertEqual(self.request("POST", "/v1/cafe/npc/ask-guest", b'{}', {"Content-Type": "application/json", "Origin": "https://evil.example"})[0], 403)

    def test_oversized_request_is_rejected(self):
        status, _, _ = self.request("POST", "/v1/cafe/npc/ask-guest", headers={"Content-Type": "application/json", "Content-Length": str(MAX_BODY_BYTES + 1)})
        self.assertEqual(status, 413)

    def test_unavailable_api_returns_503(self):
        socket = ThreadingHTTPServer(("127.0.0.1", 0), FakeApi)
        unused_port = socket.server_port
        socket.server_close()
        old = self.handler.api_port
        self.handler.api_port = unused_port
        try:
            status, _, _ = self.request("POST", "/v1/cafe/npc/ask-guest", b'{}', {"Content-Type": "application/json"})
            self.assertEqual(status, 503)
        finally:
            self.handler.api_port = old


if __name__ == "__main__":
    unittest.main()