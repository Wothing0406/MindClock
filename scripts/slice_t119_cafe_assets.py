"""Slice T119 generated Cafe Menu Order, UI frames, items, and profile badges with clean RGBA alpha."""
from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
from typing import Iterable

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parents[1]
APP_CAFE_V2 = REPO_ROOT / "app" / "assets" / "cafe_v2"
T101_CAFE_V2 = REPO_ROOT / "assets" / "cafe_v2"

ARTIFACT_DIR = Path(
    r"C:\Users\QuangDev\.gemini\antigravity\brain\cdbf2504-88e3-4ece-8fb8-362b8f02d781"
)

SHEETS = {
    "ui_frames": ARTIFACT_DIR / "mindclock_ui_frames_sheet_1796341017366.jpg",
    "battle_ui_frames": ARTIFACT_DIR / "rpg_battle_ui_frames_sheet_v2_1796342054403.jpg",
    "cafe_order_items": ARTIFACT_DIR / "vietnamese_cafe_menu_icons_1796341019050.jpg",
    "arena_items": ARTIFACT_DIR / "mindclock_rpg_icons_sheet_v2_1796341039226.jpg",
    "badges": ARTIFACT_DIR / "achievement_crest_medallions_sheet_1796341058716.jpg",
}

UI_FRAME_SLUGS = [
    "menu-order-board-frame",
    "dialogue-box-frame",
    "boss-hud-frame",
    "order-card-frame",
]

BATTLE_UI_FRAME_SLUGS = [
    "victory-banner-frame",
    "stage-clear-frame",
    "defeat-banner-frame",
    "match-vs-crest",
]

CAFE_ORDER_ITEM_SLUGS = [
    "ca-phe-sua-da",
    "tra-dao-cam-sa",
    "soda-viet-quat",
    "banh-mi-cafe",
    "tiramisu-cup",
    "combo-morning-tray",
    "order-receipt-ticket",
    "barista-service-bell",
]

ARENA_ITEM_SLUGS = [
    "morning-alarm-clock",
    "logic-quiz-card",
    "cyan-defense-rune",
    "mindcoin-double-stack",
    "duel-challenge-ticket",
    "hint-feather-quill",
    "bronze-challenge-scroll",
    "sunrise-elixir-cup",
]

BADGE_SLUGS = [
    "tan_binh",
    "tho_san_binh_minh",
    "hoc_ba_chuyen_sau",
    "chien_than_ngat_quang",
    "cao_thu_giai_de",
    "huyen_thoai_hoc_ba",
]


def split_grid(image: Image.Image, cols: int, rows: int) -> list[Image.Image]:
    w, h = image.size
    tiles: list[Image.Image] = []
    for r in range(rows):
        y0 = round(r * h / rows)
        y1 = round((r + 1) * h / rows)
        for c in range(cols):
            x0 = round(c * w / cols)
            x1 = round((c + 1) * w / cols)
            tiles.append(image.crop((x0, y0, x1, y1)))
    return tiles


def remove_white_bg_rgba(
    tile: Image.Image,
    *,
    white_thresh: int = 232,
    strip_interior_pockets_min_area: int = 0,
    max_side: int | None = 256,
    square_pad: bool = False,
) -> Image.Image:
    rgb = np.array(tile.convert("RGB"))
    # Near-white + low saturation mask avoids punching through pastel interiors.
    brightness_ok = np.min(rgb, axis=2) >= white_thresh
    chroma = np.max(rgb, axis=2).astype(np.int16) - np.min(rgb, axis=2).astype(np.int16)
    candidate = brightness_ok & (chroma <= 24)
    h, w = candidate.shape

    bg_mask = np.zeros((h, w), dtype=bool)
    queue: deque[tuple[int, int]] = deque()
    for x in range(w):
        if candidate[0, x] and not bg_mask[0, x]:
            bg_mask[0, x] = True
            queue.append((0, x))
        if candidate[h - 1, x] and not bg_mask[h - 1, x]:
            bg_mask[h - 1, x] = True
            queue.append((h - 1, x))
    for y in range(h):
        if candidate[y, 0] and not bg_mask[y, 0]:
            bg_mask[y, 0] = True
            queue.append((y, 0))
        if candidate[y, w - 1] and not bg_mask[y, w - 1]:
            bg_mask[y, w - 1] = True
            queue.append((y, w - 1))

    while queue:
        cy, cx = queue.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1),
                       (cy - 1, cx - 1), (cy - 1, cx + 1), (cy + 1, cx - 1), (cy + 1, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and candidate[ny, nx] and not bg_mask[ny, nx]:
                bg_mask[ny, nx] = True
                queue.append((ny, nx))

    if strip_interior_pockets_min_area > 0:
        visited = bg_mask.copy()
        for sy in range(h):
            for sx in range(w):
                if candidate[sy, sx] and not visited[sy, sx]:
                    comp: list[tuple[int, int]] = [(sy, sx)]
                    visited[sy, sx] = True
                    q = deque([(sy, sx)])
                    while q:
                        cy, cx = q.popleft()
                        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                            if 0 <= ny < h and 0 <= nx < w and candidate[ny, nx] and not visited[ny, nx]:
                                visited[ny, nx] = True
                                comp.append((ny, nx))
                                q.append((ny, nx))
                    if len(comp) >= strip_interior_pockets_min_area:
                        ys, xs = zip(*comp)
                        mean_rgb = np.mean(rgb[list(ys), list(xs)], axis=0)
                        if np.min(mean_rgb) >= 242:
                            bg_mask[list(ys), list(xs)] = True

    # Defringe 1px JPEG white halo sitting immediately adjacent to dark ink outlines.
    bg_img = Image.fromarray((bg_mask.astype(np.uint8) * 255), mode="L")
    dilated_bg = np.array(bg_img.filter(ImageFilter.MaxFilter(3))) > 128
    edge_ring = dilated_bg & (~bg_mask)
    bright_ring = edge_ring & (np.min(rgb, axis=2) >= 205) & (chroma <= 32)
    alpha = np.where(bg_mask, 0, np.where(bright_ring, 90, 255)).astype(np.uint8)

    # Remove tiny isolated dust specks (<= 16px) so tight cropping stays centered.
    fg = alpha > 20
    fg_seen = np.zeros_like(fg)
    for sy in range(h):
        for sx in range(w):
            if fg[sy, sx] and not fg_seen[sy, sx]:
                comp: list[tuple[int, int]] = [(sy, sx)]
                fg_seen[sy, sx] = True
                q = deque([(sy, sx)])
                while q:
                    cy, cx = q.popleft()
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1),
                                   (cy - 1, cx - 1), (cy - 1, cx + 1), (cy + 1, cx - 1), (cy + 1, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not fg_seen[ny, nx]:
                            fg_seen[ny, nx] = True
                            comp.append((ny, nx))
                            q.append((ny, nx))
                if len(comp) <= 16:
                    ys, xs = zip(*comp)
                    alpha[list(ys), list(xs)] = 0

    rgba = Image.fromarray(np.dstack((rgb, alpha)), "RGBA")
    bbox = rgba.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox()
    if bbox is None:
        raise ValueError("Empty alpha bounding box after background removal")
    cropped = rgba.crop(bbox)

    if max_side is not None:
        cw, ch = cropped.size
        scale = min(max_side / max(1, cw), max_side / max(1, ch))
        if scale < 1.0 or (not square_pad and max(cw, ch) > max_side):
            nw = max(1, round(cw * scale))
            nh = max(1, round(ch * scale))
            cropped = cropped.resize((nw, nh), Image.Resampling.LANCZOS)

    if square_pad and max_side is not None:
        pad = 6
        target_inner = max_side - 2 * pad
        cw, ch = cropped.size
        scale = min(target_inner / cw, target_inner / ch)
        nw = max(1, round(cw * scale))
        nh = max(1, round(ch * scale))
        resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (max_side, max_side), (0, 0, 0, 0))
        canvas.paste(resized, ((max_side - nw) // 2, (max_side - nh) // 2), resized)
        return canvas

    return cropped


def save_scaled_frame(img: Image.Image, target: Path, size: tuple[int, int]) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    resized = img.resize(size, Image.Resampling.LANCZOS)
    resized.save(target, format="PNG", optimize=True)


def build_contact_sheet(entries: Iterable[tuple[str, Path]], out_path: Path) -> None:
    items = list(entries)
    cols = 4
    rows = max(1, (len(items) + cols - 1) // cols)
    cell_w, cell_h = 220, 140
    board = Image.new("RGBA", (cols * cell_w, rows * cell_h), (16, 26, 48, 255))
    draw = ImageDraw.Draw(board)
    for idx, (label, path) in enumerate(items):
        r, c = divmod(idx, cols)
        x0, y0 = c * cell_w, r * cell_h
        draw.rectangle([x0 + 4, y0 + 4, x0 + cell_w - 4, y0 + cell_h - 4], outline=(52, 72, 110, 255))
        im = Image.open(path).convert("RGBA")
        im.thumbnail((cell_w - 24, cell_h - 38), Image.Resampling.LANCZOS)
        px = x0 + (cell_w - im.width) // 2
        py = y0 + 10 + (cell_h - 38 - im.height) // 2
        board.paste(im, (px, py), im)
        draw.text((x0 + 10, y0 + cell_h - 22), label[:26], fill=(244, 185, 95, 255))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    board.save(out_path, format="PNG")


def run(preview_path: Path | None = None) -> list[tuple[str, Path]]:
    saved: list[tuple[str, Path]] = []

    ui_dir = APP_CAFE_V2 / "ui"
    items_dir = APP_CAFE_V2 / "items"
    badges_dir = APP_CAFE_V2 / "badges"
    ui_dir.mkdir(parents=True, exist_ok=True)
    items_dir.mkdir(parents=True, exist_ok=True)
    badges_dir.mkdir(parents=True, exist_ok=True)

    # 1. UI Frames (2x2)
    ui_tiles = split_grid(Image.open(SHEETS["ui_frames"]), 2, 2)
    ui_outputs: dict[str, Image.Image] = {}
    for slug, tile in zip(UI_FRAME_SLUGS, ui_tiles):
        frame_rgba = remove_white_bg_rgba(tile, white_thresh=232, max_side=640, square_pad=False)
        out = ui_dir / f"{slug}.png"
        frame_rgba.save(out, format="PNG", optimize=True)
        ui_outputs[slug] = frame_rgba
        saved.append((f"ui/{slug}", out))

    # 1b. T120 Victory / Stage Clear / Defeat / Match VS Crest (2x2)
    battle_tiles = split_grid(Image.open(SHEETS["battle_ui_frames"]), 2, 2)
    for slug, tile in zip(BATTLE_UI_FRAME_SLUGS, battle_tiles):
        is_crest = slug == "match-vs-crest"
        frame_rgba = remove_white_bg_rgba(
            tile,
            white_thresh=232,
            strip_interior_pockets_min_area=350 if is_crest else 0,
            max_side=256 if is_crest else 640,
            square_pad=is_crest,
        )
        out = ui_dir / f"{slug}.png"
        frame_rgba.save(out, format="PNG", optimize=True)
        ui_outputs[slug] = frame_rgba
        saved.append((f"ui/{slug}", out))

    # Upgrade T101 UI runtime placeholders so zero ~200B stubs remain.
    for style_dir, frame_slug in [
        ("default_cafe", "dialogue-box-frame"),
        ("ong_hoa_warm", "order-card-frame"),
        ("khoa_it_dark", "boss-hud-frame"),
    ]:
        for frame_name in ("talk-0.png", "talk-1.png"):
            target = T101_CAFE_V2 / "ui" / "dialogue_runtime" / style_dir / "frames" / frame_name
            if target.exists():
                save_scaled_frame(ui_outputs[frame_slug], target, (256, 84))
    for frame_name in ("idle.png", "flash.png"):
        t_boss = T101_CAFE_V2 / "ui" / "runtime" / "boss_hp_frame" / "frames" / frame_name
        if t_boss.exists():
            save_scaled_frame(ui_outputs["boss-hud-frame"], t_boss, (256, 76))
        t_team = T101_CAFE_V2 / "ui" / "runtime" / "team_shield_frame" / "frames" / frame_name
        if t_team.exists():
            save_scaled_frame(ui_outputs["menu-order-board-frame"], t_team, (256, 76))

    # 2. Cafe Order Menu Items (4x2)
    cafe_tiles = split_grid(Image.open(SHEETS["cafe_order_items"]), 4, 2)
    for slug, tile in zip(CAFE_ORDER_ITEM_SLUGS, cafe_tiles):
        icon = remove_white_bg_rgba(tile, white_thresh=232, max_side=192, square_pad=True)
        out = items_dir / f"{slug}.png"
        icon.save(out, format="PNG", optimize=True)
        saved.append((f"item/{slug}", out))

    # 3. Arena Challenge Items (4x2)
    arena_tiles = split_grid(Image.open(SHEETS["arena_items"]), 4, 2)
    for slug, tile in zip(ARENA_ITEM_SLUGS, arena_tiles):
        icon = remove_white_bg_rgba(tile, white_thresh=232, max_side=192, square_pad=True)
        out = items_dir / f"{slug}.png"
        icon.save(out, format="PNG", optimize=True)
        saved.append((f"item/{slug}", out))

    # 4. 6 Profile Achievement Badges (3x2)
    badge_tiles = split_grid(Image.open(SHEETS["badges"]), 3, 2)
    for slug, tile in zip(BADGE_SLUGS, badge_tiles):
        # Badge #6 has negative-space interior gaps inside the laurel wreath.
        interior_area = 2500 if slug == "huyen_thoai_hoc_ba" else 0
        badge = remove_white_bg_rgba(
            tile,
            white_thresh=232,
            strip_interior_pockets_min_area=interior_area,
            max_side=192,
            square_pad=True,
        )
        out = badges_dir / f"{slug}.png"
        badge.save(out, format="PNG", optimize=True)
        saved.append((f"badge/{slug}", out))
        for frame_name in ("badge-idle.png", "badge-glint.png"):
            t101_badge = T101_CAFE_V2 / "badges" / "runtime" / slug / "frames" / frame_name
            if t101_badge.exists():
                badge.resize((128, 128), Image.Resampling.LANCZOS).save(
                    t101_badge, format="PNG", optimize=True
                )

    if preview_path is not None:
        build_contact_sheet(saved, preview_path)

    return saved


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", type=Path, default=None)
    args = parser.parse_args()
    saved = run(args.preview)
    min_bytes = min(p.stat().st_size for _, p in saved)
    print(f"Sliced {len(saved)} RGBA assets (min size: {min_bytes} bytes)")


if __name__ == "__main__":
    main()
