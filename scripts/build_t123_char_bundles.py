"""Build complete generate2dsprite bundles (frames_src, approved, animations, engine_export) for T123 8 characters."""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[1]
APP_CHARS = REPO_ROOT / "app" / "assets" / "cafe_v2" / "characters"
STAGE_CHARS = REPO_ROOT / "assets" / "cafe_v2" / "characters"
MANIFEST_PATH = REPO_ROOT / "assets" / "cafe_v2" / "manifest.json"
SCRIPTS_DIR = REPO_ROOT / ".agents" / "skills" / "generate2dsprite" / "scripts"

TARGET_SLUGS = [
    "ms-vy-anh",
    "chi-trang-hoa",
    "anh-nam-sinh",
    "bac-minh-su",
    "co-ha-dia",
    "coach-an-dgnl",
    "khoi-chuyen-sinh",
    "bao-thach-thuc",
]

POSE_NAMES = [
    "idle-0", "idle-1", "idle-2", "idle-3",
    "walk-0", "walk-1", "walk-2", "walk-3",
    "sit-0", "sit-1",
    "talk-0", "talk-1",
    "cast-0", "cast-1",
    "cheer-0", "cheer-1",
]


def build_clips_manifest() -> dict:
    return {
        "schema": "generate2dsprite.animation_clips.v2",
        "art_source": "host_image",
        "pixel_art": True,
        "sampling": "nearest",
        "body_height_px": 84,
        "anchor_px": [56, 104],
        "shadow": {"rx": 24, "ry": 6, "opacity": 0.28},
        "frames": [{"name": name, "file": f"{name}.png"} for name in POSE_NAMES],
        "clips": {
            "idle": {"frames": ["idle-0", "idle-1", "idle-2", "idle-3"], "ticks": [14, 12, 14, 12], "loop_policy": "cycle", "role": "npc"},
            "walk": {"frames": ["walk-0", "walk-1", "walk-2", "walk-3"], "ticks": [8, 8, 8, 8], "loop_policy": "cycle", "role": "npc"},
            "sit": {"frames": ["sit-0", "sit-1"], "ticks": [22, 22], "loop_policy": "cycle", "role": "npc"},
            "talk_emote": {"frames": ["talk-0", "talk-1", "talk-0", "talk-1"], "ticks": [10, 10, 10, 10], "loop_policy": "cycle", "role": "npc"},
            "cast": {"frames": ["cast-0", "cast-1"], "ticks": [10, 12], "loop_policy": "oneshot", "role": "npc"},
            "cheer": {"frames": ["cheer-0", "cheer-1"], "ticks": [12, 14], "loop_policy": "cycle", "role": "npc"},
        },
        "states": {
            "idle": "idle",
            "walk": "walk",
            "sit": "sit",
            "talk": "talk_emote",
            "cast": "cast",
            "cheer": "cheer",
        },
    }


def build_bundle_for(slug: str) -> None:
    app_dir = APP_CHARS / slug
    if not app_dir.exists():
        raise FileNotFoundError(f"Missing app runtime character directory: {app_dir}")

    for pose in POSE_NAMES:
        fp = app_dir / f"{pose}.png"
        if not fp.exists() or fp.stat().st_size <= 2000:
            raise ValueError(f"Invalid frame {fp}")

    char_root = STAGE_CHARS / slug
    frames_src = char_root / "frames_src"
    approved_dir = char_root / "approved"
    source_dir = char_root / "source"
    anim_dir = char_root / "animations"
    export_dir = char_root / "engine_export"

    frames_src.mkdir(parents=True, exist_ok=True)
    approved_dir.mkdir(parents=True, exist_ok=True)
    source_dir.mkdir(parents=True, exist_ok=True)

    for pose in POSE_NAMES:
        shutil.copy2(app_dir / f"{pose}.png", frames_src / f"{pose}.png")

    clips_json = frames_src / "clips.json"
    clips_json.write_text(json.dumps(build_clips_manifest(), indent=2) + "\n", encoding="utf-8")

    # Approved master_rgba + magenta-keyed master from crisp idle-0 frame
    idle0 = Image.open(app_dir / "idle-0.png").convert("RGBA")
    master_rgba = idle0.resize((448, 448), Image.Resampling.NEAREST)
    master_rgba.save(approved_dir / "master_rgba.png", format="PNG", optimize=True)
    key_bg = Image.new("RGBA", (448, 448), (255, 0, 255, 255))
    key_bg.paste(master_rgba, (0, 0), master_rgba)
    key_bg.convert("RGB").save(approved_dir / "master.png", format="PNG", optimize=True)
    key_bg.convert("RGB").save(source_dir / "master.png", format="PNG", optimize=True)

    def run_with_retry(cmd: list[str], out_target: Path, sentinel: Path) -> None:
        if sentinel.exists():
            return
        for attempt in range(8):
            for stale in char_root.glob(".*.stage-*"):
                shutil.rmtree(stale, ignore_errors=True)
            if out_target.exists():
                shutil.rmtree(out_target, ignore_errors=True)
            res = subprocess.run(cmd, cwd=str(REPO_ROOT))
            if res.returncode == 0 and sentinel.exists():
                return
            time.sleep(1.2)
        raise RuntimeError(f"Failed after retries: {' '.join(cmd)}")

    run_with_retry(
        [
            sys.executable,
            str(SCRIPTS_DIR / "build_animation_clips.py"),
            "--manifest",
            str(clips_json),
            "--output-dir",
            str(anim_dir),
            "--preview-scale",
            "2",
            "--no-reviews",
        ],
        anim_dir,
        anim_dir / "animation-clips.json",
    )
    run_with_retry(
        [
            sys.executable,
            str(SCRIPTS_DIR / "export_engine.py"),
            "--clips",
            str(anim_dir / "animation-clips.json"),
            "--target",
            "all",
            "--output-dir",
            str(export_dir),
            "--sampling",
            "nearest",
        ],
        export_dir,
        export_dir / "engine-export.json",
    )


def update_manifest() -> None:
    if not MANIFEST_PATH.exists():
        return
    data = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    chars = data.get("characters", {})
    target_set = set(TARGET_SLUGS)
    for group_key in ("npcs_service", "npcs_subjects", "playable"):
        entries = chars.get(group_key, [])
        for entry in entries:
            cid = entry.get("id")
            if cid in target_set:
                entry["hostMaster"] = f"characters/{cid}/approved/master_rgba.png"
                entry["hostAnimationClips"] = f"characters/{cid}/animations/animation-clips.json"
                entry["engineExport"] = f"characters/{cid}/engine_export/engine-export.json"
                entry["poses16"] = POSE_NAMES
                entry["status"] = "rig_16_passed_plus_host_master_ready"
    MANIFEST_PATH.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main() -> None:
    for slug in TARGET_SLUGS:
        build_bundle_for(slug)
        print(f"Built full bundle: {slug}")
    update_manifest()
    print(f"Updated manifest: {MANIFEST_PATH}")


if __name__ == "__main__":
    main()
