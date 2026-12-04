"""Walt's legacy (docs/walts-legacy.md): the Everything-O-Matic 3000 and the
papers he left behind.

The machine is one model for the ruin and the running machine. Groups the game
switches by repair stage:
  Tarp     the tarpaulin over the ruin (stage 0)
  Bent     bent beam, fallen panel, broken lamp (until the frame is fixed)
  Braces   new aluminium braces (stage 2+)
  Motor    motor and belt (stage 3+)
  Sensors  Walt's sensor eyes at the hopper (stage 4+)
  Guard    a proper safety rail and an emergency stop you can reach (stage 5)
Moving parts: Drum (rotates about X), Prop (chimney propeller, about Z),
Lamps (status bulbs). 6 x 4 m; hopper at the back left, tray at the front right.
"""
import math
import os

import kit
from kit import box, cylinder, group, rivet, sphere, torus, wonk


def build_everything_o_matic():
    kit.seed(3000)
    root = kit.root("EverythingOMatic")
    # Skid and frame.
    box("Skid", (0, 0, 0.12), (5.8, 3.6, 0.24), "steel", parent=root, bevel=0.04)
    for index, (x, y) in enumerate(((-2.6, -1.5), (2.6, -1.5), (-2.6, 1.5), (2.6, 1.5))):
        box(f"Foot{index}", (x, y, 0.06), (0.4, 0.4, 0.12), "ink", parent=root, bevel=0.02)
    for index, x in enumerate((-1.2, 1.2)):
        box(f"DrumStand{index}", (x, 0.2, 0.75), (0.18, 1.4, 1.3), "rust", parent=root, bevel=0.02)
    # The drum: the heart of it, turning while it works.
    drum = group("Drum", location=(0, 0.2, 1.45), parent=root)
    cylinder("DrumBody", (0, 0, 0), 0.85, 2.1, "teal", vertices=20, rotation=(0, 90, 0), parent=drum, bevel=0.03)
    for index, x in enumerate((-0.9, 0.0, 0.9)):
        torus(f"Band{index}", (x, 0, 0), 0.86, 0.04, "rust_light", rotation=(0, 90, 0), parent=drum, segments=20)
    for index in range(8):
        angle = math.radians(index * 45)
        box(f"Paddle{index}", (0, math.cos(angle) * 0.6, math.sin(angle) * 0.6), (1.9, 0.06, 0.25), "steel_light",
            parent=drum, bevel=0.0, rotation=(math.degrees(angle), 0, 0))
    box("DrumHatch", (0.3, -0.86, 0.1), (0.7, 0.04, 0.5), "mustard", parent=drum, bevel=0.01)
    # Hopper at the back left.
    box("HopperNeck", (-1.6, 1.0, 1.9), (0.7, 0.7, 0.8), "rust", parent=root, bevel=0.03)
    for side, (x, y, sx, sy, rx, ry) in {
            "L": (-2.15, 1.0, 0.08, 1.5, 0, -25), "R": (-1.05, 1.0, 0.08, 1.5, 0, 25),
            "F": (-1.6, 0.45, 1.5, 0.08, 25, 0), "B": (-1.6, 1.55, 1.5, 0.08, -25, 0)}.items():
        box(f"HopperWall{side}", (x, y, 2.6), (sx, sy, 0.9), "mustard", parent=root, bevel=0.02, rotation=(rx, ry, 0))
    box("HopperMouth", (-1.6, 1.0, 2.25), (0.8, 0.8, 0.05), "ink", parent=root, bevel=0.0)
    # Cabinet on the right with dials and a big lever.
    box("Cabinet", (2.05, 0.7, 1.2), (1.3, 1.5, 2.0), "cream", parent=root, bevel=0.05)
    for index, (x, z, colour) in enumerate(((1.75, 1.6, "ink"), (2.15, 1.6, "ink"), (1.95, 1.15, "red"))):
        cylinder(f"Dial{index}", (x, -0.06, z), 0.13, 0.04, "steel_light", vertices=14, rotation=(90, 0, 0), parent=root)
        box(f"Needle{index}", (x, -0.09, z + 0.03), (0.02, 0.01, 0.11), colour, parent=root, bevel=0.0,
            rotation=(0, 20 + index * 35, 0))
    box("Lever", (2.6, 0.2, 1.4), (0.06, 0.06, 0.7), "steel", parent=root, bevel=0.0, rotation=(0, 25, 0))
    sphere("LeverKnob", (2.75, 0.2, 1.72), 0.08, "red", parent=root)
    lamps = group("Lamps", parent=root)
    for index, colour in enumerate(("red", "mustard", "green")):
        cylinder(f"LampBase{index}", (1.7 + index * 0.3, 0.6, 2.24), 0.07, 0.06, "ink", vertices=10, parent=lamps)
        sphere(f"Lamp{index}", (1.7 + index * 0.3, 0.6, 2.32), 0.09, colour, parent=lamps)
    # Chute down to the tray at the front right.
    box("Chute", (1.1, -0.95, 0.95), (0.9, 1.1, 0.06), "steel_light", parent=root, bevel=0.01, rotation=(-35, 0, 0))
    for index, x in enumerate((0.65, 1.55)):
        box(f"ChuteSide{index}", (x, -0.95, 1.02), (0.05, 1.1, 0.16), "steel", parent=root, bevel=0.0,
            rotation=(-35, 0, 0))
    box("Tray", (1.3, -1.55, 0.3), (2.4, 0.85, 0.08), "steel", parent=root, bevel=0.01)
    for index, (x, y, sx, sy) in enumerate(((1.3, -1.97, 2.4, 0.04), (0.1, -1.55, 0.04, 0.85), (2.5, -1.55, 0.04, 0.85))):
        box(f"TrayRim{index}", (x, y, 0.38), (sx, sy, 0.12), "steel_light", parent=root, bevel=0.0)
    # Chimney with a propeller, and the emergency stop - right at the top.
    cylinder("Chimney", (-0.5, 1.3, 2.7), 0.18, 1.6, "steel", vertices=12, parent=root)
    prop = group("Prop", location=(-0.5, 1.3, 3.55), parent=root)
    cylinder("Hub", (0, 0, 0), 0.06, 0.08, "brass", vertices=10, parent=prop)
    for index in range(3):
        angle = index * 120
        box(f"Blade{index}", (math.cos(math.radians(angle)) * 0.22, math.sin(math.radians(angle)) * 0.22, 0),
            (0.38, 0.08, 0.015), "red", parent=prop, bevel=0.0, rotation=(0, 10, angle))
    cylinder("StopHighPost", (-0.5, 1.3, 3.75), 0.025, 0.3, "steel_light", vertices=6, parent=root)
    cylinder("StopHigh", (-0.5, 1.3, 3.92), 0.1, 0.07, "red", vertices=14, parent=root)
    # Grabber arm over the drum.
    box("ArmPost", (-2.5, -0.3, 1.5), (0.14, 0.14, 2.6), "rust", parent=root, bevel=0.01)
    box("ArmBoom", (-1.7, -0.3, 2.75), (1.7, 0.1, 0.1), "rust_light", parent=root, bevel=0.01, rotation=(0, -8, 0))
    for side, x in (("L", -0.95), ("R", -0.8)):
        box(f"Claw{side}", (x, -0.3, 2.45), (0.05, 0.05, 0.4), "steel", parent=root, bevel=0.0,
            rotation=(0, -20 if side == "L" else 20, 0))
    # Warning sign with Walt's handwritten addition.
    box("WarnSign", (-1.0, -1.05, 1.05), (0.7, 0.04, 0.5), "cream", parent=root, bevel=0.01)
    box("WarnBorder", (-1.0, -1.08, 1.05), (0.64, 0.01, 0.44), "red", parent=root, bevel=0.0)
    box("WarnInner", (-1.0, -1.09, 1.05), (0.56, 0.01, 0.36), "cream", parent=root, bevel=0.0)
    box("WarnText", (-1.0, -1.1, 1.13), (0.44, 0.005, 0.05), "ink", parent=root, bevel=0.0)
    box("WarnScrawl", (-0.95, -1.1, 0.95), (0.36, 0.005, 0.03), "plum", parent=root, bevel=0.0, rotation=(0, -6, 0))
    box("WarnPost", (-1.0, -1.0, 0.45), (0.06, 0.06, 0.8), "steel", parent=root, bevel=0.0)
    # Name board on the back.
    box("NameBoard", (0.4, 1.75, 2.6), (3.0, 0.08, 0.55), "mustard", parent=root, bevel=0.02)
    for index, x in enumerate((-0.9, 1.7)):
        box(f"NamePost{index}", (x, 1.75, 1.75), (0.08, 0.08, 1.5), "steel", parent=root, bevel=0.0)

    # --- Stage groups ---
    tarp = group("Tarp", parent=root)
    top = box("TarpTop", (0, 0.2, 3.0), (5.0, 2.8, 0.08), "moss", parent=tarp, bevel=0.06)
    wonk(top, 3.0)
    for side, (y, angle) in (("F", (-1.45, -14)), ("B", (1.85, 14))):
        box(f"TarpDrape{side}", (0, y, 1.55), (5.0, 0.08, 2.9), "moss", parent=tarp, bevel=0.05, rotation=(angle, 0, 0))
    for side, (x, angle) in (("L", (-2.75, 14)), ("R", (2.75, -14))):
        box(f"TarpEnd{side}", (x, 0.2, 1.55), (0.08, 2.9, 2.9), "moss", parent=tarp, bevel=0.05, rotation=(0, angle, 0))
    for index in range(4):
        x = -1.9 + index * 1.27
        box(f"Fold{index}", (x, -1.62, 1.4), (0.18, 0.06, 2.6), "moss", parent=tarp, bevel=0.03, rotation=(-14, 0, 4))
        box(f"Weight{index}", (x, -1.95, 0.12), (0.35, 0.25, 0.22), "concrete", parent=tarp, bevel=0.03)
    for index in range(3):
        box(f"Rope{index}", (-1.6 + index * 1.6, 0.2, 3.06), (0.03, 3.0, 0.03), "cream", parent=tarp, bevel=0.0)
    bent = group("Bent", parent=root)
    box("BentBeam", (2.4, -1.0, 0.9), (0.12, 0.12, 1.8), "rust", parent=bent, bevel=0.0, rotation=(35, 25, 0))
    box("FallenPanel", (-2.2, -2.1, 0.06), (1.2, 0.8, 0.05), "teal", parent=bent, bevel=0.01, rotation=(0, 0, 25))
    box("CrackedLamp", (2.5, -1.9, 0.1), (0.2, 0.2, 0.15), "mustard", parent=bent, bevel=0.01, rotation=(70, 0, 30))
    braces = group("Braces", parent=root)
    for index, x in enumerate((-1.2, 1.2)):
        box(f"Brace{index}", (x, -0.45, 0.8), (0.08, 0.08, 1.4), "alu", parent=braces, bevel=0.0, rotation=(30, 0, 0))
        box(f"Brace{index}b", (x, 0.85, 0.8), (0.08, 0.08, 1.4), "alu", parent=braces, bevel=0.0, rotation=(-30, 0, 0))
        for z in (0.4, 1.1):
            rivet(f"BraceRivet{index}{int(z * 10)}", (x, -0.2, z), (90, 0, 0), parent=braces, size=0.04)
    motor = group("Motor", parent=root)
    box("MotorBox", (1.9, 1.55, 0.65), (0.9, 0.7, 0.75), "plum", parent=motor, bevel=0.04)
    for index in range(4):
        box(f"Fin{index}", (1.55 + index * 0.23, 1.55, 1.06), (0.04, 0.6, 0.08), "steel", parent=motor, bevel=0.0)
    cylinder("Pulley", (1.25, 1.2, 1.45), 0.2, 0.12, "steel_light", vertices=14, rotation=(0, 90, 0), parent=motor)
    torus("Belt", (1.25, 1.35, 1.05), 0.48, 0.03, "ink", rotation=(0, 90, 0), parent=motor, segments=18)
    cylinder("BatteryA", (2.55, 1.35, 0.4), 0.14, 0.32, "red", vertices=10, parent=motor)
    cylinder("Cable", (2.25, 1.0, 0.65), 0.02, 0.8, "copper", vertices=6, rotation=(60, 0, 40), parent=motor)
    sensors = group("Sensors", parent=root)
    for index in range(3):
        x = -2.0 + index * 0.4
        cylinder(f"EyeRim{index}", (x, 0.38, 2.0), 0.12, 0.05, "brass", vertices=14, rotation=(90, 0, 0), parent=sensors)
        cylinder(f"EyeLens{index}", (x, 0.35, 2.0), 0.08, 0.04, "glass", vertices=14, rotation=(90, 0, 0), parent=sensors)
    box("SensorBar", (-1.6, 0.4, 2.18), (1.2, 0.08, 0.06), "steel", parent=sensors, bevel=0.0)
    cylinder("Antenna", (-1.1, 0.4, 2.45), 0.012, 0.55, "steel_light", vertices=6, parent=sensors)
    sphere("AntennaTip", (-1.1, 0.4, 2.74), 0.03, "green", parent=sensors)
    guard = group("Guard", parent=root)
    for index in range(5):
        x = -2.7 + index * 1.05
        box(f"GuardPost{index}", (x, -2.15, 0.45), (0.07, 0.07, 0.9), "ink", parent=guard, bevel=0.0)
    for index, z in enumerate((0.55, 0.85)):
        box(f"GuardRail{index}", (-0.6, -2.15, z), (4.3, 0.06, 0.07), "mustard", parent=guard, bevel=0.0)
        for stripe in range(10):
            box(f"Stripe{index}{stripe}", (-2.55 + stripe * 0.44, -2.19, z), (0.14, 0.01, 0.07), "ink",
                parent=guard, bevel=0.0, rotation=(0, 35, 0))
    box("StopPost", (-2.9, -1.6, 0.55), (0.12, 0.12, 1.1), "mustard", parent=guard, bevel=0.01)
    box("StopBox", (-2.9, -1.6, 1.15), (0.22, 0.22, 0.16), "mustard", parent=guard, bevel=0.02)
    cylinder("StopButton", (-2.9, -1.6, 1.27), 0.1, 0.08, "red", vertices=14, parent=guard)
    # Preview of the repaired machine only (LEGACY_PREVIEW=repaired, never for the export).
    if os.environ.get("LEGACY_PREVIEW") == "repaired":
        import bpy
        for name in ("Tarp", "Bent"):
            for obj in [o for o in bpy.data.objects if o.name == name or (o.parent and o.parent.name == name)]:
                bpy.data.objects.remove(obj, do_unlink=True)
    return root


def build_walt_papers():
    """A few of Walt's papers held by a bulldog clip, with a coffee ring."""
    kit.seed(3001)
    root = kit.root("WaltPapers")
    for index, (dx, dy, angle) in enumerate(((0.0, 0.0, 0), (0.02, -0.01, 8), (-0.015, 0.012, -6))):
        box(f"Sheet{index}", (dx, dy, 0.006 + index * 0.004), (0.24, 0.32, 0.004), "paper", parent=root, bevel=0.0,
            rotation=(0, 0, angle))
    for index in range(5):
        box(f"Line{index}", (-0.02, 0.09 - index * 0.04, 0.02), (0.16, 0.012, 0.002), "ink", parent=root, bevel=0.0)
    box("Clip", (0, 0.15, 0.025), (0.09, 0.03, 0.02), "steel", parent=root, bevel=0.005)
    torus("CoffeeRing", (0.06, -0.08, 0.019), 0.04, 0.005, "wood", parent=root, segments=14)
    return root


ASSETS = {
    "everything_o_matic": (build_everything_o_matic, {"focus": (0, 0, 1.4), "ortho_scale": 8.0}),
    "walt_papers": (build_walt_papers, {"focus": (0, 0, 0.02), "ortho_scale": 0.6}),
}
