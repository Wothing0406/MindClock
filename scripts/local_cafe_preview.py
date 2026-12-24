"""Serve the local Cafe preview and forward its guest AI calls to localhost."""

from __future__ import annotations

import argparse
import http.client
import json
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
WEB_DIR = ROOT / "game_godot" / "build" / "web"
POST_ROUTES = frozenset({"/v1/cafe/npc/ask-guest", "/v1/exams/generate-practice"})
MAX_BODY_BYTES = 8 * 1024 * 1024


class LocalCafeHandler(SimpleHTTPRequestHandler):
    api_port = 8000

    def log_message(self, format: str, *args: object) -> None:
        # Requests can contain student text or tokens; never log paths or bodies.
        pass

    def _allowed_host(self) -> bool:
        port = self.server.server_address[1]
        valid_hosts = {f"127.0.0.1:{port}", f"localhost:{port}"}
        host = self.headers.get("Host", "").lower()
        origin = self.headers.get("Origin", "")
        return host in valid_hosts and (not origin or origin in {f"http://{h}" for h in valid_hosts})

    def _local_error(self, status: int, message: str) -> None:
        body = json.dumps({"detail": message}, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def _forward(self, body: bytes | None = None) -> None:
        connection = http.client.HTTPConnection("127.0.0.1", self.api_port, timeout=60)
        try:
            headers = {"Content-Type": "application/json"} if body is not None else {}
            connection.request(self.command, self.path, body=body, headers=headers)
            response = connection.getresponse()
            data = response.read()
            self.send_response(response.status)
            self.send_header("Content-Type", response.getheader("Content-Type", "application/json"))
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)
        except (OSError, http.client.HTTPException):
            self._local_error(503, "Máy chủ trên máy chưa sẵn sàng.")
        finally:
            connection.close()

    def do_GET(self) -> None:
        if not self._allowed_host():
            self._local_error(403, "Địa chỉ không được hỗ trợ.")
            return
        route = urlsplit(self.path)
        if route.scheme or route.netloc:
            self._local_error(400, "Địa chỉ không hợp lệ.")
        elif route.path == "/v1/health":
            self._forward()
        elif route.path.startswith("/v1/"):
            self._local_error(404, "Không tìm thấy đường dẫn.")
        else:
            super().do_GET()

    def do_HEAD(self) -> None:
        if not self._allowed_host():
            self._local_error(403, "Địa chỉ không được hỗ trợ.")
        elif urlsplit(self.path).path.startswith("/v1/"):
            self._local_error(405, "Không hỗ trợ yêu cầu này.")
        else:
            super().do_HEAD()

    def do_POST(self) -> None:
        if not self._allowed_host():
            self._local_error(403, "Địa chỉ không được hỗ trợ.")
            return
        route = urlsplit(self.path)
        if route.scheme or route.netloc or route.path not in POST_ROUTES:
            self._local_error(404, "Không tìm thấy đường dẫn.")
            return
        if self.headers.get_content_type() != "application/json" or self.headers.get("Transfer-Encoding"):
            self._local_error(415, "Định dạng yêu cầu không hợp lệ.")
            return
        try:
            length = int(self.headers.get("Content-Length", ""))
        except ValueError:
            self._local_error(411, "Thiếu độ dài yêu cầu.")
            return
        if length < 0 or length > MAX_BODY_BYTES:
            self._local_error(413, "Yêu cầu quá lớn.")
            return
        self._forward(self.rfile.read(length))

    def end_headers(self) -> None:
        if not urlsplit(self.path).path.startswith("/v1/"):
            self.send_header("Cache-Control", "no-store")
        super().end_headers()


def main() -> None:
    parser = argparse.ArgumentParser(description="Local-only Cafe preview with a fixed API bridge")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--api-port", type=int, default=8000)
    args = parser.parse_args()
    if not (WEB_DIR / "index.html").is_file():
        parser.error("Missing exported Cafe web build")
    handler = partial(LocalCafeHandler, directory=str(WEB_DIR))
    LocalCafeHandler.api_port = args.api_port
    with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
        print(f"Cafe local: http://127.0.0.1:{args.port}/index.html", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()