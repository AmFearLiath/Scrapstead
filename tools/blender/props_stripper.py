"""Cable stripper (docs/cable-stripper.md) and its product, bright copper.
Machine faces -Y (Godot +Z): infeed funnel at the back (+Y), rollers and blade
on top, output chute down to the tray at the front, motor on the right,
a bin of stripped insulation on the left. Footprint 2 x 2.5 m.
"""
import kit
from kit import box, cylinder, patch, rivet, sphere, torus, wonk


def build_cable_stripper():
    kit.seed(501)
    root = kit.root("CableStripper")
    box("Base", (0.0, 0.25, 0.22), (1.5, 1.2, 0.44), "steel", parent=root, bevel=0.04)
    for side, x in (("L", -0.68), ("R", 0.68)):
        for depth, y in (("F", -0.28), ("B", 0.78)):
            box(f"Foot{side}{depth}", (x, y, 0.03), (0.16, 0.16, 0.06), "ink", parent=root, bevel=0.01)
    body = box("Body", (0.0, 0.3, 0.75), (1.15, 0.85, 0.62), "teal", parent=root, bevel=0.06)
    wonk(body, 0.6)
    patch("BodyPatch", (-0.35, -0.13, 0.82), (0.3, 0.2), "rust_light", parent=root, rotation=(90, 0, 0), rivets=4)
    box("Stripe", (0.0, -0.135, 0.55), (1.1, 0.01, 0.07), "mustard", parent=root, bevel=0.0)
    # Infeed funnel at the back.
    box("Funnel", (0.0, 0.75, 1.18), (0.62, 0.42, 0.3), "mustard", parent=root, bevel=0.03, rotation=(-18, 0, 0))
    box("FunnelMouth", (0.0, 0.85, 1.35), (0.7, 0.36, 0.06), "steel_light", parent=root, bevel=0.015,
        rotation=(-18, 0, 0))
    # Rollers and blade guard on top.
    for index, y in enumerate((0.38, 0.18)):
        cylinder(f"Roller{index}", (0.0, y, 1.1), 0.09, 0.8, "steel_light", vertices=14, rotation=(0, 90, 0),
                 parent=root)
    box("BladeGuard", (0.0, 0.0, 1.12), (0.7, 0.16, 0.2), "red", parent=root, bevel=0.03)
    for index, x in enumerate((-0.22, 0.22)):
        rivet(f"GuardRivet{index}", (x, -0.085, 1.15), (90, 0, 0), "steel_light", parent=root)
    # Output chute to the tray.
    box("Chute", (0.0, -0.42, 0.52), (0.55, 0.62, 0.05), "steel_light", parent=root, bevel=0.01,
        rotation=(32, 0, 0))
    for side, x in (("L", -0.29), ("R", 0.29)):
        box(f"ChuteSide{side}", (x, -0.42, 0.57), (0.04, 0.62, 0.12), "steel", parent=root, bevel=0.01,
            rotation=(32, 0, 0))
    # Tray at the front.
    box("Tray", (0.0, -0.9, 0.08), (1.35, 0.6, 0.06), "wood", parent=root, bevel=0.015)
    for side, x in (("L", -0.66), ("R", 0.66)):
        box(f"TrayRim{side}", (x, -0.9, 0.14), (0.04, 0.6, 0.1), "wood_dark", parent=root, bevel=0.01)
    box("TrayLip", (0.0, -1.18, 0.14), (1.35, 0.04, 0.1), "wood_dark", parent=root, bevel=0.01)
    # Motor on the right.
    cylinder("Motor", (0.78, 0.35, 0.72), 0.2, 0.42, "plum", vertices=16, rotation=(0, 90, 0), parent=root)
    cylinder("MotorCap", (1.0, 0.35, 0.72), 0.16, 0.05, "steel_light", vertices=16, rotation=(0, 90, 0), parent=root)
    for index in range(4):
        box(f"Fin{index}", (0.78, 0.35, 0.92 - index * 0.012), (0.36, 0.02, 0.012), "steel", parent=root,
            bevel=0.0, rotation=(0, 0, 0))
    box("ControlBox", (0.66, -0.12, 0.92), (0.2, 0.12, 0.26), "steel", parent=root, bevel=0.02)
    sphere("ButtonGreen", (0.62, -0.185, 0.97), 0.03, "green", parent=root)
    sphere("ButtonRed", (0.7, -0.185, 0.87), 0.03, "red", parent=root)
    # Insulation bin on the left.
    cylinder("WasteBin", (-0.92, 0.25, 0.32), 0.24, 0.62, "steel", vertices=14, parent=root)
    torus("WasteRim", (-0.92, 0.25, 0.63), 0.24, 0.025, "steel_light", parent=root)
    for index, (x, y) in enumerate(((-0.98, 0.2), (-0.86, 0.32), (-0.9, 0.16))):
        box(f"Shred{index}", (x, y, 0.66), (0.14, 0.03, 0.03), "rubber" if index != 1 else "red", parent=root,
            bevel=0.005, rotation=(0, 0, index * 50))
    # A cable reel leaning at the back.
    cylinder("Reel", (-0.6, 0.95, 0.3), 0.26, 0.14, "wood_dark", vertices=14, rotation=(90, 0, 0), parent=root)
    torus("ReelCable", (-0.6, 0.95, 0.3), 0.16, 0.05, "rubber", rotation=(90, 0, 0), parent=root)
    return root


def build_item_bright_copper():
    kit.seed(511)
    root = kit.root("BrightCopper")
    for index, (z, angle) in enumerate(((0.035, 0), (0.08, 22), (0.125, -14))):
        torus(f"Coil{index}", (0, 0, z), 0.14 - index * 0.015, 0.03, "copper_bright", parent=root,
              segments=18)
        box(f"Tie{index}", (0.13 - index * 0.015, 0, z), (0.04, 0.05, 0.05), "brass", parent=root, bevel=0.01,
            rotation=(0, 0, angle))
    return root


ASSETS = {
    "cable_stripper": (build_cable_stripper, {"focus": (0, 0, 0.6), "ortho_scale": 3.0}),
    "mat_bright_copper": (build_item_bright_copper, {"focus": (0, 0, 0.08), "ortho_scale": 0.7}),
}
