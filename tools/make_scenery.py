"""Generates the landscape around the yard (docs/graphics.md):

  scenes/world/OutsideScenery.tscn      terrain, water, trees, bushes, rocks
                                        and the scrap dressing outside the fence
  assets/environment/terrain_mask.png   R dirt, G grass, B wet, A flowers
  assets/environment/terrain_extra.png  R height, G wheel ruts, B forest floor

Both images cover the world rectangle X0..X1 / Z0..Z1 at PPM pixels per metre
(row 0 = north edge). The terrain shader (assets/shaders/terrain.gdshader)
reads them in world space, scripts/world/Landscape.gd grows grass, flowers,
reeds and pebbles from them at runtime. Purely decorative: no collisions, no
gameplay. The yard (x 0..48, z -36..0), Krull's land east of it (x 48..72)
and the road from the gate stay flat at height 0; trees only stand north and
east of the yard, where they never hide it from the camera (south-west).
North of the yard runs an old railway bed (RAIL_Z, the rail siding upgrade
lays its track on it): flat, gravel, with a small bridge over the stream;
the junk lying on it sits in the group RailBed, which the siding clears.
terrain_extra's alpha marks the gravel bed: 255 - 127 * ballast.

    python tools/make_scenery.py
"""
import math
import random

import numpy as np
from PIL import Image

OUT_SCENE = "scenes/world/OutsideScenery.tscn"
OUT_MASK = "assets/environment/terrain_mask.png"
OUT_EXTRA = "assets/environment/terrain_extra.png"

X0, X1, Z0, Z1 = -30.0, 110.0, -66.0, 30.0
PPM = 4
W, H = int((X1 - X0) * PPM), int((Z1 - Z0) * PPM)
HEIGHT_MIN, HEIGHT_RANGE = -1.0, 6.0
TERRAIN_Y = -0.02
WATER_Y = -0.30
YARD = (0.0, -36.0, 72.0, 0.0)  # plot and Krull's land

rng = random.Random(4711)
xs = X0 + (np.arange(W) + 0.5) / PPM
zs = Z0 + (np.arange(H) + 0.5) / PPM
X, Z = np.meshgrid(xs, zs)


def smoothstep(edge0, edge1, value):
    t = np.clip((value - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def noise(cell, seed):
    grid_rng = np.random.default_rng(seed)
    nx = int((X1 - X0) / cell) + 3
    nz = int((Z1 - Z0) / cell) + 3
    grid = grid_rng.random((nz, nx))
    fx = (X - X0) / cell
    fz = (Z - Z0) / cell
    ix = np.floor(fx).astype(int)
    iz = np.floor(fz).astype(int)
    tx = fx - ix
    tz = fz - iz
    tx = tx * tx * (3 - 2 * tx)
    tz = tz * tz * (3 - 2 * tz)
    a, b = grid[iz, ix], grid[iz, ix + 1]
    c, d = grid[iz + 1, ix], grid[iz + 1, ix + 1]
    return (a * (1 - tx) + b * tx) * (1 - tz) + (c * (1 - tx) + d * tx) * tz


def fbm(cell, seed, octaves=4):
    total, amplitude, norm = 0.0, 1.0, 0.0
    for octave in range(octaves):
        total = total + noise(cell / 2 ** octave, seed + octave) * amplitude
        norm += amplitude
        amplitude *= 0.5
    return total / norm


def catmull(points, steps=8):
    """Smooth polyline through the points."""
    if len(points) < 3:
        return points
    padded = [points[0]] + list(points) + [points[-1]]
    result = []
    for i in range(1, len(padded) - 2):
        p0, p1, p2, p3 = padded[i - 1], padded[i], padded[i + 1], padded[i + 2]
        for step in range(steps):
            t = step / steps
            t2, t3 = t * t, t * t * t
            result.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                       + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(2)))
    result.append(points[-1])
    return result


def dist_polyline(points):
    d = np.full(X.shape, 1e9)
    for (ax, az), (bx, bz) in zip(points, points[1:]):
        vx, vz = bx - ax, bz - az
        length = vx * vx + vz * vz
        if length < 1e-9:
            continue
        t = np.clip(((X - ax) * vx + (Z - az) * vz) / length, 0.0, 1.0)
        d = np.minimum(d, np.hypot(X - (ax + t * vx), Z - (az + t * vz)))
    return d


def offset_polyline(points, offset):
    result = []
    for i, (x, z) in enumerate(points):
        a = points[max(i - 1, 0)]
        b = points[min(i + 1, len(points) - 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        length = math.hypot(dx, dz) or 1.0
        result.append((x - dz / length * offset, z + dx / length * offset))
    return result


def dist_rect(x0, z0, x1, z1):
    dx = np.maximum(np.maximum(x0 - X, 0.0), X - x1)
    dz = np.maximum(np.maximum(z0 - Z, 0.0), Z - z1)
    return np.hypot(dx, dz)


def blob(cx, cz, radius, edge=1.0, wobble=0.25, seed=0):
    d = np.hypot(X - cx, Z - cz)
    jitter = (noise(1.5, 900 + seed) - 0.5) * 2.0 * wobble * radius
    return smoothstep(radius + jitter + edge * 0.5, radius + jitter - edge * 0.5, d)


def pixel(x, z):
    i = min(max(int((x - X0) * PPM), 0), W - 1)
    j = min(max(int((z - Z0) * PPM), 0), H - 1)
    return j, i


# --- Shapes ---------------------------------------------------------------

CREEK = catmull([(-32, -44.8), (-22, -45.5), (-12, -44.6), (-4, -45.2), (5, -46.5), (15, -45.0), (25, -46.8),
                 (35, -45.2), (45, -47.0), (55, -45.8), (65, -47.5), (75, -45.0), (84, -43.2), (93, -45.5),
                 (102, -44.0), (112, -45.0)])
STREAM = catmull([(-9.6, -29.5), (-10.4, -33.5), (-11.2, -37.5), (-12.0, -41.5), (-12.6, -44.4)])
# Old railway bed (scripts/world/OldYardTestController.gd RAIL_Z, buffer stop
# at x 32): gravel RAIL_HALF either side of the track, ends at RAIL_END_X.
RAIL_Z = -38.6
RAIL_END_X = 34.0
RAIL_HALF = 1.7
POND = (-9.5, -26.4, 5.0, 3.6)
ROAD = catmull([(9.5, 1.0), (10.5, 6.0), (11.5, 12.0), (12.3, 18.0), (12.6, 24.0), (12.2, 32.0)])
RUTS_PATH = catmull([(8.0, -0.6), (9.0, 2.5), (10.5, 6.0), (11.5, 12.0), (12.3, 18.0), (12.6, 24.0), (12.2, 32.0)])
FOOTPATH = catmull([(1.5, 4.5), (-2.0, 2.6), (-4.2, -2.0), (-5.4, -9.0), (-5.2, -15.5), (-6.4, -21.0), (-7.4, -23.6)])

d_yard = dist_rect(*YARD)


def crossing_x():
    """x where the stream's centre line crosses the railway bed."""
    for (ax, az), (bx, bz) in zip(STREAM, STREAM[1:]):
        if (az - RAIL_Z) * (bz - RAIL_Z) <= 0.0 and az != bz:
            return ax + (bx - ax) * (RAIL_Z - az) / (bz - az)
    return STREAM[-1][0]


BRIDGE_X = crossing_x()
BRIDGE_SPAN = 3.4
d_creek = dist_polyline(CREEK)
d_stream = dist_polyline(STREAM)
d_road = dist_polyline(ROAD)
d_foot = dist_polyline(FOOTPATH)
d_rail = np.where(X < RAIL_END_X, np.abs(Z - RAIL_Z), np.hypot(X - RAIL_END_X, Z - RAIL_Z))
pond_d = np.hypot((X - POND[0]) / POND[2], (Z - POND[1]) / POND[3])  # 1 at the shore line

creek_half = 1.75 + 0.35 * np.sin(X * 0.13) + 0.2 * np.sin(X * 0.41 + 1.0)
creek_profile = smoothstep(creek_half + 1.5, creek_half * 0.55, d_creek)
stream_profile = smoothstep(1.5, 0.35, d_stream) * smoothstep(-28.0, -30.5, Z)
pond_profile = smoothstep(1.32, 0.7, pond_d)
water_profile = np.maximum(np.maximum(creek_profile, stream_profile * 0.75), pond_profile)

edge_noise = noise(2.0, 31)
forecourt = smoothstep(1.5, 0.0, dist_rect(1.2, 0.0, 17.0, 8.0) - 2.2 + (edge_noise - 0.5) * 2.0)
road = smoothstep(3.6, 2.4, d_road + (edge_noise - 0.5) * 1.2) * smoothstep(-1.0, 0.5, Z)
footpath = smoothstep(0.95, 0.45, d_foot + (edge_noise - 0.5) * 0.4) * (d_yard > 0.2)
fence_strip = smoothstep(1.6, 0.6, d_yard + (noise(1.2, 32) - 0.5) * 1.4) * (d_yard > 0.0)
ballast = smoothstep(RAIL_HALF + 0.45, RAIL_HALF - 0.35, d_rail + (edge_noise - 0.5) * 0.6)
rail_flat = smoothstep(RAIL_HALF + 3.5, RAIL_HALF + 0.8, d_rail)

# --- Height ---------------------------------------------------------------

far = smoothstep(8.0, 18.0, d_yard)
flat_way = np.maximum(forecourt, smoothstep(6.0, 3.0, d_road))
height = (3.0 * smoothstep(-50.0, -66.0, Z) + 2.2 * smoothstep(86.0, 110.0, X) + 1.3 * smoothstep(-12.0, -30.0, X)
          + 1.0 * smoothstep(14.0, 30.0, Z))
height = height * far + (fbm(14.0, 11) - 0.5) * 1.6 * far
height = np.minimum(height * (1.0 - flat_way) * (1.0 - rail_flat), 4.8)
height = np.maximum(height, -0.2) * (1.0 - water_profile) - 0.62 * creek_profile - 0.44 * stream_profile - 0.7 * pond_profile

# --- Scatter of the big pieces (positions also shape the masks) ------------

placed = []  # (x, z, radius)


def free(x, z, radius):
    if not (X0 + 2 < x < X1 - 2 and Z0 + 2 < z < Z1 - 2):
        return False
    for px, pz, pr in placed:
        if (x - px) ** 2 + (z - pz) ** 2 < (radius + pr) ** 2:
            return False
    j, i = pixel(x, z)
    if water_profile[j, i] > 0.02 or d_creek[j, i] < creek_half[j, i] + radius + 0.6:
        return False
    if d_pond_clear(x, z) < radius + 1.2:
        return False
    if forecourt[j, i] > 0.05 or d_road[j, i] < 4.0 + radius or d_foot[j, i] < 1.0 + radius:
        return False
    if d_rail[j, i] < RAIL_HALF + 0.8 + radius:
        return False
    return d_yard[j, i] > radius + 0.8


def d_pond_clear(x, z):
    """Distance from the pond's shore and the stream (metres, roughly)."""
    pond = math.hypot((x - POND[0]) / POND[2], (z - POND[1]) / POND[3])
    shore = (pond - 1.0) * min(POND[2], POND[3])
    j, i = pixel(x, z)
    return min(shore, float(d_stream[j, i]) - 0.8 if z < -28.0 else 99.0)


def height_at(x, z):
    j, i = pixel(x, z)
    return float(height[j, i])


nodes = []  # (kind, name, resource, transform, extra lines)
resources = {}


def resource(kind, path):
    if path not in resources:
        resources[path] = (kind, f"{len(resources) + 10}_{path.rsplit('/', 1)[-1].split('.')[0]}")
    return resources[path][1]


def transform(x, z, yaw, scale, y=None):
    c, s = math.cos(yaw) * scale, math.sin(yaw) * scale
    y = TERRAIN_Y + height_at(x, z) if y is None else y
    return f"Transform3D({c:.4f}, 0, {-s:.4f}, 0, {scale:.4f}, 0, {s:.4f}, 0, {c:.4f}, {x:.3f}, {y:.3f}, {z:.3f})"


def add_prop(model, x, z, radius, yaw=None, group="Props"):
    placed.append((x, z, radius))
    rid = resource("PackedScene", f"res://assets/models/{model}.glb")
    nodes.append((group, model, f'instance=ExtResource("{rid}")',
                  transform(x, z, rng.uniform(0, math.tau) if yaw is None else yaw, 1.0, TERRAIN_Y + max(height_at(x, z), 0.0)), []))


def add_mesh(group, mesh, x, z, scale, radius, tint=None, override=None, shadow=True, sink=0.0):
    placed.append((x, z, radius))
    rid = resource("ArrayMesh", f"res://assets/nature/meshes/{mesh}.res")
    extra = []
    if tint is not None:
        extra.append(f"instance_shader_parameters/instance_tint = Color({tint[0]:.3f}, {tint[1]:.3f}, {tint[2]:.3f}, 1)")
    if override is not None:
        extra.append(f'surface_material_override/{override[0]} = ExtResource("{resource("Material", override[1])}")')
    if not shadow:
        extra.append("cast_shadow = 0")
    y = TERRAIN_Y + height_at(x, z) - sink
    nodes.append((group, mesh, f'mesh = ExtResource("{rid}")', transform(x, z, rng.uniform(0, math.tau), scale, y), extra))


# Junk on the old railway bed, cleared when the rail siding is built.
for model, x, dz, yaw in [("car_stack_c", -5.5, -0.2, 0.2), ("scrap_car_a", 4.5, -0.3, 1.4),
                          ("barrel_group", 11.0, 0.3, 0.6), ("scrap_heap_large", 17.5, -0.2, 2.2),
                          ("tyre_tower", 23.0, 0.25, 0.0), ("scrap_car_b", 28.5, -0.1, 4.4)]:
    add_prop(model, x, RAIL_Z + dz, 2.0, yaw, "RailBed")

# Scrap dressing: big pieces north and east (behind the yard), small ones around.
# North of the plot the railway bed and the creek leave no room: beyond the creek.
def north_band():
    x = rng.uniform(-24, 106)
    return (x, rng.uniform(-54.0, -50.0) if x < RAIL_END_X + 4.0 else rng.uniform(-42.5, -38.6))


east_band = lambda: (rng.uniform(74.5, 80.0), rng.uniform(-34.0, -2.0))
for model, radius, where, count in [
        ("car_stack_a", 2.6, north_band, 3), ("car_stack_b", 2.6, north_band, 2), ("car_stack_c", 2.6, east_band, 2),
        ("scrap_mountain", 3.4, north_band, 2), ("scrap_mountain", 3.4, east_band, 1),
        ("scrap_car_a", 2.4, north_band, 1), ("scrap_car_b", 2.4, east_band, 1), ("scrap_car_c", 2.4, north_band, 1),
        ("scrap_car_d", 2.4, east_band, 1), ("tyre_tower", 1.2, north_band, 2), ("tyre_tower", 1.2, east_band, 1),
        ("car_wreck", 2.2, east_band, 1), ("scrap_heap_large", 2.6, north_band, 2), ("barrel_group", 1.3, east_band, 2)]:
    for _ in range(count):
        for _attempt in range(200):
            x, z = where()
            if free(x, z, radius + 0.6):
                add_prop(model, x, z, radius)
                break

# A few small pieces west and south (low, so they never hide the yard).
for model, radius in [("barrel_group", 1.3), ("tyre_tower", 1.0), ("barrel_group", 1.3)]:
    for _attempt in range(200):
        side = rng.choice(("w", "s"))
        x, z = (rng.uniform(-14, -3), rng.uniform(-34, -2)) if side == "w" else (rng.uniform(20, 44), rng.uniform(3, 12))
        if free(x, z, radius + 1.0):
            add_prop(model, x, z, radius)
            break

prop_dirt = np.zeros(X.shape)
for index, (px, pz, pr) in enumerate(list(placed)):
    prop_dirt = np.maximum(prop_dirt, blob(px, pz, pr + 0.9, edge=1.6, wobble=0.3, seed=index))

# Trees: forest beyond the creek, a looser row between fence and creek, the east.
forest = fbm(12.0, 21)
TREE_KINDS = ["tree_a", "tree_b", "tree_c", "tree_d", "tree_e"]
PINE_KINDS = ["pine_a", "pine_b", "pine_c", "pine_d", "pine_e"]
TWISTED_KINDS = ["twisted_a", "twisted_b", "twisted_c", "twisted_d", "twisted_e"]
trees = []
copper_left = 3


def try_tree(x, z, dense):
    global copper_left
    j, i = pixel(x, z)
    hill = float(smoothstep(-52.0, -64.0, z)) + float(smoothstep(92.0, 108.0, x))
    if rng.random() < 0.10 and not dense:
        kind, scale, radius = rng.choice(TWISTED_KINDS), rng.uniform(0.4, 0.5), 3.0
    elif rng.random() < 0.25 + 0.5 * min(hill, 1.0):
        kind, scale, radius = rng.choice(PINE_KINDS), rng.uniform(0.85, 1.2), 2.0
    else:
        kind, scale, radius = rng.choice(TREE_KINDS), rng.uniform(0.85, 1.2), 2.1
    if not free(x, z, radius * (0.75 if dense else 1.0)):
        return
    shade = rng.uniform(0.86, 1.08)
    tint = (shade * rng.uniform(0.95, 1.05), shade * rng.uniform(0.96, 1.06), shade * rng.uniform(0.9, 1.0))
    override = None
    if kind.startswith("twisted") and copper_left > 0 and rng.random() < 0.5:
        copper_left -= 1
        override = (1, "res://assets/nature/materials/leaves_copper.tres")
    add_mesh("Trees", kind, x, z, scale, radius * (0.75 if dense else 1.0), tint, override, sink=0.05)
    trees.append((x, z, radius * scale * (1.8 if kind.startswith("twisted") else 1.0)))


for _ in range(2600):
    x, z = rng.uniform(-28, 108), rng.uniform(-64.5, -48.0)
    j, i = pixel(x, z)
    if forest[j, i] > 0.47 or rng.random() < 0.18:
        try_tree(x, z, forest[j, i] > 0.55)
for _ in range(900):
    x, z = rng.uniform(78, 108), rng.uniform(-48, 26)
    j, i = pixel(x, z)
    if forest[j, i] > 0.5 or rng.random() < 0.12:
        try_tree(x, z, forest[j, i] > 0.58)
for _ in range(160):
    x, z = rng.uniform(-26, 104), rng.uniform(-43.0, -39.0)
    if rng.random() < 0.5 and x > RAIL_END_X + 3.0:
        try_tree(x, z, False)

forest_floor = np.zeros(X.shape)
for index, (tx, tz, tr) in enumerate(trees):
    forest_floor = np.maximum(forest_floor, blob(tx, tz, tr * 0.9 + 0.6, edge=2.0, wobble=0.25, seed=200 + index) * 0.85)

# Bushes and rocks.
for _ in range(500):
    zone = rng.random()
    if zone < 0.45:
        x, z = rng.uniform(-26, 106), rng.uniform(-50.0, -37.4)
    elif zone < 0.65:
        x, z = rng.uniform(73.6, 84), rng.uniform(-40, 20)
    elif zone < 0.8:
        x, z = rng.uniform(-24, -4.5), rng.uniform(-40, 18)
    else:
        x, z = rng.uniform(-24, 70), rng.uniform(4.5, 26)
    j, i = pixel(x, z)
    if d_rail[j, i] < RAIL_HALF + 1.2 or d_yard[j, i] < 0.8:
        continue
    near_water = d_creek[j, i] < creek_half[j, i] + 3.5 or abs(pond_d[j, i] - 1.25) < 0.3
    if rng.random() < (0.5 if near_water else 0.12):
        kind = rng.choice(["bush", "bush", "bush_flowers"])
        add_mesh("Bushes", kind, x, z, rng.uniform(0.6, 1.0), 1.0, (rng.uniform(0.9, 1.05),) * 3, sink=0.08)
for _ in range(220):
    x, z = rng.uniform(-28, 108), rng.uniform(-64, 26)
    j, i = pixel(x, z)
    if d_rail[j, i] < RAIL_HALF + 1.0:
        continue
    near_water = d_creek[j, i] < creek_half[j, i] + 2.6 or abs(pond_d[j, i] - 1.2) < 0.25
    if near_water or (far[j, i] > 0.9 and rng.random() < 0.15):
        kind = rng.choice(["rock_a", "rock_b", "rock_c"])
        scale = rng.uniform(0.18, 0.34) if near_water else rng.uniform(0.25, 0.6)
        add_mesh("Rocks", kind, x, z, scale, scale * 1.6, sink=scale * 0.4)

# Stepping stones on the footpath where it meets the pond.
for x, z, yaw in [(-6.9, -22.6, 0.3), (-7.6, -23.9, 1.1)]:
    rid = resource("ArrayMesh", "res://assets/nature/meshes/stones_round.res")
    nodes.append(("Rocks", "stones_round", f'mesh = ExtResource("{rid}")', transform(x, z, yaw, 0.9, TERRAIN_Y + max(height_at(x, z), -0.3) + 0.01), ["cast_shadow = 0"]))

# --- Masks -------------------------------------------------------------------

dirt = np.maximum.reduce([forecourt, road, footpath * 0.85, fence_strip * 0.9, prop_dirt * 0.95, ballast * 0.9])
wet = np.maximum(water_profile, smoothstep(creek_half + 2.6, creek_half + 0.6, d_creek) * 0.55)
wet = np.maximum(wet, smoothstep(1.5, 1.05, pond_d) * 0.55)
wet = np.maximum(wet, smoothstep(1.4, 0.8, d_stream) * smoothstep(-27.0, -30.0, Z) * 0.5)
puddles = [(6.0, 5.6, 0.9), (13.4, 9.6, 0.7), (11.0, 16.4, 1.0), (12.9, 23.2, 0.8), (3.5, 6.8, 0.6),
           (5.5, -9.0, 0.8), (17.0, -6.2, 0.6), (30.5, -14.5, 1.1), (40.0, -28.0, 0.9), (22.0, -31.0, 0.7),
           (44.0, -4.8, 0.6), (27.5, -3.0, 0.7)]
for index, (px, pz, pr) in enumerate(puddles):
    wet = np.maximum(wet, blob(px, pz, pr, edge=0.35, wobble=0.35, seed=500 + index) * 0.92)

meadow = 0.72 + 0.28 * fbm(6.0, 41)
grass = meadow * (1.0 - dirt) * (1.0 - smoothstep(0.35, 0.8, wet)) * (1.0 - forest_floor * 0.65)
grass = np.where(d_yard <= 0.0, 0.0, grass) * (1.0 - ballast)
# Krull's land is wild until bought: grass there too (Landscape hides it later).
krull = (X > 48.2) & (X < 71.8) & (Z > -35.8) & (Z < -0.2)
grass = np.where(krull, (0.75 + 0.25 * fbm(5.0, 43)) * (1.0 - prop_dirt), grass)
flower_noise = fbm(7.0, 51)
flowers = smoothstep(0.52, 0.72, flower_noise) * (1.0 - dirt) * (1.0 - smoothstep(0.3, 0.7, wet)) * (1.0 - forest_floor)
flowers = np.maximum(flowers, smoothstep(creek_half + 4.0, creek_half + 2.0, d_creek) * 0.5 * (1.0 - smoothstep(0.4, 0.6, wet)))
flowers = np.where(d_yard <= 0.0, 0.0, flowers)
flowers = np.where(krull, smoothstep(0.55, 0.75, flower_noise) * 0.8, flowers) * (1.0 - ballast)

ruts = np.zeros(X.shape)
for side in (-0.85, 0.85):
    ruts = np.maximum(ruts, smoothstep(0.32, 0.1, dist_polyline(offset_polyline(RUTS_PATH, side))))
ruts = ruts * (0.75 + 0.25 * noise(0.8, 61)) * np.maximum(forecourt, road)


def to8(values):
    return np.clip(np.round(values * 255.0), 0, 255).astype(np.uint8)


mask = np.dstack([to8(dirt), to8(grass), to8(wet), to8(flowers)])
extra = np.dstack([to8((height - HEIGHT_MIN) / HEIGHT_RANGE), to8(ruts), to8(forest_floor), to8(1.0 - ballast * 0.5)])
Image.fromarray(mask, "RGBA").save(OUT_MASK)
Image.fromarray(extra, "RGBA").save(OUT_EXTRA)

# --- Scene ---------------------------------------------------------------------

lines = []
ext = [('Script', 'res://scripts/world/Landscape.gd', '1_landscape'),
       ('Material', 'res://assets/materials/ground_terrain.tres', '2_terrain'),
       ('Material', 'res://assets/materials/water.tres', '3_water'),
       ('Material', 'res://assets/materials/atmosphere.tres', '4_atmosphere')]
for path, (kind, rid) in resources.items():
    ext.append((kind, path, rid))
lines.append(f"[gd_scene load_steps={len(ext) + 9} format=3]")
lines.append("")
for kind, path, rid in ext:
    lines.append(f'[ext_resource type="{kind}" path="{path}" id="{rid}"]')
lines += ["",
          '[sub_resource type="PlaneMesh" id="terrain_mesh"]',
          f"custom_aabb = AABB({-(X1 - X0) / 2}, -2, {-(Z1 - Z0) / 2}, {X1 - X0}, 8, {Z1 - Z0})",
          f"size = Vector2({X1 - X0}, {Z1 - Z0})",
          f"subdivide_width = {int((X1 - X0) * 2) - 1}",
          f"subdivide_depth = {int((Z1 - Z0) * 2) - 1}",
          "",
          '[sub_resource type="PlaneMesh" id="water_mesh"]',
          f"size = Vector2({X1 - X0}, {Z1 - Z0})",
          "",
          '[sub_resource type="QuadMesh" id="screen_quad"]',
          "size = Vector2(2, 2)",
          "",
          '[sub_resource type="StandardMaterial3D" id="bridge_concrete"]',
          "albedo_color = Color(0.5, 0.49, 0.45, 1)",
          "roughness = 0.95",
          "",
          '[sub_resource type="StandardMaterial3D" id="bridge_steel"]',
          "albedo_color = Color(0.4, 0.24, 0.15, 1)",
          "metallic = 0.35",
          "roughness = 0.7",
          "",
          '[sub_resource type="BoxMesh" id="bridge_deck"]',
          'material = SubResource("bridge_concrete")',
          f"size = Vector3({BRIDGE_SPAN + 0.6}, 0.3, {RAIL_HALF * 2.0 + 0.3})",
          "",
          '[sub_resource type="BoxMesh" id="bridge_abutment"]',
          'material = SubResource("bridge_concrete")',
          f"size = Vector3(0.7, 1.1, {RAIL_HALF * 2.0 + 0.6})",
          "",
          '[sub_resource type="BoxMesh" id="bridge_beam"]',
          'material = SubResource("bridge_steel")',
          f"size = Vector3({BRIDGE_SPAN + 0.6}, 0.14, 0.14)",
          "",
          '[node name="OutsideScenery" type="Node3D"]',
          'script = ExtResource("1_landscape")',
          "",
          '[node name="Terrain" type="MeshInstance3D" parent="."]',
          f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {(X0 + X1) / 2}, {TERRAIN_Y}, {(Z0 + Z1) / 2})",
          'material_override = ExtResource("2_terrain")',
          'mesh = SubResource("terrain_mesh")',
          "",
          '[node name="Water" type="MeshInstance3D" parent="."]',
          f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {(X0 + X1) / 2}, {WATER_Y}, {(Z0 + Z1) / 2})",
          "cast_shadow = 0",
          'material_override = ExtResource("3_water")',
          'mesh = SubResource("water_mesh")',
          "",
          '[node name="Atmosphere" type="MeshInstance3D" parent="."]',
          "cast_shadow = 0",
          "extra_cull_margin = 16384.0",
          "gi_mode = 0",
          'material_override = ExtResource("4_atmosphere")',
          'mesh = SubResource("screen_quad")',
          ""]
bx = BRIDGE_X
lines += ['[node name="RailBridge" type="Node3D" parent="."]',
          f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {bx:.3f}, 0, {RAIL_Z})",
          "",
          '[node name="Deck" type="MeshInstance3D" parent="RailBridge"]',
          "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.19, 0)",
          'mesh = SubResource("bridge_deck")',
          ""]
for index, side in enumerate((-1.0, 1.0)):
    lines += [f'[node name="Abutment{index + 1}" type="MeshInstance3D" parent="RailBridge"]',
              f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {side * (BRIDGE_SPAN * 0.5 + 0.05):.3f}, -0.62, 0)",
              'mesh = SubResource("bridge_abutment")',
              "",
              f'[node name="Beam{index + 1}" type="MeshInstance3D" parent="RailBridge"]',
              f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.02, {side * (RAIL_HALF + 0.08):.3f})",
              'mesh = SubResource("bridge_beam")',
              ""]
for group in ("Props", "RailBed", "Trees", "Bushes", "Rocks"):
    lines.append(f'[node name="{group}" type="Node3D" parent="."]')
    lines.append("")
counts = {}
for group, name, payload, xform, extra_lines in nodes:
    counts[name] = counts.get(name, 0) + 1
    if payload.startswith("instance="):
        lines.append(f'[node name="{name}_{counts[name]}" parent="{group}" {payload}]')
    else:
        lines.append(f'[node name="{name}_{counts[name]}" type="MeshInstance3D" parent="{group}"]')
        lines.append(payload)
    lines.append(f"transform = {xform}")
    lines += extra_lines
    lines.append("")
open(OUT_SCENE, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
groups = {}
for group, *_ in nodes:
    groups[group] = groups.get(group, 0) + 1
print(f"{OUT_SCENE}: {groups}; masks {W}x{H}; height {height.min():.2f}..{height.max():.2f}")
