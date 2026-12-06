"""Life on the yard (Phase 6, T4, docs/yard-life.md): the yard cat and a sparrow.

Pivot groups for the code that moves them (YardCat, YardBirds):
- yard_cat: Body (at the hips) with Head (at the neck) and Tail (at the rump),
  LegFL/LegFR/LegBL/LegBR at the shoulders/hips. Faces -Y (Godot +Z).
- sparrow: Body with WingL/WingR at the shoulders. Faces -Y (Godot +Z).
"""
import math

import kit
from kit import box, cylinder, group, sphere
from people import _squash, smooth

FUR = "mustard"
FUR_DARK = "rust_light"
BELLY = "cream"


def build_yard_cat():
    root = kit.root("YardCat")
    body = group("Body", location=(0, 0, 0.17), parent=root)
    smooth(_squash(sphere("Torso", (0, 0.02, 0.0), 0.12, FUR, segments=16, rings=10, parent=body), 0.85, 1.75, 0.82))
    smooth(_squash(sphere("Belly", (0, 0.0, -0.035), 0.1, BELLY, segments=12, rings=8, parent=body), 0.7, 1.5, 0.6))
    # A darker ginger saddle over the back and a patch on the head.
    smooth(_squash(sphere("Saddle", (0, 0.05, 0.035), 0.105, FUR_DARK, segments=16, rings=10, parent=body),
                   0.8, 1.45, 0.66))
    head = group("Head", location=(0, -0.2, 0.08), parent=body)
    smooth(_squash(sphere("Skull", (0, 0, 0.0), 0.085, FUR, segments=16, rings=10, parent=head), 1.1, 0.95, 0.9))
    smooth(_squash(sphere("Cap", (0, 0.01, 0.035), 0.06, FUR_DARK, segments=12, rings=8, parent=head), 1.1, 1.0, 0.5))
    smooth(_squash(sphere("Muzzle", (0, -0.065, -0.025), 0.04, BELLY, segments=10, rings=6, parent=head),
                   1.3, 0.8, 0.8))
    sphere("Nose", (0, -0.1, -0.008), 0.012, "red", segments=8, rings=4, parent=head)
    for side, x in (("L", -0.045), ("R", 0.045)):
        _squash(cylinder(f"Ear{side}", (x, 0.0, 0.08), 0.035, 0.07, FUR, vertices=4, radius_top=0.004, bevel=0.004,
                         parent=head, rotation=(0, -12 if x < 0 else 12, 45)), 1.0, 0.5, 1.0)
        _squash(sphere(f"Eye{side}", (x * 0.8, -0.074, 0.018), 0.016, "ink", segments=8, rings=6, parent=head),
                1.0, 0.6, 1.1)
        for whisker in range(2):
            box(f"Whisker{side}{whisker}", (x * 1.9, -0.085, -0.02 - whisker * 0.012), (0.07, 0.003, 0.003),
                "cream", parent=head, bevel=0.0, rotation=(0, 6 - whisker * 12 if x < 0 else -6 + whisker * 12, 0))
    tail = group("Tail", location=(0, 0.2, 0.04), parent=body)
    points = [(0.0, 0.0), (0.05, 0.04), (0.09, 0.1), (0.11, 0.17), (0.115, 0.24), (0.1, 0.3)]
    for index in range(len(points) - 1):
        (y0, z0), (y1, z1) = points[index], points[index + 1]
        length = math.hypot(y1 - y0, z1 - z0)
        radius = 0.025 - index * 0.002
        colour = FUR if index < 3 else FUR_DARK
        cylinder(f"TailPart{index}", (0, (y0 + y1) / 2, (z0 + z1) / 2), radius, length, colour, vertices=10,
                 bevel=0.0, parent=tail, rotation=(-math.degrees(math.atan2(y1 - y0, z1 - z0)), 0, 0))
        smooth(sphere(f"TailJoint{index}", (0, y1, z1), radius, colour, segments=10, rings=6, parent=tail))
    for name, x, y in (("FL", -0.055, -0.13), ("FR", 0.055, -0.13), ("BL", -0.06, 0.14), ("BR", 0.06, 0.14)):
        leg = group(f"Leg{name}", location=(x, y, 0.15), parent=root)
        cylinder(f"Leg{name}Shank", (0, 0, -0.075), 0.026, 0.15, FUR, vertices=8, bevel=0.008, parent=leg)
        _squash(sphere(f"Paw{name}", (0, -0.012, -0.145), 0.03, BELLY, segments=8, rings=5, parent=leg),
                1.0, 1.3, 0.6)
    return root


def build_sparrow():
    root = kit.root("Sparrow")
    body = group("Body", location=(0, 0, 0.0), parent=root)
    smooth(_squash(sphere("Breast", (0, 0, 0.0), 0.045, "wood_light", segments=12, rings=8, parent=body),
                   0.9, 1.3, 0.9))
    smooth(_squash(sphere("Back", (0, 0.01, 0.012), 0.042, "wood", segments=12, rings=8, parent=body),
                   0.95, 1.3, 0.8))
    smooth(sphere("Head", (0, -0.05, 0.03), 0.03, "wood", segments=10, rings=8, parent=body))
    _squash(sphere("Cheek", (0, -0.058, 0.022), 0.022, "cream", segments=8, rings=6, parent=body), 1.1, 0.8, 0.9)
    cylinder("Beak", (0, -0.085, 0.028), 0.01, 0.025, "ink", vertices=6, radius_top=0.001, bevel=0.0, parent=body,
             rotation=(90, 0, 0))
    for side, x in (("L", -0.014), ("R", 0.014)):
        sphere(f"Eye{side}", (x, -0.072, 0.038), 0.006, "ink", segments=6, rings=4, parent=body)
    box("TailFeathers", (0, 0.07, 0.01), (0.035, 0.06, 0.008), "wood_dark", parent=body, bevel=0.003,
        rotation=(-15, 0, 0))
    for side, x in (("L", -0.03), ("R", 0.03)):
        wing = group(f"Wing{side}", location=(x, 0.0, 0.02), parent=root)
        smooth(_squash(sphere(f"Feathers{side}", (x * 1.1, 0.012, 0.0), 0.042, "wood_dark", segments=10, rings=6,
                              parent=wing), 0.85, 0.95, 0.14))
        smooth(_squash(sphere(f"Tip{side}", (x * 1.9, 0.03, 0.0), 0.026, "wood", segments=8, rings=5,
                              parent=wing), 1.0, 0.9, 0.16))
    return root


def build_yard_lantern():
    """A lantern on an old pipe post (Phase 6, T4): the lamp head is the group
    Lamp at 2.1 m, where the scene puts the light."""
    kit.seed(2207)
    root = kit.root("YardLantern")
    cylinder("Foot", (0, 0, 0.06), 0.16, 0.12, "steel", vertices=10, bevel=0.02, parent=root)
    cylinder("Post", (0, 0, 1.05), 0.045, 2.0, "steel", vertices=10, bevel=0.01, parent=root)
    torus = kit.torus
    torus("Collar", (0, 0, 0.5), 0.05, 0.015, "rust", parent=root)
    box("Arm", (0, -0.16, 2.02), (0.04, 0.32, 0.04), "steel", parent=root, bevel=0.01)
    lamp = group("Lamp", location=(0, -0.3, 1.92), parent=root)
    cylinder("Cap", (0, 0, 0.1), 0.12, 0.05, "teal", vertices=12, radius_top=0.04, bevel=0.01, parent=lamp)
    cylinder("Glass", (0, 0, -0.02), 0.08, 0.2, "glass", vertices=12, bevel=0.0, parent=lamp)
    for index in range(4):
        angle = index * math.pi / 2
        box(f"Cage{index}", (math.cos(angle) * 0.085, math.sin(angle) * 0.085, -0.02), (0.015, 0.015, 0.22), "ink",
            parent=lamp, bevel=0.0)
    cylinder("Bottom", (0, 0, -0.13), 0.09, 0.03, "teal", vertices=12, bevel=0.008, parent=lamp)
    return root


ASSETS = {
    "yard_lantern": (build_yard_lantern, {"focus": (0, 0, 1.1), "ortho_scale": 2.6}),
    "yard_cat": (build_yard_cat, {"focus": (0, 0, 0.18), "ortho_scale": 0.9}),
    "sparrow": (build_sparrow, {"focus": (0, 0, 0.0), "ortho_scale": 0.3}),
}
