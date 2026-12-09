#!/usr/bin/env python3
"""Preflight readiness check for MindClock Full-Stack Self-Hosting (Android API + iOS/Web PWA + Godot 4.3)."""

from __future__ import annotations

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]


def check_dockerfile(rel_path: str) -> list[str]:
    errors: list[str] = []
    path = ROOT / rel_path
    if not path.is_file():
        return [f"Missing Dockerfile: {rel_path}"]
    text = path.read_text(encoding="utf-8")
    if text.count("FROM ") < 2:
        errors.append(f"{rel_path}: must use multi-stage build (>= 2 FROM stages)")
    if "USER " not in text:
        errors.append(f"{rel_path}: must run under non-root USER")
    if "HEALTHCHECK" not in text:
        errors.append(f"{rel_path}: must define HEALTHCHECK")
    return errors


def main() -> int:
    failures: list[str] = []

    for df in (
        "services/api/Dockerfile",
        "services/ios_web_api/Dockerfile",
        "apps/ios-pwa/Dockerfile",
    ):
        failures.extend(check_dockerfile(df))

    compose_path = ROOT / "deploy/selfhost/docker-compose.selfhost.yml"
    if not compose_path.is_file():
        failures.append("Missing deploy/selfhost/docker-compose.selfhost.yml")
    else:
        c_txt = compose_path.read_text(encoding="utf-8")
        for svc in ("postgres:", "redis:", "api:", "ios-web-api:", "ios-pwa:"):
            if f"  {svc}" not in c_txt:
                failures.append(f"docker-compose.selfhost.yml missing service {svc}")
        if "${USERPROFILE}" in c_txt:
            failures.append("docker-compose.selfhost.yml must not depend on Windows-only ${USERPROFILE}")
        if c_txt.count("LOCAL_AUTH_JWT_SECRET") < 2:
            failures.append("LOCAL_AUTH_JWT_SECRET must be wired to both api and ios-web-api")
        if "https://mindclock.online" not in c_txt:
            failures.append("docker-compose.selfhost.yml must default to https://mindclock.online")

    env_example = ROOT / "deploy/selfhost/.env.selfhost.example"
    if not env_example.is_file():
        failures.append("Missing deploy/selfhost/.env.selfhost.example")

    nginx_conf = ROOT / "apps/ios-pwa/nginx.conf"
    if not nginx_conf.is_file():
        failures.append("Missing apps/ios-pwa/nginx.conf")
    else:
        n_txt = nginx_conf.read_text(encoding="utf-8")
        for route in ("location /api/", "location /ws/", "location /v1/", "location /godot-cafe/", "location /download/"):
            if route not in n_txt:
                failures.append(f"apps/ios-pwa/nginx.conf missing {route}")

    godot_index = ROOT / "game_godot/build/web/index.html"
    godot_pcks = list((ROOT / "game_godot/build/web").glob("*.pck")) if godot_index.parent.is_dir() else []
    if not godot_index.is_file() or not godot_pcks:
        failures.append("Godot 4.3 WebGL2 export missing in game_godot/build/web (run python scripts/build_godot_cafe.py)")

    apk_file = ROOT / "dist/apk/mindclock-android.apk"
    if not apk_file.is_file() or apk_file.stat().st_size < 1_000_000:
        failures.append("Android Release APK missing in dist/apk/mindclock-android.apk")

    migrations = sorted((ROOT / "services/api/alembic/versions").glob("*.py"))
    if len(migrations) < 17:
        failures.append(f"Expected >= 17 Alembic migrations, found {len(migrations)}")

    if failures:
        print("HOSTING_READINESS_FAILED:")
        for item in failures:
            print(f"  - {item}")
        return 1

    print("HOSTING_READINESS_OK")
    print(f"  - Dockerfiles: 3/3 multi-stage, non-root, healthchecked")
    print(f"  - Alembic migrations: {len(migrations)} versions ready")
    print(f"  - Godot 4.3 WebGL2 bundle: ready ({godot_pcks[0].name})")
    print(f"  - Android APK download artifact: ready ({apk_file.stat().st_size:,} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
