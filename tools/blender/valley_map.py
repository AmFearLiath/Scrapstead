"""Walt's valley map (docs/region.md, "Talkarte"): the valley as a small
diorama, rendered straight from above. The layout (places, roads, river,
rails, woods) comes from data/region/valley_layout.json, which the game reads
too, so pins and routes sit exactly on the picture.

Renders the base picture and, for every overlay (finished community projects,
outpost levels), the base with that overlay switched on. The post step
(tools/blender/valley_map_post.py, system Python with Pillow) turns the
renders into a paper map and cuts the overlays out by difference.

Run:
  F:/_blender/blender.exe -b -P tools/blender/valley_map.py -- --out <render dir>
  python tools/blender/valley_map_post.py <render dir>
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["SCRAP_STYLE"] = "1"  # flat colours; the post step paints the paper look

import bpy  # noqa: E402
from mathutils import Euler  # noqa: E402

import kit  # noqa: E402
from kit import box, cylinder, sphere  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LAYOUT = json.load(open(os.path.join(ROOT, "data", "region", "valley_layout.json"), encoding="utf-8"))
W = 60.0
H = W / float(LAYOUT["aspect"])
RESOLUTION = (1800, 1200)
_rng = random.Random(4711)
# Softer map colours for the land (only here, not in the game models).
kit.PALETTE.update({"meadow": "b4a86e", "meadow_dark": "9c9a62", "dry": "c9ad7c", "land": "c3a777",
                    "hill": "a39663", "hill_top": "8f8c5a"})

# Overlays: name -> list of builder functions (filled below). Each overlay
# lives in its own collection, switched on only for its own render.
OVERLAYS = {}


def P(u, v, z=0.0):
    return (u * W - W / 2.0, H / 2.0 - v * H, z)


def at(point, dx=0.0, dy=0.0, z=0.0):
    x, y, _ = P(point[0], point[1])
    return (x + dx, y + dy, z)


# --- Collections ----------------------------------------------------------------

def use_collection(name):
    """New parts go into collection `name` (created on first use)."""
    collection = bpy.data.collections.get(name)
    if collection is None:
        collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(collection)
    layer = bpy.context.view_layer.layer_collection.children[name]
    bpy.context.view_layer.active_layer_collection = layer
    return collection


# --- Shapes ---------------------------------------------------------------------

def segment(name, a, b, width, colour, z=0.02, height=0.04, joints=True):
    ax, ay = a[0], a[1]
    bx, by = b[0], b[1]
    length = math.hypot(bx - ax, by - ay)
    angle = math.degrees(math.atan2(by - ay, bx - ax))
    box(name, ((ax + bx) / 2, (ay + by) / 2, z), (length, width, height), colour, rotation=(0, 0, angle),
        bevel=0.0, variation=0.015)
    if joints:
        cylinder(name + "J", (bx, by, z), width / 2, height, colour, vertices=14, bevel=0.0)


def polyline(name, points, width, colour, z=0.02, height=0.04):
    world = [P(u, v) for u, v in points]
    cylinder(name + "J0", (world[0][0], world[0][1], z), width / 2, height, colour, vertices=14, bevel=0.0)
    for index in range(len(world) - 1):
        segment(f"{name}{index}", world[index], world[index + 1], width, colour, z, height)


def roof_house(name, x, y, w, d, roof, walls="cream", angle=0.0, height=0.5, pitch=32):
    """A little house: walls and a gable roof made of two tilted plates."""
    box(name, (x, y, height / 2), (w, d, height), walls, rotation=(0, 0, angle), bevel=0.02, variation=0.03)
    rad = math.radians(angle)
    off = d * 0.25
    for side, sign in (("A", 1), ("B", -1)):
        dx = -math.sin(rad) * off * sign
        dy = math.cos(rad) * off * sign
        box(f"{name}Roof{side}", (x + dx, y + dy, height + 0.12), (w + 0.12, d * 0.58, 0.07), roof,
            rotation=(-pitch * sign, 0, angle), bevel=0.01, variation=0.05)


def flat_building(name, x, y, w, d, roof, angle=0.0, height=0.8):
    box(name, (x, y, height / 2), (w, d, height), roof, rotation=(0, 0, angle), bevel=0.04, variation=0.03)


def tree(x, y, scale=1.0, kind=None):
    kind = kind or _rng.choice(("round", "round", "cone"))
    green = _rng.choice(("green", "moss", "green"))
    if kind == "cone":
        cylinder("Tree", (x, y, 0.55 * scale), 0.42 * scale, 1.1 * scale, green, vertices=9, bevel=0.0,
                 radius_top=0.03)
    else:
        sphere("Tree", (x, y, 0.5 * scale), 0.42 * scale, green, segments=10, rings=6)
        sphere("TreeTop", (x + 0.1 * scale, y + 0.12 * scale, 0.72 * scale), 0.24 * scale, green, segments=8,
               rings=5)


def wood(cx, cy, radius, density=2.2):
    count = int(math.pi * radius * radius * density)
    for _ in range(count):
        r = radius * math.sqrt(_rng.random())
        a = _rng.uniform(0, math.tau)
        tree(cx + math.cos(a) * r, cy + math.sin(a) * r, _rng.uniform(0.75, 1.15))


def heap(x, y, radius, colour, height=0.35):
    s = sphere("Heap", (x, y, 0.0), radius, colour, segments=12, rings=6)
    s.scale = (1.0, 1.0, height / radius)


def fence_square(name, cx, cy, w, d, colour="wood"):
    for index, (x, y, length, angle) in enumerate(((cx, cy + d / 2, w, 0), (cx, cy - d / 2, w, 0),
                                                   (cx - w / 2, cy, d, 90), (cx + w / 2, cy, d, 90))):
        box(f"{name}{index}", (x, y, 0.12), (length, 0.06, 0.24), colour, rotation=(0, 0, angle), bevel=0.0)


# --- The valley -------------------------------------------------------------------

def build_ground():
    box("Ground", (0, 0, -0.1), (W + 4, H + 4, 0.2), "land", bevel=0.0, variation=0.0)
    # Patches of meadow and dry soil so the ground is not flat paint.
    for _ in range(120):
        x = _rng.uniform(-W / 2, W / 2)
        y = _rng.uniform(-H / 2, H / 2)
        colour = _rng.choice(("meadow", "meadow", "meadow_dark", "dry", "dry"))
        patch = cylinder("Meadow", (x, y, 0.004), _rng.uniform(0.8, 2.4), 0.008, colour, vertices=18, bevel=0.0)
        patch.scale = (1.0, _rng.uniform(0.5, 1.0), 1.0)
        patch.rotation_euler = Euler((0, 0, _rng.uniform(0, math.tau)))
    for u, v, r in LAYOUT["hills"]:
        x, y, _ = P(u, v)
        for index, (scale, colour) in enumerate(((1.0, "hill"), (0.7, "hill_top"), (0.4, "hill"))):
            hill = sphere(f"Hill{index}", (x, y, -0.4 + index * 0.05), r * W * 0.6 * scale, colour, segments=24,
                          rings=12)
            hill.scale = (1.0, 0.8, 0.35)
    for u, v, w, d, angle in LAYOUT["fields"]:
        x, y, _ = P(u, v)
        colours = _rng.choice((("mustard", "sandstone"), ("green", "moss"), ("soil", "wood_light")))
        rows = 7
        for index in range(rows):
            offset = (index - (rows - 1) / 2) * d * H / rows
            rad = math.radians(angle)
            box("Field", (x - math.sin(rad) * offset, y + math.cos(rad) * offset, 0.0),
                (w * W, d * H / rows * 0.96, 0.03), colours[index % 2], rotation=(0, 0, angle), bevel=0.0)


def build_water_and_ways():
    polyline("RiverBank", LAYOUT["river"], 2.1, "sandstone", z=0.0, height=0.02)
    polyline("River", LAYOUT["river"], 1.5, "teal", z=0.02, height=0.03)
    for name, points in LAYOUT["routes"].items():
        polyline("Road_" + name, points, 0.55, "wood_light", z=0.03, height=0.025)
    polyline("Highway", LAYOUT["highway"], 0.8, "concrete", z=0.035, height=0.025)
    for name in ("rail", "siding"):
        points = [P(u, v) for u, v in LAYOUT[name]]
        for index in range(len(points) - 1):
            a, b = points[index], points[index + 1]
            length = math.hypot(b[0] - a[0], b[1] - a[1])
            angle = math.atan2(b[1] - a[1], b[0] - a[0])
            box("Ballast", ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.02), (length + 0.1, 0.7, 0.04), "soil",
                rotation=(0, 0, math.degrees(angle)), bevel=0.0)
            steps = int(length / 0.45)
            for step in range(steps):
                t = (step + 0.5) / steps
                box("Sleeper", (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 0.05), (0.14, 0.62, 0.03),
                    "wood_dark", rotation=(0, 0, math.degrees(angle)), bevel=0.0)
            for side in (-0.18, 0.18):
                dx, dy = -math.sin(angle) * side, math.cos(angle) * side
                box("Rail", ((a[0] + b[0]) / 2 + dx, (a[1] + b[1]) / 2 + dy, 0.08), (length + 0.05, 0.05, 0.04),
                    "steel_light", rotation=(0, 0, math.degrees(angle)), bevel=0.0)
    # Bridges where a way crosses the river.
    river = [P(u, v) for u, v in LAYOUT["river"]]
    ways = list(LAYOUT["routes"].values()) + [LAYOUT["siding"]]
    done = []
    for points in ways:
        world = [P(u, v) for u, v in points]
        for index in range(len(world) - 1):
            for r_index in range(len(river) - 1):
                hit = _intersect(world[index], world[index + 1], river[r_index], river[r_index + 1])
                if hit is None or any(math.hypot(hit[0] - x, hit[1] - y) < 0.8 for x, y in done):
                    continue
                done.append(hit)
                angle = math.degrees(math.atan2(world[index + 1][1] - world[index][1],
                                                world[index + 1][0] - world[index][0]))
                box("Bridge", (hit[0], hit[1], 0.12), (2.6, 0.9, 0.12), "wood", rotation=(0, 0, angle), bevel=0.02)
                for side in (-0.48, 0.48):
                    rad = math.radians(angle)
                    box("BridgeRail", (hit[0] - math.sin(rad) * side, hit[1] + math.cos(rad) * side, 0.25),
                        (2.6, 0.08, 0.14), "wood_dark", rotation=(0, 0, angle), bevel=0.0)


def _intersect(a, b, c, d):
    denominator = (b[0] - a[0]) * (d[1] - c[1]) - (b[1] - a[1]) * (d[0] - c[0])
    if abs(denominator) < 1e-9:
        return None
    t = ((c[0] - a[0]) * (d[1] - c[1]) - (c[1] - a[1]) * (d[0] - c[0])) / denominator
    s = ((c[0] - a[0]) * (b[1] - a[1]) - (c[1] - a[1]) * (b[0] - a[0])) / denominator
    if 0 <= t <= 1 and 0 <= s <= 1:
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
    return None


def build_woods():
    places = [P(u, v) for u, v in list(LAYOUT["places"].values()) + [LAYOUT["yard"]]]
    for u, v, r in LAYOUT["woods"]:
        x, y, _ = P(u, v)
        count = int(math.pi * (r * W) ** 2 * 1.6)
        for _ in range(count):
            rr = r * W * math.sqrt(_rng.random())
            a = _rng.uniform(0, math.tau)
            tx, ty = x + math.cos(a) * rr, y + math.sin(a) * rr
            if any(math.hypot(tx - px, ty - py) < 2.4 for px, py, _ in places):
                continue
            if _near_way(tx, ty, 0.7):
                continue
            tree(tx, ty, _rng.uniform(0.8, 1.2))
    # Single trees along the ways.
    for points in LAYOUT["routes"].values():
        world = [P(u, v) for u, v in points]
        for index in range(len(world) - 1):
            if _rng.random() < 0.55:
                a, b = world[index], world[index + 1]
                t = _rng.uniform(0.2, 0.8)
                angle = math.atan2(b[1] - a[1], b[0] - a[0])
                side = _rng.choice((-0.9, 0.9))
                tx = a[0] + (b[0] - a[0]) * t - math.sin(angle) * side
                ty = a[1] + (b[1] - a[1]) * t + math.cos(angle) * side
                if not any(math.hypot(tx - px, ty - py) < 2.0 for px, py, _ in places):
                    tree(tx, ty, 0.8, "round")


def _near_way(x, y, distance):
    for points in list(LAYOUT["routes"].values()) + [LAYOUT["river"], LAYOUT["highway"], LAYOUT["rail"],
                                                     LAYOUT["siding"]]:
        world = [P(u, v) for u, v in points]
        for index in range(len(world) - 1):
            ax, ay, _ = world[index]
            bx, by, _ = world[index + 1]
            length = (bx - ax) ** 2 + (by - ay) ** 2
            t = max(0.0, min(1.0, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / max(length, 1e-9)))
            if math.hypot(x - (ax + (bx - ax) * t), y - (ay + (by - ay) * t)) < distance:
                return True
    return False


# --- Places -----------------------------------------------------------------------

def build_yard():
    x, y, _ = P(*LAYOUT["yard"])
    box("YardGround", (x, y, 0.01), (3.2, 2.6, 0.03), "soil", bevel=0.0)
    fence_square("YardFence", x, y, 3.2, 2.6)
    for dx, dy, r, colour in ((-0.8, 0.5, 0.45, "rust"), (-0.3, 0.7, 0.3, "steel"), (0.9, -0.6, 0.35, "rust_light"),
                              (-1.0, -0.6, 0.3, "wreck_teal")):
        heap(x + dx, y + dy, r, colour)
    roof_house("YardKiosk", x + 0.7, y + 0.6, 1.0, 0.7, "teal", walls="wood_light", height=0.45)
    box("YardWreck", (x + 0.1, y - 0.5, 0.15), (0.7, 0.35, 0.3), "wreck_mustard", rotation=(0, 0, 20), bevel=0.06)


def build_town():
    cx, cy, _ = P(*LAYOUT["places"]["town"])
    box("Square", (cx, cy, 0.03), (1.8, 1.4, 0.03), "concrete", bevel=0.0)
    cylinder("Fountain", (cx, cy, 0.1), 0.28, 0.18, "steel_light", vertices=16, bevel=0.03)
    cylinder("FountainWater", (cx, cy, 0.2), 0.2, 0.04, "glass", vertices=16, bevel=0.0)
    roofs = ("red", "rust_light", "teal", "red", "plum", "rust", "mustard")
    spots = [(-1.6, 0.4, 0), (-1.5, -0.6, 0), (-0.4, 1.3, 90), (0.6, 1.4, 90), (1.6, 0.5, 0), (1.7, -0.5, 0),
             (0.5, -1.4, 90), (-2.6, 0.9, 10), (-2.7, -0.4, -5), (2.7, 1.1, -8), (2.6, -1.2, 6), (1.3, 2.4, 80),
             (-0.6, 2.5, 95), (-1.9, 1.9, 30), (2.1, 2.2, -30), (-2.0, -1.8, -20), (0.4, -2.5, 85)]
    for index, (dx, dy, angle) in enumerate(spots):
        w = _rng.uniform(0.8, 1.05)
        roof_house(f"House{index}", cx + dx, cy + dy, w, 0.7, roofs[index % len(roofs)], angle=angle,
                   height=_rng.uniform(0.45, 0.7))
    # Church with a tower.
    roof_house("Church", cx - 0.8, cy - 1.6, 1.4, 0.8, "steel", walls="cream", angle=0, height=0.9)
    box("Tower", (cx - 1.7, cy - 1.6, 0.8), (0.45, 0.45, 1.6), "cream", bevel=0.02)
    cylinder("Spire", (cx - 1.7, cy - 1.6, 1.85), 0.34, 0.6, "steel", vertices=4, bevel=0.0, radius_top=0.02,
             rotation=(0, 0, 45))
    for index in range(8):
        a = index / 8 * math.tau
        tree(cx + math.cos(a) * 1.15, cy + math.sin(a) * 0.95, 0.45, "round")
    # Kowalski's workshop, still boarded up (the project overlay renovates it).
    roof_house("Workshop", cx + 1.6, cy - 1.6, 1.2, 0.8, "steel_light", walls="dead_wood", angle=0, height=0.55)
    box("WorkshopBoards", (cx + 1.6, cy - 2.02, 0.3), (0.8, 0.04, 0.3), "wood_dark", bevel=0.0)


def overlay_town_project():
    cx, cy, _ = P(*LAYOUT["places"]["town"])
    roof_house("WorkshopNew", cx + 1.6, cy - 1.6, 1.25, 0.82, "red", walls="cream", angle=0, height=0.58)
    box("WorkshopSign", (cx + 1.6, cy - 2.06, 0.5), (0.7, 0.05, 0.16), "mustard", bevel=0.01)
    box("WorkshopVan", (cx + 2.6, cy - 1.9, 0.18), (0.6, 0.32, 0.3), "teal", rotation=(0, 0, 10), bevel=0.06)
    for dx in (-0.4, 0.4):
        sphere("Lamp", (cx + 1.6 + dx, cy - 2.15, 0.55), 0.06, "mustard")


def build_farm():
    cx, cy, _ = P(*LAYOUT["places"]["farm"])
    box("FarmYard", (cx, cy, 0.02), (2.6, 2.0, 0.03), "soil", bevel=0.0)
    roof_house("FarmHouse", cx - 0.6, cy - 0.5, 1.1, 0.75, "red", walls="cream", angle=0, height=0.55)
    # Brinkmann's barn with a broken roof (the project overlay mends it).
    roof_house("Barn", cx + 0.7, cy + 0.4, 1.6, 1.0, "dead_wood", walls="wood", angle=90, height=0.75)
    for dx, dy in ((0.55, 0.1), (0.85, 0.7), (0.6, 0.85)):
        box("RoofHole", (cx + dx, cy + dy, 1.0), (0.22, 0.18, 0.04), "ink", bevel=0.0)
    cylinder("Silo", (cx - 0.5, cy + 0.7, 0.75), 0.32, 1.5, "steel_light", vertices=16, bevel=0.03)
    sphere("SiloTop", (cx - 0.5, cy + 0.7, 1.5), 0.32, "steel", segments=12, rings=6)
    for dx, dy in ((1.2, -0.8), (0.8, -0.9), (1.0, -0.5)):
        cylinder("Hay", (cx + dx, cy + dy, 0.16), 0.2, 0.3, "mustard", vertices=12, rotation=(90, 0, 30),
                 bevel=0.03)
    fence_square("Paddock", cx - 1.6, cy + 0.4, 1.0, 1.2)


def overlay_farm_project():
    cx, cy, _ = P(*LAYOUT["places"]["farm"])
    roof_house("BarnNew", cx + 0.7, cy + 0.4, 1.66, 1.05, "red", walls="wood", angle=90, height=0.78)
    cylinder("Weathervane", (cx + 0.7, cy + 0.4, 1.25), 0.03, 0.4, "brass", vertices=6)


def build_industry():
    cx, cy, _ = P(*LAYOUT["places"]["industry"])
    box("IndustryYard", (cx, cy, 0.02), (4.2, 2.8, 0.03), "concrete", bevel=0.0)
    for index, (dx, dy, w, d) in enumerate(((-1.0, 0.6, 1.8, 1.1), (1.0, 0.7, 1.5, 1.0), (-0.9, -0.8, 1.4, 0.9))):
        flat_building(f"Hall{index}", cx + dx, cy + dy, w, d, "steel", height=0.9)
        for tooth in range(4):
            box(f"Hall{index}Saw{tooth}", (cx + dx - w / 2 + (tooth + 0.5) * w / 4, cy + dy, 1.0),
                (w / 4 * 0.9, d * 0.96, 0.12), "steel_light", rotation=(0, 18, 0), bevel=0.0)
    for dx in (1.7, 1.95):
        cylinder("Chimney", (cx + dx, cy - 0.6, 1.0), 0.14, 2.0, "rust", vertices=10, bevel=0.0)
    # The hall by the river, full of junk (the project overlay clears it).
    flat_building("RiverHall", cx + 0.9, cy - 1.0, 1.4, 0.9, "rust", height=0.7)
    for dx, dy in ((0.0, -1.7), (0.5, -1.8), (1.5, -1.6), (1.9, -1.2)):
        heap(cx + dx, cy + dy, 0.28, _rng.choice(("rust", "steel", "tyre")))


def overlay_industry_project():
    cx, cy, _ = P(*LAYOUT["places"]["industry"])
    box("RiverApron", (cx + 0.9, cy - 1.5, 0.05), (2.6, 1.1, 0.04), "concrete", bevel=0.0)
    flat_building("RiverHallNew", cx + 0.9, cy - 1.0, 1.45, 0.95, "teal", height=0.75)
    box("RiverHallDoor", (cx + 0.9, cy - 1.49, 0.3), (0.5, 0.04, 0.5), "mustard", bevel=0.0)


def build_railway():
    cx, cy, _ = P(*LAYOUT["places"]["railway"])
    box("Platform", (cx, cy - 0.55, 0.06), (3.4, 0.4, 0.1), "concrete", bevel=0.0)
    roof_house("Station", cx - 0.2, cy - 1.15, 1.6, 0.8, "rust", walls="cream", angle=0, height=0.65)
    box("Forecourt", (cx - 0.2, cy - 2.0, 0.03), (2.0, 1.0, 0.03), "soil", bevel=0.0)
    cylinder("WaterTower", (cx + 1.6, cy - 1.2, 0.9), 0.32, 0.6, "wood", vertices=12, bevel=0.02)
    for dx in (-0.25, 0.25):
        box("TowerLeg", (cx + 1.6 + dx, cy - 1.2, 0.35), (0.06, 0.06, 0.7), "wood_dark", bevel=0.0)
    for index, colour in enumerate(("rust", "teal", "rust_light")):
        box(f"Wagon{index}", (cx - 2.6 + index * 1.15, cy + 0.02, 0.25), (1.0, 0.45, 0.35), colour, bevel=0.04)


def overlay_railway_project():
    cx, cy, _ = P(*LAYOUT["places"]["railway"])
    box("ForecourtNew", (cx - 0.2, cy - 2.0, 0.05), (2.0, 1.0, 0.04), "sandstone", bevel=0.0)
    cylinder("ForecourtWell", (cx - 0.2, cy - 2.0, 0.12), 0.2, 0.14, "steel_light", vertices=12, bevel=0.02)
    for dx in (-0.8, 0.4):
        box("FlowerBed", (cx + dx, cy - 2.3, 0.09), (0.5, 0.2, 0.08), "green", bevel=0.02)
        for k in range(4):
            sphere("Flower", (cx + dx - 0.18 + k * 0.12, cy - 2.3, 0.15), 0.04, _rng.choice(("red", "mustard",
                                                                                                  "cream")))
    box("Bench", (cx - 0.2, cy - 2.42, 0.1), (0.5, 0.12, 0.08), "wood", bevel=0.01)


def build_greenbelt():
    cx, cy, _ = P(*LAYOUT["places"]["greenbelt"])
    pond = cylinder("Pond", (cx + 0.7, cy + 0.3, 0.02), 0.9, 0.03, "teal", vertices=20, bevel=0.0)
    pond.scale = (1.3, 0.8, 1.0)
    box("Clearing", (cx - 0.4, cy - 0.3, 0.01), (2.0, 1.4, 0.02), "moss", bevel=0.0)
    roof_house("Hut", cx - 0.6, cy - 0.2, 0.8, 0.6, "wood_dark", walls="wood", height=0.4)
    for dx, dy in ((-0.2, -0.8), (0.2, -0.9)):
        box("PicnicTable", (cx + dx, cy + dy, 0.1), (0.4, 0.25, 0.08), "wood_light", bevel=0.01)
    heap(cx - 1.3, cy - 0.7, 0.22, "steel")  # dumped junk in the woods


def build_quarry():
    cx, cy, _ = P(*LAYOUT["places"]["quarry"])
    # A pit in terraces, lighter towards the bottom.
    for index, (radius, colour) in enumerate(((2.3, "sandstone"), (1.85, "soil"), (1.4, "sandstone"), (0.95, "soil"),
                                              (0.5, "teal"))):
        terrace = cylinder(f"Terrace{index}", (cx, cy, 0.02 + index * 0.012), radius, 0.03, colour, vertices=22,
                           bevel=0.0)
        terrace.scale = (1.0, 0.72, 1.0)
    for dx, dy, r in ((1.9, 1.0, 0.35), (2.2, 0.4, 0.28), (-2.1, -0.9, 0.3)):
        heap(cx + dx, cy + dy, r, "concrete", height=0.3)
    box("OldConveyor", (cx + 1.0, cy - 0.9, 0.25), (1.8, 0.16, 0.06), "rust", rotation=(0, -8, -35), bevel=0.0)


# --- Outposts (T2): three levels each, built on top of each other ----------------

def _outpost_town(level):
    cx, cy, _ = P(0.6, 0.44)
    box("OutpostTownLot", (cx, cy, 0.04), (1.4, 1.0, 0.03), "concrete", bevel=0.0)
    box("OutpostTownBin", (cx - 0.35, cy + 0.15, 0.2), (0.6, 0.35, 0.35), "teal", bevel=0.03)
    box("OutpostTownSign", (cx + 0.45, cy - 0.42, 0.35), (0.4, 0.05, 0.2), "mustard", bevel=0.01)
    if level >= 2:
        roof_house("OutpostTownShed", cx + 0.35, cy + 0.2, 0.6, 0.5, "rust_light", walls="wood_light", height=0.35)
        box("OutpostTownBin2", (cx - 0.35, cy - 0.25, 0.2), (0.6, 0.35, 0.35), "rust", bevel=0.03)
    if level >= 3:
        fence_square("OutpostTownFence", cx, cy, 1.5, 1.1, "steel")
        heap(cx - 0.75, cy - 0.75, 0.22, "rust")
        cylinder("OutpostTownCrane", (cx + 0.6, cy - 0.3, 0.45), 0.05, 0.9, "mustard", vertices=6, bevel=0.0)
        box("OutpostTownJib", (cx + 0.35, cy - 0.3, 0.9), (0.6, 0.06, 0.06), "mustard", bevel=0.0)


def _outpost_industry(level):
    cx, cy, _ = P(0.37, 0.14)
    box("OutpostShopLot", (cx, cy, 0.04), (1.5, 1.1, 0.03), "concrete", bevel=0.0)
    roof_house("OutpostShop", cx - 0.2, cy + 0.1, 0.8, 0.6, "teal", walls="cream", height=0.45)
    if level >= 2:
        flat_building("OutpostShopWing", cx + 0.45, cy + 0.15, 0.5, 0.55, "steel_light", height=0.5)
        box("OutpostShopDoor", (cx + 0.45, cy - 0.13, 0.2), (0.3, 0.03, 0.3), "mustard", bevel=0.0)
    if level >= 3:
        box("OutpostShopVan", (cx - 0.3, cy - 0.4, 0.15), (0.55, 0.3, 0.28), "red", rotation=(0, 0, -8), bevel=0.06)
        cylinder("OutpostShopChimney", (cx - 0.45, cy + 0.25, 0.75), 0.06, 0.5, "rust", vertices=8, bevel=0.0)


def _outpost_quarry(level):
    cx, cy, _ = P(*LAYOUT["places"]["quarry"])
    roof_house("OutpostQuarryHut", cx + 1.2, cy + 1.3, 0.7, 0.5, "mustard", walls="cream", height=0.4)
    box("OutpostQuarryBelt", (cx + 0.6, cy + 0.6, 0.3), (1.5, 0.14, 0.06), "ink", rotation=(0, -10, 40), bevel=0.0)
    if level >= 2:
        flat_building("OutpostQuarryCrusher", cx - 0.3, cy + 0.9, 0.6, 0.5, "rust_light", height=0.6)
        box("OutpostQuarryTruck", (cx - 1.3, cy + 0.6, 0.18), (0.6, 0.32, 0.32), "wreck_mustard",
            rotation=(0, 0, 25), bevel=0.06)
    if level >= 3:
        cylinder("OutpostQuarryCrane", (cx - 0.8, cy - 0.4, 0.75), 0.06, 1.5, "mustard", vertices=6, bevel=0.0)
        box("OutpostQuarryJib", (cx - 0.3, cy - 0.4, 1.45), (1.1, 0.07, 0.07), "mustard", bevel=0.0)
        roof_house("OutpostQuarryOffice", cx + 1.9, cy + 0.9, 0.6, 0.5, "teal", walls="cream", height=0.4)
        heap(cx + 0.3, cy - 0.3, 0.3, "steel_light", height=0.25)


OVERLAYS = {
    "project_town": overlay_town_project,
    "project_farm": overlay_farm_project,
    "project_industry": overlay_industry_project,
    "project_railway": overlay_railway_project,
}
for _level in (1, 2, 3):
    OVERLAYS[f"outpost_town_{_level}"] = (lambda level: lambda: _outpost_town(level))(_level)
    OVERLAYS[f"outpost_industry_{_level}"] = (lambda level: lambda: _outpost_industry(level))(_level)
    OVERLAYS[f"outpost_quarry_{_level}"] = (lambda level: lambda: _outpost_quarry(level))(_level)


# --- Camera, light, render ----------------------------------------------------------

def setup_render():
    scene = bpy.context.scene
    camera_data = bpy.data.cameras.new("MapCam")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = W
    camera = bpy.data.objects.new("MapCam", camera_data)
    scene.collection.objects.link(camera)
    camera.location = (0, 0, 40)
    scene.camera = camera
    sun_data = bpy.data.lights.new("MapSun", "SUN")
    sun_data.energy = 4.0
    sun_data.use_shadow = True
    sun_data.color = (1.0, 0.93, 0.82)
    sun_data.angle = math.radians(4)
    sun = bpy.data.objects.new("MapSun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = Euler((math.radians(42), 0, math.radians(135)))
    world = bpy.data.worlds.new("MapWorld")
    scene.world = world
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs[0].default_value = (0.75, 0.72, 0.68, 1.0)
    background.inputs[1].default_value = 0.55
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x, scene.render.resolution_y = RESOLUTION
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = False
    scene.eevee.use_shadows = True
    scene.eevee.use_soft_shadows = True
    scene.eevee.shadow_ray_count = 2
    scene.eevee.shadow_resolution_scale = 1.0
    try:
        scene.eevee.use_gtao = True
        scene.eevee.gtao_distance = 1.0
    except AttributeError:
        pass


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = os.path.abspath(argv[argv.index("--out") + 1] if "--out" in argv else "valley_renders")
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else []
    os.makedirs(out_dir, exist_ok=True)
    kit.reset_scene()
    kit.seed(4711)
    use_collection("Base")
    build_ground()
    build_water_and_ways()
    build_yard()
    build_town()
    build_farm()
    build_industry()
    build_railway()
    build_greenbelt()
    build_quarry()
    build_woods()
    for name, builder in OVERLAYS.items():
        use_collection(name)
        builder()
    setup_render()
    names = [n for n in ["base"] + list(OVERLAYS) if not only or n in only]
    for name in names:
        for overlay in OVERLAYS:
            bpy.data.collections[overlay].hide_render = overlay != name
        render(os.path.join(out_dir, name + ".png"))
        print("rendered", name)
    print("VALLEY_MAP_DONE")


main()
