"""Second employee: Hanna (docs/second-employee.md), former shift supervisor at
the can factory the scrap press came from. Same pivoted groups as the player
and Juri (LegL/LegR, Torso with Head, ArmL/ArmR, Basket with BasketFill) so
PlayerAnimator can move her. Faces -Y (Godot +Z). Height about 1.7 m.
"""
import kit
from kit import box, cylinder, group, patch, sphere, torus


def build_hanna():
    kit.seed(171)
    root = kit.root("HannaModel")
    hip_z = 0.6
    for side, x in (("L", -0.12), ("R", 0.12)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Boot{side}", (0, -0.04, 0.07 - hip_z), (0.17, 0.3, 0.14), "ink", parent=leg, bevel=0.04)
        box(f"Toecap{side}", (0, -0.17, 0.07 - hip_z), (0.16, 0.05, 0.1), "steel", parent=leg, bevel=0.02)
        box(f"Shin{side}", (0, 0.0, 0.36 - hip_z), (0.15, 0.16, 0.5), "teal", parent=leg, bevel=0.04)
        if side == "L":
            patch("KneePatch", (0, -0.085, 0.38 - hip_z), (0.09, 0.07), "rust_light", parent=leg, rivets=2)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    # Mustard work shirt under teal bib overalls.
    box("Shirt", (0, 0.01, 0.88 - hip_z), (0.46, 0.3, 0.52), "mustard", parent=torso, bevel=0.12)
    box("Bib", (0, -0.13, 0.84 - hip_z), (0.34, 0.06, 0.4), "teal", parent=torso, bevel=0.04)
    box("BibPocket", (0, -0.165, 0.9 - hip_z), (0.16, 0.02, 0.12), "teal", parent=torso, bevel=0.02)
    cylinder("Pencil", (0.04, -0.17, 0.98 - hip_z), 0.012, 0.14, "red", vertices=6, parent=torso, rotation=(0, 12, 0))
    for side, x in (("L", -0.13), ("R", 0.13)):
        box(f"Strap{side}", (x, -0.06, 1.05 - hip_z), (0.06, 0.24, 0.04), "teal", parent=torso, bevel=0.01,
            rotation=(-60, 0, 0))
        cylinder(f"Button{side}", (x, -0.165, 1.02 - hip_z), 0.022, 0.015, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
    box("Belt", (0, 0, 0.64 - hip_z), (0.48, 0.32, 0.07), "wood_dark", parent=torso, bevel=0.02)
    box("Holster", (0.22, -0.08, 0.58 - hip_z), (0.08, 0.06, 0.14), "wood_dark", parent=torso, bevel=0.015)
    box("Wrench", (0.22, -0.12, 0.6 - hip_z), (0.025, 0.02, 0.24), "steel_light", parent=torso, bevel=0.005)
    shoulder_z = 1.08 - hip_z
    for side, x, angle in (("L", -0.29, 8), ("R", 0.29, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        box(f"Sleeve{side}", (0, 0.0, -0.13), (0.13, 0.14, 0.26), "mustard", parent=arm, bevel=0.05)
        box(f"Roll{side}", (0, 0.0, -0.27), (0.14, 0.15, 0.05), "mustard", parent=arm, bevel=0.02)
        box(f"Forearm{side}", (0, 0.0, -0.37), (0.1, 0.11, 0.18), "skin", parent=arm, bevel=0.04)
        sphere(f"Glove{side}", (0, -0.02, -0.5), 0.085, "rust_light", parent=arm, scale=(1, 1, 1.1))
    neck_z = 1.16 - hip_z
    head = group("Head", location=(0, 0, neck_z), parent=torso)
    hz = -1.16
    sphere("Skull", (0, -0.01, 1.36 + hz), 0.2, "skin", segments=14, rings=8, parent=head, scale=(1.0, 0.95, 1.02))
    sphere("Nose", (0, -0.2, 1.33 + hz), 0.04, "skin", parent=head, scale=(1, 1, 1.2))
    for side, x in (("L", -0.07), ("R", 0.07)):
        sphere(f"Eye{side}", (x, -0.18, 1.4 + hz), 0.022, "ink", parent=head)
        box(f"Brow{side}", (x, -0.19, 1.44 + hz), (0.07, 0.02, 0.016), "steel_light", parent=head, bevel=0.006,
            rotation=(0, -6 if side == "L" else 6, 0))
        box(f"Laugh{side}", (x * 1.5, -0.17, 1.36 + hz), (0.03, 0.01, 0.008), "rust_light", parent=head, bevel=0.0,
            rotation=(0, 30 if side == "L" else -30, 0))
    box("Smile", (0, -0.195, 1.28 + hz), (0.08, 0.02, 0.016), "ink", parent=head, bevel=0.006)
    sphere("EarL", (-0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    sphere("EarR", (0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    # Grey hair with a bun, safety goggles pushed up on the forehead.
    sphere("Hair", (0, 0.03, 1.43 + hz), 0.205, "steel_light", segments=14, rings=8, parent=head,
           scale=(1.04, 1.04, 0.85))
    sphere("Bun", (0, 0.17, 1.55 + hz), 0.085, "steel_light", parent=head)
    cylinder("HairPin", (0.02, 0.17, 1.6 + hz), 0.008, 0.16, "red", vertices=6, parent=head, rotation=(0, 70, 20))
    torus("GoggleBand", (0, 0.01, 1.48 + hz), 0.205, 0.015, "ink", parent=head, rotation=(8, 0, 0))
    for side, x in (("L", -0.07), ("R", 0.07)):
        cylinder(f"Goggle{side}", (x, -0.19, 1.5 + hz), 0.05, 0.04, "glass", vertices=12, parent=head,
                 rotation=(80, 0, 0))
    # A steel tote on a back frame instead of Juri's crate.
    basket = group("Basket", location=(0, 0.24, 0.92 - hip_z), parent=torso)
    for side, x in (("L", -0.18), ("R", 0.18)):
        box(f"Frame{side}", (x, 0.0, 0.0), (0.04, 0.04, 0.56), "steel", parent=basket, bevel=0.01)
    box("ToteBody", (0, 0.04, -0.03), (0.4, 0.25, 0.32), "steel_light", parent=basket, bevel=0.03)
    box("ToteRim", (0, 0.04, 0.14), (0.42, 0.27, 0.03), "red", parent=basket, bevel=0.01)
    box("ToteLabel", (0, 0.17, -0.04), (0.16, 0.005, 0.07), "cream", parent=basket, bevel=0.0)
    fill = group("BasketFill", location=(0, 0.04, -0.12), parent=basket)
    box("FillCore", (0, 0, 0.2), (0.34, 0.2, 0.38), "steel", parent=fill, bevel=0.04)
    cylinder("FillPipe", (0.07, 0.02, 0.44), 0.03, 0.32, "copper", vertices=8, parent=fill, rotation=(12, -20, 0))
    torus("FillWire", (-0.06, 0.0, 0.42), 0.07, 0.016, "rust_light", parent=fill, rotation=(70, 0, 0))
    return root



def build_ole():
    kit.seed(181)
    root = kit.root("OleModel")
    hip_z = 0.6
    for side, x in (("L", -0.12), ("R", 0.12)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Boot{side}", (0, -0.04, 0.07 - hip_z), (0.17, 0.3, 0.14), "ink", parent=leg, bevel=0.04)
        box(f"Toecap{side}", (0, -0.17, 0.07 - hip_z), (0.16, 0.05, 0.1), "steel", parent=leg, bevel=0.02)
        box(f"Shin{side}", (0, 0.0, 0.36 - hip_z), (0.15, 0.16, 0.5), "plum", parent=leg, bevel=0.04)
        if side == "L":
            patch("KneePatch", (0, -0.085, 0.38 - hip_z), (0.1, 0.08), "ink", parent=leg, rivets=0)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    # Cream shirt under plum overalls, oil on the knees.
    box("Shirt", (0, 0.01, 0.88 - hip_z), (0.5, 0.32, 0.54), "cream", parent=torso, bevel=0.12)
    box("Bib", (0, -0.13, 0.84 - hip_z), (0.34, 0.06, 0.4), "plum", parent=torso, bevel=0.04)
    box("BibPocket", (0, -0.165, 0.9 - hip_z), (0.16, 0.02, 0.12), "plum", parent=torso, bevel=0.02)
    box("Rag", (-0.1, -0.17, 0.95 - hip_z), (0.1, 0.02, 0.14), "red", parent=torso, bevel=0.01)
    for side, x in (("L", -0.13), ("R", 0.13)):
        box(f"Strap{side}", (x, -0.06, 1.05 - hip_z), (0.06, 0.24, 0.04), "plum", parent=torso, bevel=0.01,
            rotation=(-60, 0, 0))
        cylinder(f"Button{side}", (x, -0.165, 1.02 - hip_z), 0.022, 0.015, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
    box("Belt", (0, 0, 0.64 - hip_z), (0.48, 0.32, 0.07), "wood_dark", parent=torso, bevel=0.02)
    box("Holster", (0.22, -0.08, 0.58 - hip_z), (0.08, 0.06, 0.14), "wood_dark", parent=torso, bevel=0.015)
    box("Wrench", (0.22, -0.12, 0.6 - hip_z), (0.03, 0.02, 0.3), "steel_light", parent=torso, bevel=0.005)
    shoulder_z = 1.08 - hip_z
    for side, x, angle in (("L", -0.29, 8), ("R", 0.29, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        box(f"Sleeve{side}", (0, 0.0, -0.13), (0.14, 0.15, 0.26), "cream", parent=arm, bevel=0.05)
        box(f"Roll{side}", (0, 0.0, -0.27), (0.15, 0.16, 0.05), "cream", parent=arm, bevel=0.02)
        box(f"Forearm{side}", (0, 0.0, -0.37), (0.1, 0.11, 0.18), "skin", parent=arm, bevel=0.04)
        sphere(f"Glove{side}", (0, -0.02, -0.5), 0.085, "ink", parent=arm, scale=(1, 1, 1.1))
    neck_z = 1.16 - hip_z
    head = group("Head", location=(0, 0, neck_z), parent=torso)
    hz = -1.16
    sphere("Skull", (0, -0.01, 1.36 + hz), 0.2, "skin", segments=14, rings=8, parent=head, scale=(1.0, 0.95, 1.02))
    sphere("Nose", (0, -0.2, 1.33 + hz), 0.04, "skin", parent=head, scale=(1, 1, 1.2))
    for side, x in (("L", -0.07), ("R", 0.07)):
        sphere(f"Eye{side}", (x, -0.18, 1.4 + hz), 0.022, "ink", parent=head)
        box(f"Brow{side}", (x, -0.19, 1.44 + hz), (0.07, 0.02, 0.016), "steel_light", parent=head, bevel=0.006,
            rotation=(0, -6 if side == "L" else 6, 0))
        box(f"Laugh{side}", (x * 1.5, -0.17, 1.36 + hz), (0.03, 0.01, 0.008), "rust_light", parent=head, bevel=0.0,
            rotation=(0, 30 if side == "L" else -30, 0))
    box("Smile", (0, -0.195, 1.28 + hz), (0.08, 0.02, 0.016), "ink", parent=head, bevel=0.006)
    sphere("EarL", (-0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    sphere("EarR", (0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    # Short dark hair under a mustard cap, a full beard, a pencil behind the ear.
    sphere("Hair", (0, 0.03, 1.42 + hz), 0.205, "wood_dark", segments=14, rings=8, parent=head,
           scale=(1.04, 1.04, 0.7))
    cylinder("Cap", (0, 0.02, 1.53 + hz), 0.215, 0.14, "mustard", vertices=16, parent=head)
    sphere("CapTop", (0, 0.02, 1.6 + hz), 0.215, "mustard", parent=head, scale=(1, 1, 0.35))
    box("CapPeak", (0, -0.2, 1.47 + hz), (0.28, 0.16, 0.025), "mustard", parent=head, bevel=0.01,
        rotation=(-8, 0, 0))
    sphere("Beard", (0, -0.1, 1.27 + hz), 0.15, "wood_dark", parent=head, scale=(1.05, 0.75, 0.8))
    box("Moustache", (0, -0.2, 1.31 + hz), (0.12, 0.03, 0.03), "wood_dark", parent=head, bevel=0.01)
    cylinder("EarPencil", (0.2, -0.02, 1.4 + hz), 0.01, 0.13, "red", vertices=6, parent=head, rotation=(70, 0, 0))
    # A steel tote on a back frame instead of Juri's crate.
    basket = group("Basket", location=(0, 0.24, 0.92 - hip_z), parent=torso)
    for side, x in (("L", -0.18), ("R", 0.18)):
        box(f"Frame{side}", (x, 0.0, 0.0), (0.04, 0.04, 0.56), "steel", parent=basket, bevel=0.01)
    box("ToteBody", (0, 0.04, -0.03), (0.4, 0.25, 0.32), "red", parent=basket, bevel=0.03)
    box("ToteRim", (0, 0.04, 0.14), (0.42, 0.27, 0.03), "steel_light", parent=basket, bevel=0.01)
    box("ToteLabel", (0, 0.17, -0.04), (0.16, 0.005, 0.07), "cream", parent=basket, bevel=0.0)
    fill = group("BasketFill", location=(0, 0.04, -0.12), parent=basket)
    box("FillCore", (0, 0, 0.2), (0.34, 0.2, 0.38), "steel", parent=fill, bevel=0.04)
    cylinder("FillPipe", (0.07, 0.02, 0.44), 0.03, 0.32, "copper", vertices=8, parent=fill, rotation=(12, -20, 0))
    torus("FillWire", (-0.06, 0.0, 0.42), 0.07, 0.016, "rust_light", parent=fill, rotation=(70, 0, 0))
    return root


ASSETS = {
    "hanna_model": (build_hanna, {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "ole_model": (build_ole, {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
}
