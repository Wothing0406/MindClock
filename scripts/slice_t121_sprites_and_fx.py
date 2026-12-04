"""Slice T121 8 missing 4x4 character sheets and 3 4x2 FX sheets with clean RGBA alpha."""
from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parents[1]
APP_CAFE_V2 = REPO_ROOT / "app" / "assets" / "cafe_v2"
T101_CAFE_V2 = REPO_ROOT / "assets" / "cafe_v2"

ARTIFACT_DIR = Path(
    r"C:\Users\QuangDev\.gemini\antigravity\brain\cdbf2504-88e3-4ece-8fb8-362b8f02d781"
)

CHAR_SHEETS = {
    "ms-vy-anh": ARTIFACT_DIR / "ms_vy_sprite_sheet_v3_1796343043029.jpg",
    "chi-trang-hoa": ARTIFACT_DIR / "chi_trang_chemist_sprite_sheet_final_1796343040451.jpg",
    "anh-nam-sinh": ARTIFACT_DIR / "anh_nam_sprite_sheet_4x4_1796343023680.jpg",
    "bac-minh-su": ARTIFACT_DIR / "bac_minh_sprite_sheet_v3_1796343052202.jpg",
    "co-ha-dia": ARTIFACT_DIR / "co_ha_sprite_sheet_v3_1796343079665.jpg",
    "coach-an-dgnl": ARTIFACT_DIR / "coach_an_spritesheet_v2_1796343064406.jpg",
    "khoi-chuyen-sinh": ARTIFACT_DIR / "khoi_chuyen_sinh_sprite_sheet_1796343049215.jpg",
    "bao-thach-thuc": ARTIFACT_DIR / "bao_thach_thuc_sprite_sheet_v3_1796343094383.jpg",
}

CHAR_POSE_NAMES = [
    "idle-0", "idle-1", "idle-2", "idle-3",
    "walk-0", "walk-1", "walk-2", "walk-3",
    "sit-0", "sit-1", "talk-0", "talk-1",
    "cast-0", "cast-1", "cheer-0", "cheer-1",
]

FX_SHEETS = [
    (
        ARTIFACT_DIR / "battle_vfx_spritesheet_1796343014046.jpg",
        ["slash_teal", "counter_amber"],
    ),
    (
        ARTIFACT_DIR / "rpg_vfx_spritesheet_v2_1796343042087.jpg",
        ["heal_emerald", "victory_burst"],
    ),
    (
        ARTIFACT_DIR / "cozy_aura_footstep_fx_sheet_1796343026340.jpg",
        ["focus_halo", "walk_dust"],
    ),
]


def key_white_cell(cell_img: Image.Image, cell_w: int, cell_h: int, pad: int = 8) -> Image.Image:
    """Remove border-connected white background and drop edge bleed belonging to neighbor cells."""
    rgb = np.array(cell_img.convert("RGB"))
    h, w, _ = rgb.shape
    brightness_ok = np.min(rgb, axis=2) >= 230
    chroma = np.max(rgb, axis=2).astype(np.int16) - np.min(rgb, axis=2).astype(np.int16)
    candidate = brightness_ok & (chroma <= 26)

    bg_mask = np.zeros((h, w), dtype=bool)
    queue: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if candidate[y, x] and not bg_mask[y, x]:
                bg_mask[y, x] = True
                queue.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if candidate[y, x] and not bg_mask[y, x]:
                bg_mask[y, x] = True
                queue.append((y, x))

    while queue:
        cy, cx = queue.popleft()
        for ny, nx in (
            (cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1),
            (cy - 1, cx - 1), (cy - 1, cx + 1), (cy + 1, cx - 1), (cy + 1, cx + 1),
        ):
            if 0 <= ny < h and 0 <= nx < w and candidate[ny, nx] and not bg_mask[ny, nx]:
                bg_mask[ny, nx] = True
                queue.append((ny, nx))

    bg_img = Image.fromarray((bg_mask.astype(np.uint8) * 255), mode="L")
    dilated_bg = np.array(bg_img.filter(ImageFilter.MaxFilter(3))) > 128
    edge_ring = dilated_bg & (~bg_mask)
    bright_ring = edge_ring & (np.min(rgb, axis=2) >= 202) & (chroma <= 32)
    alpha = np.where(bg_mask, 0, np.where(bright_ring, 90, 255)).astype(np.uint8)

    # Keep only foreground components whose centroid belongs inside the unpadded core cell.
    fg = alpha > 20
    seen = np.zeros_like(fg)
    keep_mask = np.zeros_like(fg)
    inner_x0, inner_x1 = pad, w - pad
    inner_y0, inner_y1 = pad, h - pad
    comps: list[tuple[int, float, float, list[int], list[int]]] = []
    for sy in range(h):
        for sx in range(w):
            if fg[sy, sx] and not seen[sy, sx]:
                ys_list: list[int] = [sy]
                xs_list: list[int] = [sx]
                seen[sy, sx] = True
                q = deque([(sy, sx)])
                while q:
                    cy, cx = q.popleft()
                    for ny, nx in (
                        (cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1),
                        (cy - 1, cx - 1), (cy - 1, cx + 1), (cy + 1, cx - 1), (cy + 1, cx + 1),
                    ):
                        if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            ys_list.append(ny)
                            xs_list.append(nx)
                            q.append((ny, nx))
                area = len(ys_list)
                if area >= 12:
                    mx = float(sum(xs_list)) / area
                    my = float(sum(ys_list)) / area
                    comps.append((area, mx, my, ys_list, xs_list))

    if comps:
        # Largest component near cell center is primary body; keep secondary sparkles/props inside core cell.
        comps.sort(key=lambda c: c[0], reverse=True)
        for idx, (area, mx, my, ys_list, xs_list) in enumerate(comps):
            in_core = (inner_x0 + 4 <= mx <= inner_x1 - 4) and (inner_y0 + 2 <= my <= inner_y1 - 2)
            if idx == 0 or in_core:
                keep_mask[ys_list, xs_list] = True

    alpha = np.where(keep_mask, alpha, 0).astype(np.uint8)
    rgba = Image.fromarray(np.dstack((rgb, alpha)), "RGBA")
    return rgba


def process_character(slug: str, sheet_path: Path) -> list[Path]:
    sheet = Image.open(sheet_path).convert("RGB")
    sw, sh = sheet.size
    cell_w = sw / 4.0
    cell_h = sh / 4.0
    pad = 6

    raw_frames: list[Image.Image] = []
    for idx in range(16):
        r, c = divmod(idx, 4)
        x0 = max(0, round(c * cell_w) - pad)
        y0 = max(0, round(r * cell_h) - pad)
        x1 = min(sw, round((c + 1) * cell_w) + pad)
        y1 = min(sh, round((r + 1) * cell_h) + pad)
        crop = sheet.crop((x0, y0, x1, y1))
        rgba = key_white_cell(crop, round(cell_w), round(cell_h), pad=pad)
        bbox = rgba.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox()
        if bbox is None:
            raise ValueError(f"{slug} frame {idx} has empty alpha")
        raw_frames.append(rgba.crop(bbox))

    # Match existing cafe_v2 character geometry: 112x112 RGBA, hero height ~84px anchored at y=104.
    ref_h = max(1, raw_frames[0].height)
    ref_w = max(1, raw_frames[0].width)
    scale = min(84.0 / ref_h, 88.0 / ref_w)

    out_dir = APP_CAFE_V2 / "characters" / slug
    out_dir.mkdir(parents=True, exist_ok=True)
    # Remove stale single-file placeholder or old naming cleanly before writing all 16 frames.
    out_paths: list[Path] = []
    for idx, pose_name in enumerate(CHAR_POSE_NAMES):
        frame = raw_frames[idx]
        nw = max(1, min(104, round(frame.width * scale)))
        nh = max(1, min(100, round(frame.height * scale)))
        resized = frame.resize((nw, nh), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (112, 112), (0, 0, 0, 0))
        px = (112 - nw) // 2
        py = 104 - nh
        canvas.paste(resized, (px, max(2, py)), resized)
        out = out_dir / f"{pose_name}.png"
        canvas.save(out, format="PNG", optimize=True)
        out_paths.append(out)
    return out_paths


def key_black_fx_cell(tile: Image.Image, target_size: int = 128) -> Image.Image:
    """Convert pure #000000 additive VFX cell into un-premultiplied luminous RGBA."""
    rgb = np.array(tile.convert("RGB"), dtype=np.float32)
    val = np.max(rgb, axis=2)

    low, high = 14.0, 96.0
    alpha_f = np.clip((val - low) / (high - low), 0.0, 1.0)
    alpha_f = np.where(val <= low, 0.0, alpha_f)

    safe_alpha = np.maximum(alpha_f, 0.06)[..., None]
    unpremult = np.where(alpha_f[..., None] > 0.0, np.clip(rgb / safe_alpha, 0.0, 255.0), 0.0)
    alpha_u8 = np.round(alpha_f * 255.0).astype(np.uint8)
    rgb_u8 = np.round(unpremult).astype(np.uint8)

    rgba = Image.fromarray(np.dstack((rgb_u8, alpha_u8)), "RGBA")
    bbox = rgba.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox()
    if bbox is None:
        raise ValueError("Empty alpha FX frame")
    cropped = rgba.crop(bbox)
    cw, ch = cropped.size
    inner = target_size - 12
    scale = min(inner / max(1, cw), inner / max(1, ch))
    nw = max(1, round(cw * scale))
    nh = max(1, round(ch * scale))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    canvas.paste(resized, ((target_size - nw) // 2, (target_size - nh) // 2), resized)
    return canvas


def process_fx(preview_path: Path | None = None) -> tuple[list[Path], list[Path]]:
    char_samples: list[tuple[str, Path]] = []
    all_chars: list[Path] = []
    for slug, path in CHAR_SHEETS.items():
        outs = process_character(slug, path)
        all_chars.extend(outs)
        char_samples.append((f"{slug}/idle", outs[0]))
        char_samples.append((f"{slug}/walk", outs[5]))
        char_samples.append((f"{slug}/sit", outs[8]))
        char_samples.append((f"{slug}/cast", outs[12]))

    all_fx: list[Path] = []
    fx_samples: list[tuple[str, Path]] = []
    for sheet_path, row_names in FX_SHEETS:
        sheet = Image.open(sheet_path).convert("RGB")
        sw, sh = sheet.size
        for r, fx_name in enumerate(row_names):
            y0 = round(r * sh / 2)
            y1 = round((r + 1) * sh / 2)
            out_dir = APP_CAFE_V2 / "fx" / fx_name
            out_dir.mkdir(parents=True, exist_ok=True)
            for c in range(4):
                x0 = round(c * sw / 4)
                x1 = round((c + 1) * sw / 4)
                fx_img = key_black_fx_cell(sheet.crop((x0, y0, x1, y1)), target_size=128)
                out = out_dir / f"fx-{c}.png"
                fx_img.save(out, format="PNG", optimize=True)
                all_fx.append(out)
                fx_samples.append((f"fx/{fx_name}-{c}", out))

            # Mirror slash_teal & counter_amber into assets/cafe_v2/fx/runtime stubs.
            mirror_map = {
                "slash_teal": T101_CAFE_V2 / "fx" / "runtime" / "team_combo_teal" / "frames",
                "counter_amber": T101_CAFE_V2 / "fx" / "runtime" / "boss_counter_amber" / "frames",
            }
            if fx_name in mirror_map and mirror_map[fx_name].exists():
                for c in range(4):
                    src = out_dir / f"fx-{c}.png"
                    dst = mirror_map[fx_name] / f"fx-{c}.png"
                    Image.open(src).resize((64, 64), Image.Resampling.LANCZOS).save(
                        dst, format="PNG", optimize=True
                    )

    if preview_path is not None:
        entries = char_samples + fx_samples
        cols = 4
        rows = max(1, (len(entries) + cols - 1) // cols)
        cw, ch = 160, 148
        board = Image.new("RGBA", (cols * cw, rows * ch), (16, 26, 48, 255))
        draw = ImageDraw.Draw(board)
        for idx, (label, path) in enumerate(entries):
            r, c = divmod(idx, cols)
            x0, y0 = c * cw, r * ch
            draw.rectangle([x0 + 3, y0 + 3, x0 + cw - 3, y0 + ch - 3], outline=(48, 66, 102, 255))
            im = Image.open(path).convert("RGBA")
            im.thumbnail((112, 112), Image.Resampling.LANCZOS)
            board.paste(im, (x0 + (cw - im.width) // 2, y0 + 8), im)
            draw.text((x0 + 8, y0 + ch - 22), label[:21], fill=(244, 185, 95, 255))
        preview_path.parent.mkdir(parents=True, exist_ok=True)
        board.save(preview_path, format="PNG")

    return all_chars, all_fx


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", type=Path, default=None)
    args = parser.parse_args()
    chars, fxs = process_fx(args.preview)
    min_c = min(p.stat().st_size for p in chars)
    min_f = min(p.stat().st_size for p in fxs)
    print(f"Sliced {len(chars)} character frames (min {min_c} B) + {len(fxs)} FX frames (min {min_f} B)")


if __name__ == "__main__":
    main()
