"""Post step for Walt's valley map (tools/blender/valley_map.py): turns the
diorama renders into an old paper map and cuts out the overlays.

Runs with the system Python (Pillow, NumPy), not inside Blender:
  python tools/blender/valley_map_post.py <render dir>

Writes:
  assets/ui/map/valley_base.png              the map
  assets/ui/map/overlays/<name>.png          overlay pieces (finished projects, outpost levels)
  data/region/valley_overlays.json           where each piece goes, in map pixels
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "ui", "map")
PAPER = np.array([0.93, 0.87, 0.74])
INK = (74, 56, 40)


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255.0


def paper_noise(shape, seed=1974):
    """Fine grain plus soft blotches, the same for every image."""
    rng = np.random.default_rng(seed)
    height, width = shape[:2]
    grain = rng.normal(0.0, 1.0, (height, width)).astype(np.float32)
    blotch_small = rng.normal(0.0, 1.0, (height // 16 + 1, width // 16 + 1)).astype(np.float32)
    blotches = np.asarray(Image.fromarray(((blotch_small * 0.5 + 0.5).clip(0, 1) * 255).astype(np.uint8))
                          .resize((width, height), Image.BICUBIC), dtype=np.float32) / 255.0 - 0.5
    return grain, blotches


def ink_edges(rgb):
    luminance = Image.fromarray((rgb.mean(axis=2) * 255).astype(np.uint8))
    edges = np.asarray(luminance.filter(ImageFilter.FIND_EDGES), dtype=np.float32) / 255.0
    edges = np.clip((edges - 0.07) * 5.0, 0.0, 1.0)
    softened = Image.fromarray((edges * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
    return np.asarray(softened, dtype=np.float32) / 255.0


def stylise(rgb, grain, blotches):
    height, width = rgb.shape[:2]
    # Towards the paper colour, a little warmer and flatter.
    out = rgb * 0.8 + PAPER * 0.2
    out = out * np.array([1.02, 1.0, 0.94])
    out = out * (1.0 - 0.42 * ink_edges(rgb)[..., None])
    out = out * (1.0 + grain[..., None] * 0.02 + blotches[..., None] * 0.04)
    # Faded, darker rim like an old sheet.
    y, x = np.mgrid[0:height, 0:width]
    dx = np.abs(x / (width - 1) - 0.5) * 2.0
    dy = np.abs(y / (height - 1) - 0.5) * 2.0
    rim = np.clip(np.maximum(dx, dy) - 0.82, 0.0, 1.0) / 0.18
    out = out * (1.0 - 0.22 * rim[..., None] ** 1.5)
    return np.clip(out, 0.0, 1.0)


def compass(image):
    draw = ImageDraw.Draw(image, "RGBA")
    width, height = image.size
    cx, cy, r = width - 120, height - 125, 62
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=INK + (200,), width=3)
    draw.ellipse((cx - r + 9, cy - r + 9, cx + r - 9, cy + r - 9), outline=INK + (120,), width=1)
    for angle, length, fill in ((0, 1.0, INK), (90, 0.72, (150, 60, 35)), (180, 0.72, INK), (270, 0.72, INK),
                                (45, 0.45, INK), (135, 0.45, INK), (225, 0.45, INK), (315, 0.45, INK)):
        rad = math.radians(angle - 90)
        tip = (cx + math.cos(rad) * r * length, cy + math.sin(rad) * r * length)
        side = math.radians(angle)
        half = 9 if length > 0.5 else 6
        left = (cx + math.cos(side) * half, cy + math.sin(side) * half)
        right = (cx - math.cos(side) * half, cy - math.sin(side) * half)
        colour = (150, 60, 35) if angle == 0 else fill
        draw.polygon([tip, left, (cx, cy), right], fill=colour + (230,))
    draw.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=(236, 222, 190, 255), outline=INK + (255,))
    # "N" above the needle, drawn as strokes (no font file needed).
    nx, ny = cx, cy - r - 22
    draw.line([(nx - 8, ny + 9), (nx - 8, ny - 9), (nx + 8, ny + 9), (nx + 8, ny - 9)], fill=INK + (255,), width=3)


def main():
    render_dir = sys.argv[1]
    base_raw = load(os.path.join(render_dir, "base.png"))
    grain, blotches = paper_noise(base_raw.shape)
    os.makedirs(os.path.join(OUT_DIR, "overlays"), exist_ok=True)
    base = Image.fromarray((stylise(base_raw, grain, blotches) * 255).astype(np.uint8))
    compass(base)
    base.save(os.path.join(OUT_DIR, "valley_base.png"), optimize=True)
    rects = {}
    for file_name in sorted(os.listdir(render_dir)):
        name, extension = os.path.splitext(file_name)
        if extension != ".png" or name == "base":
            continue
        raw = load(os.path.join(render_dir, file_name))
        difference = np.abs(raw - base_raw).max(axis=2)
        mask = np.clip((difference - 0.02) * 12.0, 0.0, 1.0)
        mask_image = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)) \
            .filter(ImageFilter.GaussianBlur(1.2))
        box = mask_image.getbbox()
        if box is None:
            print("empty overlay", name)
            continue
        styled = Image.fromarray((stylise(raw, grain, blotches) * 255).astype(np.uint8)).convert("RGBA")
        styled.putalpha(mask_image)
        styled.crop(box).save(os.path.join(OUT_DIR, "overlays", name + ".png"), optimize=True)
        rects[name] = [box[0], box[1], box[2] - box[0], box[3] - box[1]]
        print("overlay", name, rects[name])
    with open(os.path.join(ROOT, "data", "region", "valley_overlays.json"), "w", encoding="utf-8") as handle:
        json.dump({"_comment": "Written by tools/blender/valley_map_post.py: overlay pieces in map pixels "
                   "[x, y, w, h] on assets/ui/map/valley_base.png.", "size": list(base.size), "overlays": rects},
                  handle, indent=1)
    print("VALLEY_POST_DONE")


main()
