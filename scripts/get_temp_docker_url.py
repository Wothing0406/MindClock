#!/usr/bin/env python3
"""Read and optionally verify the active temporary Docker public link (trycloudflare.com)."""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import time
import urllib.request

URL_RE = re.compile(r"https://[a-z0-9-]+\.trycloudflare\.com", re.IGNORECASE)


def fetch_tunnel_url(compose_file: str, wait_seconds: int) -> str:
    deadline = time.time() + max(1, wait_seconds)
    while time.time() <= deadline:
        proc = subprocess.run(
            ["docker", "compose", "-f", compose_file, "logs", "--tail", "120", "temp-tunnel"],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
        combined = f"{proc.stdout}\n{proc.stderr}"
        matches = URL_RE.findall(combined)
        if matches:
            return matches[-1]
        time.sleep(1.5)
    return ""


def verify_endpoints(base_url: str) -> bool:
    checks = [
        ("GET", "/"),
        ("GET", "/sw.js"),
        ("GET", "/godot-cafe/index.html"),
        ("GET", "/api/v1/health"),
        ("HEAD", "/download/mindclock-android.apk"),
    ]
    all_ok = True
    for method, path in checks:
        target = f"{base_url.rstrip('/')}{path}"
        ok_this = False
        last_err = ""
        for _ in range(12):
            try:
                req = urllib.request.Request(
                    target,
                    method=method,
                    headers={"User-Agent": "MindClockTempTunnelCheck/1.0"},
                )
                with urllib.request.urlopen(req, timeout=12) as resp:
                    if 200 <= resp.status < 400:
                        print(f"  [OK] {method:4s} {target} -> {resp.status}")
                        ok_this = True
                        break
                    last_err = f"HTTP {resp.status}"
            except Exception as exc:  # noqa: BLE001
                last_err = str(exc)
            time.sleep(2.0)
        if not ok_this:
            print(f"  [FAIL] {method:4s} {target} -> {last_err}", file=sys.stderr)
            all_ok = False
    return all_ok


def main() -> int:
    parser = argparse.ArgumentParser(description="Print active MindClock temporary Docker URL.")
    parser.add_argument(
        "--compose-file",
        default="services/api/docker-compose.yml",
        help="Path to docker-compose.yml",
    )
    parser.add_argument(
        "--wait",
        type=int,
        default=25,
        help="Seconds to wait for cloudflared to emit the trycloudflare.com URL",
    )
    parser.add_argument(
        "--verify",
        action="store_true",
        help="Verify Web PWA, Godot 4.3 Cafe, API health, and APK download over HTTPS",
    )
    args = parser.parse_args()

    url = fetch_tunnel_url(args.compose_file, args.wait)
    if not url:
        print(
            "Chưa tìm thấy URL tạm trong log container temp-tunnel. "
            "Hãy chạy: docker compose -f services/api/docker-compose.yml up -d temp-tunnel",
            file=sys.stderr,
        )
        return 1

    print(f"TEMP_DOCKER_URL={url}")
    if args.verify and not verify_endpoints(url):
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
