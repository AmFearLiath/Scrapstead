"""Yard sign per business level (docs/business-levels.md). The name is not
modelled: Godot draws it as a Label3D on the board, so every sign keeps a plain
board face at y = -FRONT around BOARD_Z. Faces -Y (Godot +Z).
Level 0: one crooked plank. 1: planks on two posts. 2: framed painted board
with a little roof. 3: steel sign with two lamps.
"""
import kit
from kit import box, cylinder, patch, rivet, sphere, wonk

BOARD_Z = 1.7


def build_yard_sign_0():
    kit.seed(301)
    root = kit.root("YardSign0")
    box("Post", (0.55, 0.06, 0.95), (0.11, 0.11, 1.9), "wood_dark", parent=root, bevel=0.02,
        rotation=(0, 4, 0))
    board = box("Board", (0, 0, BOARD_Z), (1.7, 0.07, 0.42), "wood_light", parent=root, bevel=0.025,
                rotation=(0, -5, 0))
    wonk(board, 2.0)
    for index, x in enumerate((-0.6, 0.48)):
        rivet(f"Nail{index}", (x, -0.045, BOARD_Z + 0.1), (90, 0, 0), "steel", parent=root, size=0.025)
    box("Wire", (-0.2, 0.0, BOARD_Z + 0.32), (0.02, 0.02, 0.3), "steel", parent=root, bevel=0.0,
        rotation=(0, 25, 0))
    return root


def build_yard_sign_1():
    kit.seed(311)
    root = kit.root("YardSign1")
    for side, x in (("L", -0.95), ("R", 0.95)):
        box(f"Post{side}", (x, 0.06, 1.0), (0.12, 0.12, 2.0), "wood_dark", parent=root, bevel=0.02,
            rotation=(0, kit._rng.uniform(-2, 2), 0))
    for index, (z, colour) in enumerate(((BOARD_Z + 0.17, "wood_light"), (BOARD_Z - 0.17, "wood"))):
        plank = box(f"Plank{index}", (0, 0, z), (2.2, 0.07, 0.33), colour, parent=root, bevel=0.02)
        wonk(plank, 1.2)
    for side, x in (("L", -0.95), ("R", 0.95)):
        box(f"Strap{side}", (x, -0.045, BOARD_Z), (0.08, 0.01, 0.74), "rust_light", parent=root, bevel=0.005)
        for z in (BOARD_Z + 0.25, BOARD_Z - 0.25):
            rivet(f"Bolt{side}{z:.2f}", (x, -0.055, z), (90, 0, 0), "steel_light", parent=root, size=0.03)
    patch("Patch", (0.62, -0.045, BOARD_Z - 0.2), (0.3, 0.16), "teal", parent=root, rotation=(90, 0, 0), rivets=2)
    return root


def build_yard_sign_2():
    kit.seed(321)
    root = kit.root("YardSign2")
    for side, x in (("L", -1.2), ("R", 1.2)):
        box(f"Post{side}", (x, 0.06, 1.15), (0.14, 0.14, 2.3), "wood_dark", parent=root, bevel=0.025)
        box(f"Foot{side}", (x, 0.06, 0.1), (0.3, 0.3, 0.2), "sandstone", parent=root, bevel=0.04)
    box("Frame", (0, 0.01, BOARD_Z), (2.5, 0.08, 0.92), "teal", parent=root, bevel=0.03)
    box("Board", (0, 0, BOARD_Z), (2.3, 0.08, 0.76), "cream", parent=root, bevel=0.01)
    box("Stripe", (0, -0.043, BOARD_Z - 0.3), (2.2, 0.005, 0.06), "rust_light", parent=root, bevel=0.0)
    roof = box("Roof", (0, 0.06, BOARD_Z + 0.58), (2.8, 0.42, 0.07), "rust_light", parent=root, bevel=0.02,
               rotation=(-14, 0, 0))
    wonk(roof, 0.8)
    for index, x in enumerate((-0.9, 0.0, 0.9)):
        rivet(f"RoofRivet{index}", (x, -0.12, BOARD_Z + 0.55), (76, 0, 0), "steel_light", parent=root)
    return root


def build_yard_sign_3():
    kit.seed(331)
    root = kit.root("YardSign3")
    for side, x in (("L", -1.45), ("R", 1.45)):
        box(f"Post{side}", (x, 0.06, 1.25), (0.16, 0.16, 2.5), "steel", parent=root, bevel=0.02)
        box(f"Foot{side}", (x, 0.06, 0.06), (0.36, 0.36, 0.12), "steel_light", parent=root, bevel=0.02)
    box("Frame", (0, 0.02, BOARD_Z), (3.0, 0.1, 1.0), "steel", parent=root, bevel=0.03)
    box("Border", (0, 0.01, BOARD_Z), (2.86, 0.1, 0.88), "mustard", parent=root, bevel=0.02)
    box("Board", (0, 0, BOARD_Z), (2.72, 0.1, 0.76), "ink", parent=root, bevel=0.01)
    for side, x in (("L", -1.0), ("R", 1.0)):
        box(f"LampArm{side}", (x, -0.25, BOARD_Z + 0.62), (0.05, 0.5, 0.05), "steel", parent=root, bevel=0.01)
        cylinder(f"LampShade{side}", (x, -0.48, BOARD_Z + 0.58), 0.12, 0.12, "teal", vertices=12, parent=root)
        sphere(f"LampBulb{side}", (x, -0.48, BOARD_Z + 0.5), 0.06, "cream", parent=root)
    for x in (-1.3, 1.3):
        for z in (BOARD_Z + 0.4, BOARD_Z - 0.4):
            rivet(f"Bolt{x}{z:.2f}", (x, -0.06, z), (90, 0, 0), "steel_light", parent=root, size=0.03)
    return root


ASSETS = {
    "yard_sign_0": (build_yard_sign_0, {"focus": (0, 0, 1.2), "ortho_scale": 2.8}),
    "yard_sign_1": (build_yard_sign_1, {"focus": (0, 0, 1.2), "ortho_scale": 3.0}),
    "yard_sign_2": (build_yard_sign_2, {"focus": (0, 0, 1.3), "ortho_scale": 3.4}),
    "yard_sign_3": (build_yard_sign_3, {"focus": (0, 0, 1.4), "ortho_scale": 3.8}),
}
