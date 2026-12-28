"""Build, author scenes, headless-test, and export MindClock's Godot 4.3 Game Cafe."""

from __future__ import annotations

import argparse
import gzip
from pathlib import Path
import os
import shutil
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
GAME_DIR = ROOT / "game_godot"
APP_CAFE_ASSETS = ROOT / "app" / "assets" / "cafe_v2"
ROOT_CAFE_ASSETS = ROOT / "assets" / "cafe_v2"
BOSS_BALANCE_CANONICAL = ROOT / "services" / "api" / "app" / "data" / "boss_balance_config.json"
ANDROID_GODOT_ASSETS = ROOT / "app" / "android" / "app" / "src" / "main" / "assets" / "godot_cafe"
WEB_BUILD_DIR = GAME_DIR / "build" / "web"
GODOT_MCP_DOWNLOAD = Path(
    r"C:\Users\QuangDev\Downloads\Godot-MCP-dfb53db2644254c6f315a9103a1fe25f21e43cc4"
    r"\Godot-MCP-dfb53db2644254c6f315a9103a1fe25f21e43cc4\addons"
)


def resolve_godot_bin() -> Path:
    candidates = [
        ROOT / ".local-sdk" / "godot" / "Godot_v4.3-stable_win64_console.exe",
        ROOT / ".local-sdk" / "godot" / "Godot_v4.3-stable_win64.exe",
    ]
    for c in candidates:
        if c.is_file():
            return c
    which = shutil.which("godot4") or shutil.which("godot")
    if which:
        return Path(which)
    raise FileNotFoundError("Godot 4.3 executable not found in .local-sdk/godot/ or PATH.")


def ensure_export_templates_linked() -> None:
    local_tpl = ROOT / ".local-sdk" / "godot" / "templates"
    if not local_tpl.is_dir():
        return
    appdata = os.environ.get("APPDATA")
    if not appdata:
        return
    target = Path(appdata) / "Godot" / "export_templates" / "4.3.stable"
    target.mkdir(parents=True, exist_ok=True)
    for item in local_tpl.iterdir():
        dest = target / item.name
        if item.is_file() and not dest.exists():
            shutil.copy2(item, dest)


def sync_addons_and_assets() -> None:
    # 1. Cài đặt Godot-MCP addons (godot_ai + godot_omni) vào game_godot/addons/
    addons_dest = GAME_DIR / "addons"
    if GODOT_MCP_DOWNLOAD.is_dir() and not (addons_dest / "godot_ai" / "plugin.cfg").is_file():
        addons_dest.mkdir(parents=True, exist_ok=True)
        for sub in ("godot_ai", "godot_omni"):
            src_sub = GODOT_MCP_DOWNLOAD / sub
            dst_sub = addons_dest / sub
            if src_sub.is_dir():
                if dst_sub.exists():
                    shutil.rmtree(dst_sub)
                shutil.copytree(src_sub, dst_sub)

    # 2. Đồng bộ nguyên vẹn kho asset cafe_v2 (kèm kho audio & dialogue CC0 ở root assets/cafe_v2)
    dst_cafe = GAME_DIR / "assets" / "cafe_v2"
    shutil.copytree(APP_CAFE_ASSETS, dst_cafe, dirs_exist_ok=True)
    for extra_sub in ("audio", "dialogue"):
        src_extra = ROOT_CAFE_ASSETS / extra_sub
        if src_extra.is_dir():
            shutil.copytree(src_extra, dst_cafe / extra_sub, dirs_exist_ok=True)

    # 2b. Đồng bộ cấu hình cân bằng Boss từ nguồn chuẩn backend sang game_godot/data/
    if BOSS_BALANCE_CANONICAL.is_file():
        godot_data_dir = GAME_DIR / "data"
        godot_data_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(BOSS_BALANCE_CANONICAL, godot_data_dir / "boss_balance_config.json")

    # 3. Font tiếng Việt rõ nét (Roboto Medium Apache-2.0)
    fonts_dir = GAME_DIR / "ui" / "fonts"
    fonts_dir.mkdir(parents=True, exist_ok=True)
    roboto_src = (
        ROOT
        / ".local-sdk"
        / "flutter"
        / "bin"
        / "cache"
        / "artifacts"
        / "material_fonts"
        / "roboto-medium.ttf"
    )
    if roboto_src.is_file():
        shutil.copy2(roboto_src, fonts_dir / "roboto-medium.ttf")
    else:
        win_font = Path(r"C:\Windows\Fonts\segoeui.ttf")
        if win_font.is_file():
            shutil.copy2(win_font, fonts_dir / "roboto-medium.ttf")


def run_godot(godot_bin: Path, args: list[str]) -> str:
    env = os.environ.copy()
    env["GODOT_AI_ALLOW_HEADLESS"] = "1"
    proc = subprocess.run(
        [str(godot_bin), *args],
        cwd=str(GAME_DIR),
        env=env,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=240,
    )
    combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
    if proc.returncode != 0:
        print(combined, file=sys.stderr)
        raise RuntimeError(f"Godot command failed ({proc.returncode}): {args}")
    return combined


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--prepare-only", action="store_true")
    args = parser.parse_args()

    sync_addons_and_assets()
    if args.prepare_only:
        print("Prepared game_godot assets & addons.")
        return 0

    godot_bin = resolve_godot_bin()
    ensure_export_templates_linked()

    print("1/4 Importing Godot 4.3 project resources...")
    run_godot(godot_bin, ["--headless", "--import"])

    print("2/4 Authoring real .tres SpriteFrames & .tscn PackedScenes...")
    out_author = run_godot(godot_bin, ["--headless", "-s", "res://tools/author_scenes.gd"])
    print(out_author.strip())

    # Chạy import nhẹ 1 lượt cho các .tres/.tscn vừa sinh
    run_godot(godot_bin, ["--headless", "--import"])

    print("3/4 Running Godot 4.3 headless gameplay & collision verification...")
    out_test = run_godot(godot_bin, ["--headless", "res://tests/test_runner.tscn"])
    print(out_test.strip())
    if "GODOT_HEADLESS_TEST_PASS" not in out_test:
        raise RuntimeError("Headless test did not emit GODOT_HEADLESS_TEST_PASS")

    print("4/4 Exporting Godot 4.3 WebGL2 bundle (threads=false)...")
    WEB_BUILD_DIR.mkdir(parents=True, exist_ok=True)
    run_godot(godot_bin, ["--headless", "--export-release", "Web", "build/web/index.html"])

    if not (WEB_BUILD_DIR / "index.wasm").is_file() or not (WEB_BUILD_DIR / "index.pck").is_file():
        raise RuntimeError("Web export missing index.wasm or index.pck")

    # Dọn bản .gz cũ trước khi copy sang Android APK assets (tránh đội thêm 11 MB vào APK)
    for stale_gz in WEB_BUILD_DIR.glob("*.gz"):
        stale_gz.unlink(missing_ok=True)
    for stale_android_gz in ANDROID_GODOT_ASSETS.glob("*.gz"):
        stale_android_gz.unlink(missing_ok=True)

    ANDROID_GODOT_ASSETS.mkdir(parents=True, exist_ok=True)
    shutil.copytree(WEB_BUILD_DIR, ANDROID_GODOT_ASSETS, dirs_exist_ok=True)

    # Sinh sẵn bản nén tĩnh .gz cho Nginx gzip_static trên Web/VPS (giảm ~43.4 MB -> ~11 MB qua mạng)
    gz_total = 0
    for asset_name in ("index.wasm", "index.pck", "index.js"):
        raw_file = WEB_BUILD_DIR / asset_name
        if raw_file.is_file():
            gz_file = WEB_BUILD_DIR / f"{asset_name}.gz"
            with raw_file.open("rb") as src_f, gzip.open(gz_file, "wb", compresslevel=6) as dst_f:
                shutil.copyfileobj(src_f, dst_f, length=1024 * 1024)
            gz_total += gz_file.stat().st_size

    total_bytes = sum(f.stat().st_size for f in ANDROID_GODOT_ASSETS.rglob("*") if f.is_file())
    print(
        f"GODOT_WEB_EXPORT_READY files_copied_to_android={ANDROID_GODOT_ASSETS} "
        f"total_mb={total_bytes / (1024 * 1024):.2f} web_gzip_mb={gz_total / (1024 * 1024):.2f}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
