"""Yard decoration and fences (Phase 6, T5, docs/yard-decoration.md).

Made from what a scrapyard has lying around, like the older decorations (scrap
gnome, tyre bench, pipe flamingo, bathtub planter). Everything faces -Y (Godot
+Z). Fences run along X like fence_low_a: 4 m long with their post at -2 m;
the gate is 2 m wide and stands open.
"""
import math

import kit
from kit import box, cylinder, group, patch, rivet, sphere, tape, wonk

PENNANTS = ["mustard", "teal", "red", "cream", "plum", "green", "rust_light"]


def _r(low, high):
    return kit._rng.uniform(low, high)


def _segment(name, start, end, thickness, colour, parent):
    """A thin bar from start to end (x, z) at y = 0."""
    dx, dz = end[0] - start[0], end[1] - start[1]
    length = math.hypot(dx, dz)
    angle = math.degrees(math.atan2(-dz, dx))
    return box(name, ((start[0] + end[0]) / 2, 0, (start[1] + end[1]) / 2), (length + thickness, thickness, thickness),
               colour, rotation=(0, angle, 0), bevel=0.0, parent=parent)


def build_bunting():
    """Wimpelkette: two scaffold poles standing in old tyres, a sagging line
    with pennants cut from tarps and worn-out overalls (4 m)."""
    kit.seed(5101)
    root = kit.root("Bunting")
    for side, x in (("W", -1.74), ("E", 1.74)):
        cylinder(f"Tyre{side}", (x, 0, 0.1), 0.26, 0.2, "tyre", vertices=16, bevel=0.06, parent=root)
        cylinder(f"Fill{side}", (x, 0, 0.17), 0.15, 0.1, "soil", vertices=12, parent=root)
        pole = cylinder(f"Pole{side}", (x, 0, 1.3), 0.035, 2.5, "steel", vertices=8, parent=root)
        wonk(pole, 1.5)
        sphere(f"Knob{side}", (x, 0, 2.56), 0.05, "mustard", parent=root)
    count = 11
    points = []
    for index in range(count + 1):
        t = index / count
        x = -1.74 + 3.48 * t
        points.append((x, 2.42 - 0.38 * (1 - (2 * t - 1) ** 2)))
    for index in range(count):
        _segment(f"Line{index}", points[index], points[index + 1], 0.014, "ink", root)
        x = (points[index][0] + points[index + 1][0]) / 2
        z = (points[index][1] + points[index + 1][1]) / 2
        radius = 0.15
        # A triangle pointing down; its top edge hangs on the line.
        cylinder(f"Pennant{index}", (x, 0, z - radius * 0.5 - 0.01), radius, 0.012,
                 PENNANTS[index % len(PENNANTS)], vertices=3, rotation=(90, 90 + _r(-6, 6), 0), bevel=0.0,
                 parent=root)
    return root


def build_birdhouse():
    """Vogelhaus: an old oil can with a bent sheet as roof on a pipe. The
    sparrows like to sit on its ridge (YardBirds perch at 1.93 m)."""
    kit.seed(5102)
    root = kit.root("Birdhouse")
    cylinder("Foot", (0, 0, 0.05), 0.17, 0.1, "steel", vertices=10, parent=root)
    pipe = cylinder("Pipe", (0, 0, 0.8), 0.035, 1.5, "rust", vertices=8, parent=root)
    wonk(pipe, 1.0)
    house = group("House", location=(0, 0, 1.62), parent=root)
    box("Can", (0, 0, 0), (0.3, 0.26, 0.34), "teal", parent=house, bevel=0.03)
    patch("Patch", (0.08, -0.135, -0.09), (0.1, 0.08), "mustard", parent=house, rivets=2)
    cylinder("Hole", (0, -0.13, 0.05), 0.05, 0.02, "ink", vertices=12, rotation=(90, 0, 0), parent=house)
    cylinder("Perch", (0, -0.19, -0.04), 0.012, 0.12, "wood_dark", vertices=6, rotation=(90, 0, 0), parent=house)
    for side, sign in (("L", -1), ("R", 1)):
        box(f"Roof{side}", (sign * 0.09, 0, 0.23), (0.25, 0.38, 0.025), "rust_light", rotation=(0, sign * 35, 0),
            parent=house, bevel=0.008)
    box("Ridge", (0, 0, 0.305), (0.05, 0.4, 0.03), "steel", parent=house, bevel=0.01)
    tape("Tape", (-0.1, -0.135, 0.1), 0.12, parent=house, rotation=(0, 30, 0))
    return root


def build_sunflowers():
    """Sonnenblumen in einem Pflanzkasten aus Palettenholz (1 m)."""
    kit.seed(5103)
    root = kit.root("Sunflowers")
    for index, x in enumerate((-0.36, -0.12, 0.12, 0.36)):
        box(f"Plank{index}", (x, -0.2, 0.18), (0.23, 0.04, 0.34), "wood_light" if index % 2 else "wood", parent=root,
            bevel=0.01, rotation=(0, _r(-2, 2), 0))
    box("Back", (0, 0.2, 0.18), (0.94, 0.04, 0.34), "wood", parent=root, bevel=0.01)
    for side, x in (("L", -0.47), ("R", 0.47)):
        box(f"Side{side}", (x, 0, 0.18), (0.04, 0.44, 0.34), "wood_dark", parent=root, bevel=0.01)
    box("Soil", (0, 0, 0.31), (0.9, 0.38, 0.06), "soil", parent=root, bevel=0.02)
    for index, (x, y, height) in enumerate(((-0.32, 0.05, 1.05), (-0.1, -0.06, 1.32), (0.12, 0.07, 1.18),
                                             (0.33, -0.04, 0.96))):
        stem = cylinder(f"Stem{index}", (x, y, 0.32 + height / 2), 0.018, height, "green", vertices=6, parent=root,
                        bevel=0.0)
        wonk(stem, 3.0)
        for leaf_index, (lz, side) in enumerate(((0.35, 1), (0.6, -1))):
            sphere(f"Leaf{index}_{leaf_index}", (x + side * 0.08, y, 0.32 + height * lz), 0.07, "moss",
                   scale=(1.4, 0.35, 0.6), parent=root)
        head = group(f"Head{index}", location=(x, y - 0.03, 0.34 + height), rotation=(72, 0, _r(-25, 10)),
                     parent=root)
        # Two rings of pointed petals around a dark, domed seed disc. The petals are
        # turned meshes, not groups, so each head bakes into one mesh and one texture.
        for ring, (count, reach, colour) in enumerate(((12, 0.13, "mustard"), (12, 0.1, "wreck_mustard"))):
            for petal in range(count):
                angle = petal * 360.0 / count + ring * 15.0
                leaf = sphere(f"Petal{index}_{ring}_{petal}", (math.cos(math.radians(angle)) * reach,
                              math.sin(math.radians(angle)) * reach, -0.005 + ring * 0.008), 0.06, colour,
                              segments=8, rings=4, scale=(1.25, 0.42, 0.18), parent=head)
                leaf.rotation_euler.z = math.radians(angle)
        sphere(f"Seeds{index}", (0, 0, 0.02), 0.085, "wood_dark", segments=12, rings=6, scale=(1, 1, 0.38),
               parent=head)
    return root


def build_scrap_robot():
    """Schrottroboter: a barrel body on two cans, a bucket head with headlight
    eyes, flexible-pipe arms (one waving), a spring antenna."""
    kit.seed(5104)
    root = kit.root("ScrapRobot")
    box("Base", (0, 0, 0.05), (0.8, 0.62, 0.1), "wood_dark", parent=root, bevel=0.02)
    for side, x in (("L", -0.15), ("R", 0.15)):
        cylinder(f"Leg{side}", (x, 0, 0.32), 0.09, 0.44, "steel_light", vertices=12, parent=root)
        box(f"Boot{side}", (x, -0.05, 0.15), (0.2, 0.3, 0.1), "rubber", parent=root, bevel=0.03)
    body = cylinder("Body", (0, 0, 0.84), 0.27, 0.62, "rust_light", vertices=16, parent=root, bevel=0.03)
    wonk(body, 1.5)
    for index, z in enumerate((0.62, 1.06)):
        kit.torus(f"Hoop{index}", (0, 0, z), 0.27, 0.02, "rust", parent=root)
    box("Panel", (0, -0.26, 0.86), (0.22, 0.04, 0.17), "mustard", parent=root, bevel=0.01)
    for index, (x, colour) in enumerate(((-0.06, "red"), (0.0, "teal"), (0.06, "cream"))):
        cylinder(f"Knob{index}", (x, -0.285, 0.88), 0.02, 0.02, colour, vertices=8, rotation=(90, 0, 0), parent=root)
    patch("Patch", (0.17, -0.2, 0.7), (0.14, 0.12), "teal", parent=root, rotation=(0, 0, -35))
    cylinder("Neck", (0, 0, 1.19), 0.07, 0.08, "steel", vertices=10, parent=root)
    cylinder("Head", (0, 0, 1.36), 0.15, 0.28, "steel", vertices=14, radius_top=0.12, parent=root, bevel=0.02)
    for side, x in (("L", -0.065), ("R", 0.065)):
        cylinder(f"Eye{side}", (x, -0.135, 1.38), 0.045, 0.04, "mustard", vertices=12, rotation=(80, 0, 0),
                 parent=root)
        cylinder(f"Pupil{side}", (x, -0.155, 1.385), 0.018, 0.012, "ink", vertices=8, rotation=(80, 0, 0),
                 parent=root)
    box("Mouth", (0, -0.14, 1.28), (0.12, 0.02, 0.025), "ink", parent=root, bevel=0.0)
    for index in range(4):
        rivet(f"Grill{index}", (-0.045 + index * 0.03, -0.15, 1.28), (90, 0, 0), parent=root, size=0.012)
    for index in range(5):
        kit.torus(f"Spring{index}", (0.04, 0, 1.53 + index * 0.035), 0.022, 0.006, "steel_light", parent=root)
    sphere("AntennaBall", (0.04, 0, 1.73), 0.035, "red", parent=root)
    # Arms: the left hangs, the right waves.
    for side, x, angle, lift in (("L", -0.32, 15, 0.0), ("R", 0.32, -140, 0.1)):
        arm = group(f"Arm{side}", location=(x, 0, 1.0), rotation=(0, angle, 0), parent=root)
        for index in range(5):
            cylinder(f"Pipe{side}{index}", (0, 0, -0.06 - index * 0.075), 0.045, 0.07, "steel_light", vertices=10,
                     parent=arm, bevel=0.01)
        sphere(f"Hand{side}", (0, 0, -0.45 - lift), 0.07, "mustard", parent=arm)
    return root


def build_spool_table():
    """Kabeltrommel als Tisch mit drei Kistenhockern und einer Kanne Blumen."""
    kit.seed(5105)
    root = kit.root("SpoolTable")
    cylinder("Bottom", (0, 0, 0.035), 0.5, 0.07, "wood", vertices=24, parent=root)
    cylinder("Core", (0, 0, 0.38), 0.2, 0.62, "wood_dark", vertices=16, parent=root)
    top = cylinder("Top", (0, 0, 0.73), 0.58, 0.07, "wood_light", vertices=28, parent=root, bevel=0.02)
    wonk(top, 0.8)
    kit.torus("Band", (0, 0, 0.73), 0.58, 0.02, "mustard", parent=root, segments=28)
    for index in range(6):
        angle = math.radians(index * 60 + 15)
        rivet(f"Bolt{index}", (math.cos(angle) * 0.42, math.sin(angle) * 0.42, 0.77), parent=root, size=0.025)
    cylinder("Can", (0.12, 0.05, 0.86), 0.07, 0.2, "teal", vertices=12, parent=root)
    for index, colour in enumerate(("red", "mustard", "cream")):
        angle = math.radians(index * 120)
        cylinder(f"Stalk{index}", (0.12 + math.cos(angle) * 0.03, 0.05 + math.sin(angle) * 0.03, 1.0), 0.008, 0.14,
                 "green", vertices=5, parent=root, bevel=0.0)
        sphere(f"Bloom{index}", (0.12 + math.cos(angle) * 0.05, 0.05 + math.sin(angle) * 0.05, 1.08), 0.04, colour,
               parent=root)
    box("Mug", (-0.2, -0.12, 0.81), (0.07, 0.07, 0.09), "cream", parent=root, bevel=0.015)
    for index, degrees in enumerate((200, 320, 80)):
        angle = math.radians(degrees)
        x, y = math.cos(angle) * 0.8, math.sin(angle) * 0.8
        crate = box(f"Crate{index}", (x, y, 0.21), (0.4, 0.34, 0.42), "wood" if index % 2 else "wood_light",
                    rotation=(0, 0, degrees + 90 + _r(-8, 8)), parent=root, bevel=0.02)
        for slat in range(2):
            box(f"Slat{index}_{slat}", (0, -0.175, -0.08 + slat * 0.16), (0.36, 0.02, 0.05), "wood_dark",
                parent=crate, bevel=0.005)
    return root


def build_fence_picket():
    """Lattenzaun: white pickets, the paint flaking here and there (4 m, 1 m)."""
    kit.seed(5110)
    root = kit.root("FencePicket")
    box("Post", (-2.0, 0, 0.55), (0.12, 0.12, 1.1), "cream", parent=root, bevel=0.03)
    sphere("PostCap", (-2.0, 0, 1.13), 0.06, "cream", parent=root)
    for z in (0.3, 0.74):
        box(f"Rail{z}", (0, 0.05, z), (3.95, 0.04, 0.08), "sand", parent=root, bevel=0.01)
    for index in range(13):
        height = 0.95 + _r(-0.03, 0.03)
        colour = "paper" if index % 5 == 2 else "cream"
        picket = box(f"Picket{index}", (-1.8 + index * 0.3, 0, height / 2), (0.14, 0.035, height), colour,
                     parent=root, bevel=0.015, rotation=(0, _r(-1.5, 1.5), 0))
        box(f"Tip{index}", (0, 0, height / 2), (0.1, 0.035, 0.1), colour, parent=picket, rotation=(0, 45, 0),
            bevel=0.008)
        if index % 4 == 1:
            box(f"Flake{index}", (0.02, -0.02, _r(-0.2, 0.1)), (0.06, 0.004, 0.09), "wood", parent=picket, bevel=0.0)
    return root


def build_fence_tin():
    """Wellblechzaun: rusty and painted corrugated sheets nailed to wooden
    posts, overlapping and a little crooked (4 m, 1.7 m)."""
    kit.seed(5111)
    root = kit.root("FenceTin")
    for name, x in (("PostW", -2.0), ("PostM", 0.0)):
        box(name, (x, 0.1, 0.9), (0.12, 0.12, 1.8), "wood_dark", parent=root, bevel=0.03)
    for z in (0.35, 1.4):
        box(f"Rail{z}", (0, 0.1, z), (3.95, 0.05, 0.09), "wood", parent=root, bevel=0.01)
    colours = ("rust", "teal", "mustard")
    for sheet, centre in enumerate((-1.32, 0.0, 1.32)):
        plate = group(f"Sheet{sheet}", location=(centre, 0, 0.88), rotation=(0, _r(-2.5, 2.5), 0), parent=root)
        colour = colours[sheet]
        height = 1.58 + _r(-0.06, 0.06)
        # A flat sheet with shallow ribs pressed into it.
        box(f"Plate{sheet}", (0, 0.012, 0), (1.38, 0.02, height), colour, parent=plate, bevel=0.006)
        for wave in range(10):
            cylinder(f"Rib{sheet}_{wave}", (-0.62 + wave * 0.138, 0.012, 0.0), 0.03, height - 0.01, colour,
                     vertices=8, parent=plate, bevel=0.0)
        for index in range(3):
            rivet(f"Nail{sheet}_{index}", (-0.45 + index * 0.45, -0.03, 0.52), (90, 0, 0), parent=plate, size=0.018)
        patch(f"Rust{sheet}", (_r(-0.4, 0.4), -0.025, _r(-0.5, 0.2)), (0.22, 0.18),
              "rust_light" if colour != "rust_light" else "rust", parent=plate, rivets=0)
    patch("Patch", (0.7, -0.04, 0.55), (0.3, 0.24), "steel_light", parent=root)
    tape("Tape", (-1.0, -0.035, 1.1), 0.4, parent=root, rotation=(0, -20, 0))
    return root


def build_fence_gate():
    """Gartentor: two posts with caps and a gate leaf of pickets standing open
    into the yard (2 m)."""
    kit.seed(5112)
    root = kit.root("FenceGate")
    for side, x in (("W", -0.95), ("E", 0.95)):
        box(f"Post{side}", (x, 0, 0.6), (0.14, 0.14, 1.2), "wood_dark", parent=root, bevel=0.03)
        cylinder(f"Cap{side}", (x, 0, 1.23), 0.1, 0.06, "rust_light", vertices=10, parent=root)
    leaf = group("Leaf", location=(-0.88, 0.0, 0.0), rotation=(0, 0, 72), parent=root)
    for z in (0.3, 0.8):
        box(f"Bar{z}", (0.85, 0, z), (1.7, 0.04, 0.08), "wood", parent=leaf, bevel=0.01)
    _segment("Brace", (0.1, 0.3), (1.6, 0.8), 0.06, "wood", leaf)
    for index in range(7):
        height = 0.95 if index in (0, 6) else 0.88 + 0.06 * math.sin(index / 6 * math.pi)
        picket = box(f"Picket{index}", (0.1 + index * 0.25, -0.03, height / 2 + 0.05), (0.12, 0.03, height),
                     "teal" if index % 2 else "wood_light", parent=leaf, bevel=0.012)
        box(f"Tip{index}", (0, 0, height / 2), (0.085, 0.03, 0.085), "teal" if index % 2 else "wood_light",
            parent=picket, rotation=(0, 45, 0), bevel=0.006)
    box("Latch", (1.68, -0.05, 0.6), (0.08, 0.03, 0.05), "steel", parent=leaf, bevel=0.005)
    return root


ASSETS = {
    "decor_bunting": (build_bunting, {"focus": (0, 0, 1.3), "ortho_scale": 4.6}),
    "decor_birdhouse": (build_birdhouse, {"focus": (0, 0, 1.0), "ortho_scale": 2.3}),
    "decor_sunflowers": (build_sunflowers, {"focus": (0, 0, 0.8), "ortho_scale": 2.0}),
    "decor_scrap_robot": (build_scrap_robot, {"focus": (0, 0, 0.9), "ortho_scale": 2.2}),
    "decor_spool_table": (build_spool_table, {"focus": (0, 0, 0.5), "ortho_scale": 2.6}),
    "fence_picket": (build_fence_picket, {"focus": (0, 0, 0.5), "ortho_scale": 4.6}),
    "fence_tin": (build_fence_tin, {"focus": (0, 0, 0.9), "ortho_scale": 4.8}),
    "fence_gate": (build_fence_gate, {"focus": (0, 0, 0.6), "ortho_scale": 2.6}),
}
