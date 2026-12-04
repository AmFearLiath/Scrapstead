"""The neighbours (docs/neighbors.md): Benno from the garage, Mrs Pohl and
Lotte (9). Same pivoted groups as the player and the staff (LegL/LegR, Torso
with Head, ArmL/ArmR, optional Basket) so PlayerAnimator can move them.
Face -Y (Godot +Z).
"""
import kit
from kit import box, cylinder, group, patch, sphere, torus


def _face(head, hz, brow="steel_light", smile=0.08):
    sphere("Nose", (0, -0.2, 1.33 + hz), 0.04, "skin", parent=head, scale=(1, 1, 1.2))
    for side, x in (("L", -0.07), ("R", 0.07)):
        sphere(f"Eye{side}", (x, -0.18, 1.4 + hz), 0.022, "ink", parent=head)
        box(f"Brow{side}", (x, -0.19, 1.445 + hz), (0.07, 0.02, 0.016), brow, parent=head, bevel=0.006,
            rotation=(0, -6 if side == "L" else 6, 0))
    box("Smile", (0, -0.195, 1.28 + hz), (smile, 0.02, 0.016), "ink", parent=head, bevel=0.006)
    sphere("EarL", (-0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    sphere("EarR", (0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)


def build_benno():
    """Benno, the old mechanic: oily blue overall, flat cap, big grey moustache,
    a red rag in his back pocket and a belly that has seen many sausages."""
    kit.seed(301)
    root = kit.root("BennoModel")
    hip_z = 0.6
    for side, x in (("L", -0.13), ("R", 0.13)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Boot{side}", (0, -0.04, 0.07 - hip_z), (0.18, 0.31, 0.14), "wood_dark", parent=leg, bevel=0.04)
        box(f"Shin{side}", (0, 0.0, 0.36 - hip_z), (0.17, 0.17, 0.5), "steel", parent=leg, bevel=0.04)
        if side == "R":
            patch("OilStain", (0, -0.09, 0.3 - hip_z), (0.08, 0.1), "ink", parent=leg, rivets=0)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    box("Overall", (0, 0.0, 0.88 - hip_z), (0.52, 0.36, 0.54), "steel", parent=torso, bevel=0.14)
    sphere("Belly", (0, -0.1, 0.8 - hip_z), 0.22, "steel", parent=torso, scale=(1.1, 0.8, 0.9))
    box("Zip", (0, -0.27, 0.92 - hip_z), (0.03, 0.01, 0.4), "steel_light", parent=torso, bevel=0.0)
    box("ChestPocket", (-0.12, -0.19, 1.0 - hip_z), (0.13, 0.02, 0.11), "steel_light", parent=torso, bevel=0.02)
    cylinder("Screwdriver", (-0.1, -0.2, 1.07 - hip_z), 0.014, 0.14, "red", vertices=6, parent=torso)
    box("NameTag", (0.12, -0.19, 1.02 - hip_z), (0.12, 0.01, 0.05), "cream", parent=torso, bevel=0.0)
    box("Rag", (0.18, 0.18, 0.66 - hip_z), (0.1, 0.03, 0.16), "red", parent=torso, bevel=0.02, rotation=(0, 10, 0))
    box("Belt", (0, 0, 0.64 - hip_z), (0.5, 0.36, 0.06), "ink", parent=torso, bevel=0.02)
    shoulder_z = 1.08 - hip_z
    for side, x, angle in (("L", -0.31, 8), ("R", 0.31, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        box(f"Sleeve{side}", (0, 0.0, -0.16), (0.14, 0.15, 0.32), "steel", parent=arm, bevel=0.05)
        box(f"Forearm{side}", (0, 0.0, -0.38), (0.11, 0.12, 0.14), "skin", parent=arm, bevel=0.04)
        sphere(f"Hand{side}", (0, -0.02, -0.5), 0.08, "skin", parent=arm, scale=(1, 1, 1.1))
        sphere(f"Grease{side}", (0, -0.05, -0.53), 0.04, "ink", parent=arm)
    head = group("Head", location=(0, 0, 1.16 - hip_z), parent=torso)
    hz = -1.16
    sphere("Skull", (0, -0.01, 1.36 + hz), 0.205, "skin", segments=14, rings=8, parent=head, scale=(1.05, 0.95, 1.0))
    _face(head, hz, brow="cream", smile=0.06)
    # The moustache: his pride.
    for side, x in (("L", -0.06), ("R", 0.06)):
        sphere(f"Moustache{side}", (x, -0.2, 1.3 + hz), 0.055, "cream", parent=head, scale=(1.4, 0.6, 0.55))
    sphere("SideHairL", (-0.18, 0.04, 1.37 + hz), 0.06, "cream", parent=head)
    sphere("SideHairR", (0.18, 0.04, 1.37 + hz), 0.06, "cream", parent=head)
    # Flat cap.
    sphere("Cap", (0, 0.01, 1.48 + hz), 0.215, "wood_dark", segments=14, rings=8, parent=head, scale=(1.05, 1.1, 0.5))
    box("CapPeak", (0, -0.2, 1.47 + hz), (0.3, 0.14, 0.03), "wood_dark", parent=head, bevel=0.02,
        rotation=(-10, 0, 0))
    return root


def build_pohl():
    """Mrs Pohl: retired, a hand-knitted moss cardigan, plum skirt, white curls,
    round glasses and a wicker basket on her back (her cellar never ends)."""
    kit.seed(302)
    root = kit.root("PohlModel")
    hip_z = 0.58
    for side, x in (("L", -0.1), ("R", 0.1)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Shoe{side}", (0, -0.03, 0.05 - hip_z), (0.13, 0.24, 0.1), "plum", parent=leg, bevel=0.04)
        box(f"Stocking{side}", (0, 0.0, 0.25 - hip_z), (0.1, 0.11, 0.34), "sand", parent=leg, bevel=0.04)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    box("Skirt", (0, 0.0, 0.5 - hip_z), (0.44, 0.34, 0.32), "plum", parent=torso, bevel=0.1)
    box("Cardigan", (0, 0.0, 0.86 - hip_z), (0.44, 0.3, 0.46), "moss", parent=torso, bevel=0.12)
    box("Blouse", (0, -0.15, 0.96 - hip_z), (0.12, 0.02, 0.26), "cream", parent=torso, bevel=0.02)
    for index in range(3):
        cylinder(f"Button{index}", (0.07, -0.16, 0.72 + index * 0.1 - hip_z), 0.018, 0.012, "wood_dark", vertices=8,
                 parent=torso, rotation=(90, 0, 0))
    box("Brooch", (-0.12, -0.16, 0.98 - hip_z), (0.05, 0.01, 0.05), "brass", parent=torso, bevel=0.01)
    shoulder_z = 1.05 - hip_z
    for side, x, angle in (("L", -0.27, 8), ("R", 0.27, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        box(f"Sleeve{side}", (0, 0.0, -0.18), (0.12, 0.13, 0.36), "moss", parent=arm, bevel=0.05)
        box(f"Cuff{side}", (0, 0.0, -0.36), (0.13, 0.14, 0.04), "cream", parent=arm, bevel=0.01)
        sphere(f"Hand{side}", (0, -0.02, -0.45), 0.07, "skin", parent=arm, scale=(1, 1, 1.1))
    head = group("Head", location=(0, 0, 1.12 - hip_z), parent=torso)
    hz = -1.14
    sphere("Skull", (0, -0.01, 1.34 + hz), 0.19, "skin", segments=14, rings=8, parent=head, scale=(1.0, 0.95, 1.02))
    _face(head, hz - 0.02, brow="cream", smile=0.07)
    for side, x in (("L", -0.07), ("R", 0.07)):
        torus(f"Glasses{side}", (x, -0.19, 1.38 + hz), 0.04, 0.008, "brass", parent=head, rotation=(90, 0, 0))
    box("Bridge", (0, -0.2, 1.38 + hz), (0.05, 0.01, 0.01), "brass", parent=head, bevel=0.0)
    # White curls.
    for index, (x, y, z) in enumerate([(0, 0.04, 1.5), (-0.12, 0.03, 1.46), (0.12, 0.03, 1.46), (-0.16, 0.06, 1.36),
                                       (0.16, 0.06, 1.36), (0, 0.14, 1.42), (-0.08, 0.12, 1.5), (0.08, 0.12, 1.5)]):
        sphere(f"Curl{index}", (x, y, z + hz), 0.09, "cream", parent=head)
    basket = group("Basket", location=(0, 0.22, 0.9 - hip_z), parent=torso)
    box("Wicker", (0, 0.03, -0.04), (0.34, 0.22, 0.28), "wood_light", parent=basket, bevel=0.04)
    for index in range(3):
        box(f"Weave{index}", (0, 0.145, -0.12 + index * 0.08), (0.35, 0.01, 0.025), "wood", parent=basket, bevel=0.0)
    torus("Handle", (0, 0.03, 0.12), 0.12, 0.015, "wood", parent=basket, rotation=(90, 0, 90))
    fill = group("BasketFill", location=(0, 0.03, -0.1), parent=basket)
    box("Cloth", (0, 0, 0.2), (0.3, 0.18, 0.08), "red", parent=fill, bevel=0.03)
    cylinder("Jar", (0.07, 0, 0.28), 0.05, 0.12, "glass", vertices=10, parent=fill)
    return root


def build_lotte():
    """Lotte, nine: red dungarees over a striped mustard shirt, copper pigtails,
    a plaster on the knee and a backpack full of cans 'for the robot'."""
    kit.seed(303)
    root = kit.root("LotteModel")
    hip_z = 0.42
    for side, x in (("L", -0.08), ("R", 0.08)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Sneaker{side}", (0, -0.03, 0.05 - hip_z), (0.12, 0.22, 0.1), "teal", parent=leg, bevel=0.04)
        box(f"Sole{side}", (0, -0.03, 0.01 - hip_z), (0.13, 0.23, 0.02), "cream", parent=leg, bevel=0.01)
        box(f"Shin{side}", (0, 0.0, 0.24 - hip_z), (0.11, 0.12, 0.32), "red", parent=leg, bevel=0.04)
        if side == "L":
            box("Plaster", (0, -0.065, 0.3 - hip_z), (0.06, 0.01, 0.03), "sand", parent=leg, bevel=0.0)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    box("Shirt", (0, 0.0, 0.64 - hip_z), (0.32, 0.22, 0.36), "mustard", parent=torso, bevel=0.09)
    for index in range(3):
        box(f"Stripe{index}", (0, 0.0, 0.54 + index * 0.1 - hip_z), (0.33, 0.23, 0.025), "cream", parent=torso,
            bevel=0.0)
    box("Bib", (0, -0.1, 0.58 - hip_z), (0.24, 0.05, 0.26), "red", parent=torso, bevel=0.03)
    box("Pants", (0, 0.0, 0.45 - hip_z), (0.33, 0.23, 0.12), "red", parent=torso, bevel=0.04)
    patch("Heart", (0, -0.13, 0.6 - hip_z), (0.06, 0.05), "mustard", parent=torso, rivets=0)
    shoulder_z = 0.78 - hip_z
    for side, x, angle in (("L", -0.2, 10), ("R", 0.2, -10)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        box(f"Sleeve{side}", (0, 0.0, -0.08), (0.1, 0.1, 0.16), "mustard", parent=arm, bevel=0.04)
        box(f"Forearm{side}", (0, 0.0, -0.2), (0.08, 0.08, 0.12), "skin", parent=arm, bevel=0.03)
        sphere(f"Hand{side}", (0, -0.01, -0.29), 0.055, "skin", parent=arm)
    head = group("Head", location=(0, 0, 0.84 - hip_z), parent=torso)
    # A child's head: proportionally big, drawn at the adult height and lowered.
    hz = -1.22
    sphere("Skull", (0, -0.01, 1.36 + hz), 0.19, "skin", segments=14, rings=8, parent=head)
    _face(head, hz, brow="copper", smile=0.09)
    for side, x in (("L", -0.1), ("R", 0.1)):
        sphere(f"Freckles{side}", (x, -0.17, 1.33 + hz), 0.018, "rust_light", parent=head)
    sphere("Hair", (0, 0.03, 1.43 + hz), 0.2, "copper", segments=14, rings=8, parent=head, scale=(1.04, 1.04, 0.82))
    box("Fringe", (0, -0.15, 1.5 + hz), (0.24, 0.05, 0.06), "copper", parent=head, bevel=0.02)
    for side, x in (("L", -0.2), ("R", 0.2)):
        sphere(f"Tie{side}", (x, 0.05, 1.36 + hz), 0.03, "teal", parent=head)
        cylinder(f"Pigtail{side}", (x * 1.2, 0.06, 1.25 + hz), 0.045, 0.2, "copper", vertices=8, parent=head,
                 rotation=(0, -25 if side == "L" else 25, 0))
    basket = group("Basket", location=(0, 0.17, 0.64 - hip_z), parent=torso)
    box("Backpack", (0, 0.02, 0.0), (0.26, 0.14, 0.28), "teal", parent=basket, bevel=0.05)
    box("Flap", (0, 0.02, 0.12), (0.27, 0.15, 0.06), "plum", parent=basket, bevel=0.03)
    fill = group("BasketFill", location=(0, 0.02, 0.0), parent=basket)
    cylinder("Can", (0.05, 0, 0.18), 0.04, 0.1, "alu", vertices=10, parent=fill)
    return root


def build_repair_box():
    """Benno's repair box at the gate (end of his story): an open wooden crate
    on two bricks, a hand-painted board 'Benno repariert' on a stake and a
    broken radio waiting inside. Front faces -Y."""
    kit.seed(304)
    root = kit.root("RepairBox")
    for side, x in (("L", -0.28), ("R", 0.28)):
        box(f"Brick{side}", (x, 0, 0.05), (0.18, 0.4, 0.1), "rust_light", parent=root, bevel=0.01, jitter=0.004)
    box("Floor", (0, 0, 0.12), (0.8, 0.5, 0.04), "wood_dark", parent=root, bevel=0.01)
    for index, z in enumerate((0.2, 0.33)):
        box(f"Front{index}", (0, -0.24, z), (0.8, 0.03, 0.11), "wood_light", parent=root, bevel=0.01, jitter=0.004)
        box(f"Back{index}", (0, 0.24, z), (0.8, 0.03, 0.11), "wood", parent=root, bevel=0.01, jitter=0.004)
        box(f"SideL{index}", (-0.39, 0, z), (0.03, 0.46, 0.11), "wood", parent=root, bevel=0.01)
        box(f"SideR{index}", (0.39, 0, z), (0.03, 0.46, 0.11), "wood", parent=root, bevel=0.01)
    box("Radio", (-0.12, 0.02, 0.27), (0.3, 0.16, 0.2), "mustard", parent=root, bevel=0.03, rotation=(0, 0, 12))
    cylinder("Speaker", (-0.17, -0.07, 0.28), 0.055, 0.02, "ink", vertices=12, parent=root, rotation=(90, 0, 12))
    cylinder("Antenna", (-0.02, 0.05, 0.47), 0.008, 0.26, "steel_light", vertices=6, parent=root, rotation=(0, 28, 0))
    box("Toaster", (0.2, 0.04, 0.24), (0.2, 0.14, 0.16), "steel_light", parent=root, bevel=0.03)
    cylinder("Stake", (0.3, 0.3, 0.5), 0.025, 1.0, "wood_dark", vertices=6, parent=root)
    box("Board", (0.3, 0.27, 0.86), (0.5, 0.03, 0.26), "cream", parent=root, bevel=0.02)
    box("Stripe", (0.3, 0.255, 0.955), (0.44, 0.01, 0.022), "red", parent=root, bevel=0.0)
    return root


ASSETS = {
    "repair_box": (build_repair_box, {"focus": (0, 0, 0.4), "ortho_scale": 1.6}),
    "benno_model": (build_benno, {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "pohl_model": (build_pohl, {"focus": (0, 0, 0.8), "ortho_scale": 2.2}),
    "lotte_model": (build_lotte, {"focus": (0, 0, 0.6), "ortho_scale": 1.8}),
}
