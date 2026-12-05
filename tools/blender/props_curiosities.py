"""Walt's curiosity cabinet (docs/curiosities.md): the glass-front cabinet at
the shed and the twelve rare finds of the four collections.
Models face -Y (Godot +Z); items stand on their base at z 0.
"""
import kit
from kit import box, cylinder, sphere, torus, rivet


def build_curiosity_cabinet():
    """Old display cabinet 1.3 x 0.5 x 2 m: dark wood frame, plum back, four
    shelves with brass labels; open at the front so the finds show."""
    kit.seed(2401)
    root = kit.root("CuriosityCabinet")
    w, d, h = 1.3, 0.5, 2.0
    box("Plinth", (0, 0, 0.06), (w + 0.06, d + 0.04, 0.12), "wood_dark", parent=root, bevel=0.02)
    box("Back", (0, d / 2 - 0.02, h / 2), (w, 0.04, h), "plum", parent=root, bevel=0.01)
    for side, x in (("L", -w / 2 + 0.03), ("R", w / 2 - 0.03)):
        box(f"Side{side}", (x, 0, h / 2), (0.06, d, h), "wood", parent=root, bevel=0.015, jitter=0.003)
    box("Top", (0, 0, h - 0.03), (w + 0.04, d + 0.02, 0.06), "wood", parent=root, bevel=0.02)
    box("Crown", (0, -0.02, h + 0.08), (w - 0.2, 0.06, 0.14), "wood_dark", parent=root, bevel=0.02)
    box("CrownPlate", (0, -0.06, h + 0.08), (0.42, 0.02, 0.09), "brass", parent=root, bevel=0.01)
    box("CrownInk", (0, -0.072, h + 0.08), (0.28, 0.01, 0.025), "ink", parent=root, bevel=0.0)
    shelf_z = (0.14, 0.58, 1.02, 1.46)
    for index, z in enumerate(shelf_z):
        box(f"Shelf{index}", (0, 0.01, z), (w - 0.1, d - 0.06, 0.04), "wood_light", parent=root, bevel=0.01)
        box(f"Label{index}", (0, -d / 2 + 0.03, z - 0.035), (0.26, 0.015, 0.05), "brass", parent=root, bevel=0.005)
    # Front frame strips (no glass in front, so the finds stay visible).
    box("FrameBottom", (0, -d / 2 + 0.02, 0.15), (w, 0.04, 0.05), "wood_dark", parent=root, bevel=0.01)
    box("FrameTop", (0, -d / 2 + 0.02, h - 0.08), (w, 0.04, 0.06), "wood_dark", parent=root, bevel=0.01)
    # A little lamp on top and a tag with Walt's handwriting.
    cylinder("LampFoot", (-0.42, 0, h + 0.03), 0.06, 0.04, "brass", vertices=10, parent=root)
    cylinder("LampStem", (-0.42, 0, h + 0.15), 0.012, 0.22, "brass", vertices=6, parent=root)
    sphere("LampShade", (-0.42, -0.03, h + 0.27), 0.07, "mustard", parent=root, scale=(1, 1, 0.7))
    box("Tag", (0.5, -d / 2 - 0.01, 1.84), (0.16, 0.01, 0.1), "paper", parent=root, bevel=0.0, rotation=(0, 6, 0))
    return root


# --- Walt's tools -------------------------------------------------------------

def build_curio_pocket_watch():
    kit.seed(2411)
    root = kit.root("PocketWatch")
    cylinder("Case", (0, 0, 0.025), 0.1, 0.05, "brass", vertices=20, parent=root)
    cylinder("Face", (0, 0, 0.051), 0.085, 0.004, "cream", vertices=20, parent=root, bevel=0.0)
    box("HandH", (0.015, -0.01, 0.055), (0.05, 0.008, 0.004), "ink", parent=root, bevel=0.0, rotation=(0, 0, 20))
    box("HandM", (0.0, -0.03, 0.056), (0.006, 0.065, 0.004), "ink", parent=root, bevel=0.0, rotation=(0, 0, -10))
    cylinder("Crown", (0, 0.115, 0.025), 0.018, 0.03, "brass", vertices=8, rotation=(90, 0, 0), parent=root)
    torus("Bow", (0, 0.14, 0.025), 0.025, 0.006, "brass", rotation=(0, 90, 0), parent=root)
    # The lid stands open behind it.
    cylinder("Lid", (0, 0.2, 0.09), 0.1, 0.012, "brass", vertices=20, rotation=(70, 0, 0), parent=root)
    for index in range(6):
        sphere(f"Chain{index}", (0.11 + index * 0.035, 0.12 - index * 0.03, 0.01), 0.012, "brass", parent=root)
    return root


def build_curio_slide_rule():
    kit.seed(2412)
    root = kit.root("SlideRule")
    box("Stock", (0, 0, 0.02), (0.46, 0.07, 0.03), "cream", parent=root, bevel=0.006)
    box("Slide", (0.04, 0, 0.037), (0.46, 0.026, 0.006), "wood_light", parent=root, bevel=0.002)
    for index in range(14):
        x = -0.21 + index * 0.032
        box(f"Tick{index}", (x, -0.026, 0.036), (0.003, 0.012 if index % 2 else 0.018, 0.002), "ink",
            parent=root, bevel=0.0)
    box("Cursor", (-0.05, 0, 0.04), (0.03, 0.08, 0.012), "glass", parent=root, bevel=0.003)
    box("CursorLine", (-0.05, 0, 0.047), (0.003, 0.08, 0.002), "red", parent=root, bevel=0.0)
    box("Pencil", (0.1, 0.08, 0.01), (0.2, 0.014, 0.014), "mustard", parent=root, bevel=0.003, rotation=(0, 0, -12))
    return root


def build_curio_engraved_wrench():
    kit.seed(2413)
    root = kit.root("EngravedWrench")
    box("Handle", (0, 0, 0.016), (0.32, 0.045, 0.024), "steel_light", parent=root, bevel=0.008)
    for side, x in (("A", -0.19), ("B", 0.19)):
        cylinder(f"Head{side}", (x, 0, 0.016), 0.045, 0.024, "steel_light", vertices=14, parent=root)
        box(f"Jaw{side}", (x + (-0.03 if x < 0 else 0.03), 0, 0.03), (0.04, 0.03, 0.004), "ink", parent=root,
            bevel=0.0)
    box("Engraving", (0, 0, 0.0295), (0.18, 0.012, 0.002), "brass", parent=root, bevel=0.0)
    box("Tag", (0.0, 0.06, 0.004), (0.07, 0.04, 0.006), "paper", parent=root, bevel=0.0, rotation=(0, 0, 14))
    return root


# --- Old toys -------------------------------------------------------------------

def build_curio_tin_robot():
    kit.seed(2421)
    root = kit.root("TinRobot")
    for side, x in (("L", -0.035), ("R", 0.035)):
        box(f"Foot{side}", (x, -0.01, 0.015), (0.05, 0.07, 0.03), "ink", parent=root, bevel=0.008)
        box(f"Leg{side}", (x, 0, 0.06), (0.035, 0.035, 0.07), "steel_light", parent=root, bevel=0.006)
        box(f"Arm{side}", (x * 2.6, -0.01, 0.15), (0.025, 0.03, 0.09), "red", parent=root, bevel=0.006,
            rotation=(20 if x < 0 else -10, 0, 0))
    box("Body", (0, 0, 0.15), (0.13, 0.08, 0.12), "red", parent=root, bevel=0.012)
    box("Panel", (0, -0.042, 0.15), (0.08, 0.006, 0.06), "cream", parent=root, bevel=0.003)
    for index in range(3):
        sphere(f"Light{index}", (-0.025 + index * 0.025, -0.047, 0.16), 0.008,
               ("mustard", "teal", "red")[index], parent=root)
    box("Head", (0, 0, 0.255), (0.09, 0.075, 0.075), "steel_light", parent=root, bevel=0.012)
    for side, x in (("L", -0.022), ("R", 0.022)):
        cylinder(f"Eye{side}", (x, -0.04, 0.26), 0.012, 0.008, "mustard", vertices=10, rotation=(90, 0, 0),
                 parent=root)
    cylinder("Antenna", (0, 0, 0.31), 0.004, 0.05, "steel", vertices=6, parent=root)
    sphere("AntennaTip", (0, 0, 0.34), 0.01, "red", parent=root)
    cylinder("Key", (0, 0.055, 0.16), 0.008, 0.04, "brass", vertices=6, rotation=(90, 0, 0), parent=root)
    box("KeyGrip", (0, 0.08, 0.16), (0.05, 0.006, 0.025), "brass", parent=root, bevel=0.004)
    return root


def build_curio_spinning_top():
    kit.seed(2422)
    root = kit.root("SpinningTop")
    cylinder("Tip", (0, 0, 0.02), 0.012, 0.04, "steel", vertices=8, parent=root)
    cylinder("Lower", (0, 0, 0.06), 0.07, 0.05, "red", vertices=18, parent=root)
    cylinder("Belly", (0, 0, 0.1), 0.1, 0.04, "mustard", vertices=20, parent=root)
    cylinder("Upper", (0, 0, 0.135), 0.08, 0.035, "teal", vertices=18, parent=root)
    cylinder("Stripe", (0, 0, 0.1), 0.102, 0.012, "cream", vertices=20, parent=root, bevel=0.0)
    cylinder("Plunger", (0, 0, 0.2), 0.012, 0.1, "steel_light", vertices=8, parent=root)
    sphere("Knob", (0, 0, 0.255), 0.022, "red", parent=root)
    return root


def build_curio_tin_truck():
    kit.seed(2423)
    root = kit.root("TinTruck")
    box("Chassis", (0, 0, 0.045), (0.32, 0.12, 0.03), "ink", parent=root, bevel=0.006)
    box("Cab", (-0.1, 0, 0.11), (0.1, 0.11, 0.1), "teal", parent=root, bevel=0.012)
    box("Window", (-0.1, -0.056, 0.13), (0.06, 0.004, 0.04), "glass", parent=root, bevel=0.0)
    box("Bed", (0.06, 0, 0.1), (0.2, 0.12, 0.07), "red", parent=root, bevel=0.01, rotation=(0, -8, 0))
    box("Chip", (0.08, -0.061, 0.1), (0.04, 0.003, 0.025), "steel_light", parent=root, bevel=0.0)
    for index, x in enumerate((-0.1, 0.1)):
        for side, y in (("L", -0.065), ("R", 0.065)):
            cylinder(f"Wheel{index}{side}", (x, y, 0.03), 0.03, 0.02, "tyre", vertices=12, rotation=(90, 0, 0),
                     parent=root)
    return root


# --- Rail finds -----------------------------------------------------------------

def build_curio_signal_lantern():
    kit.seed(2431)
    root = kit.root("SignalLantern")
    cylinder("Base", (0, 0, 0.03), 0.08, 0.06, "ink", vertices=14, parent=root)
    cylinder("Glass", (0, 0, 0.13), 0.06, 0.14, "red", vertices=14, parent=root)
    for index in range(4):
        import math
        a = math.radians(index * 90 + 45)
        box(f"Cage{index}", (math.cos(a) * 0.065, math.sin(a) * 0.065, 0.13), (0.01, 0.01, 0.15), "ink",
            parent=root, bevel=0.0)
    cylinder("Cap", (0, 0, 0.215), 0.075, 0.03, "ink", vertices=14, parent=root)
    cylinder("Chimney", (0, 0, 0.25), 0.025, 0.05, "ink", vertices=10, parent=root)
    torus("Handle", (0, 0, 0.3), 0.05, 0.007, "steel", rotation=(90, 0, 0), parent=root)
    return root


def build_curio_ticket_punch():
    kit.seed(2432)
    root = kit.root("TicketPunch")
    for side, angle in (("A", 8), ("B", -8)):
        box(f"Grip{side}", (0.06, 0, 0.012), (0.2, 0.025, 0.014), "steel_light", parent=root, bevel=0.005,
            rotation=(0, 0, angle))
        box(f"Sleeve{side}", (0.1, 0, 0.012), (0.11, 0.032, 0.02), "red", parent=root, bevel=0.006,
            rotation=(0, 0, angle))
    cylinder("Joint", (-0.05, 0, 0.015), 0.022, 0.03, "steel", vertices=10, parent=root)
    box("Jaw", (-0.1, 0, 0.015), (0.08, 0.03, 0.022), "steel", parent=root, bevel=0.006)
    box("Ticket", (-0.06, -0.06, 0.003), (0.08, 0.04, 0.004), "mustard", parent=root, bevel=0.0,
        rotation=(0, 0, 20))
    sphere("Hole", (-0.055, -0.06, 0.006), 0.006, "ink", parent=root)
    return root


def build_curio_enamel_sign():
    kit.seed(2433)
    root = kit.root("EnamelSign")
    # Leans against a little foot so it can stand on a shelf.
    plate = kit.group("Plate", (0, 0.03, 0.0), (-14, 0, 0), parent=root)
    box("Border", (0, 0, 0.13), (0.4, 0.014, 0.24), "teal", parent=plate, bevel=0.01)
    box("Field", (0, -0.008, 0.13), (0.35, 0.004, 0.19), "cream", parent=plate, bevel=0.004)
    for index, (x, w) in enumerate(((-0.08, 0.06), (0.0, 0.05), (0.07, 0.07))):
        box(f"Letter{index}", (x, -0.011, 0.13), (w, 0.002, 0.05), "ink", parent=plate, bevel=0.0)
    box("Chip", (0.13, -0.009, 0.2), (0.05, 0.002, 0.04), "ink", parent=plate, bevel=0.0)
    for x in (-0.17, 0.17):
        rivet(f"Hole{x}", (x, -0.009, 0.23), (90, 0, 0), "steel", parent=plate, size=0.012)
    box("Foot", (0, 0.07, 0.01), (0.3, 0.06, 0.02), "wood_dark", parent=root, bevel=0.005)
    return root


# --- Valley history -------------------------------------------------------------

def build_curio_cow_bell():
    kit.seed(2441)
    root = kit.root("CowBell")
    cylinder("Mouth", (0, 0, 0.04), 0.075, 0.08, "brass", vertices=14, parent=root)
    cylinder("Body", (0, 0, 0.12), 0.06, 0.08, "brass", vertices=14, parent=root)
    sphere("Crown", (0, 0, 0.165), 0.06, "brass", parent=root, scale=(1, 1, 0.5))
    torus("Loop", (0, 0, 0.21), 0.03, 0.008, "steel", rotation=(90, 0, 0), parent=root)
    box("Strap", (0, 0.08, 0.008), (0.06, 0.18, 0.012), "wood_dark", parent=root, bevel=0.003, rotation=(0, 0, 25))
    box("Buckle", (0.02, 0.14, 0.016), (0.035, 0.03, 0.006), "steel_light", parent=root, bevel=0.002,
        rotation=(0, 0, 25))
    return root


def build_curio_miner_lamp():
    kit.seed(2442)
    root = kit.root("MinerLamp")
    cylinder("Fount", (0, 0, 0.045), 0.06, 0.09, "brass", vertices=14, parent=root)
    cylinder("Glass", (0, 0, 0.13), 0.045, 0.08, "mustard", vertices=14, parent=root)
    for index in range(3):
        import math
        a = math.radians(index * 120)
        box(f"Pillar{index}", (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.13), (0.01, 0.01, 0.085), "brass",
            parent=root, bevel=0.0)
    cylinder("Gauze", (0, 0, 0.2), 0.045, 0.06, "steel_light", vertices=12, parent=root)
    cylinder("Top", (0, 0, 0.24), 0.05, 0.02, "brass", vertices=12, parent=root)
    torus("Hook", (0, 0, 0.28), 0.025, 0.006, "steel", rotation=(90, 0, 0), parent=root)
    return root


def build_curio_soapbox_trophy():
    kit.seed(2443)
    root = kit.root("SoapboxTrophy")
    box("Base", (0, 0, 0.03), (0.12, 0.12, 0.06), "wood_dark", parent=root, bevel=0.008)
    box("Plate", (0, -0.061, 0.03), (0.08, 0.004, 0.03), "brass", parent=root, bevel=0.0)
    box("Scratch", (0, -0.064, 0.03), (0.06, 0.002, 0.006), "ink", parent=root, bevel=0.0, rotation=(0, 8, 0))
    cylinder("Stem", (0, 0, 0.1), 0.015, 0.08, "brass", vertices=10, parent=root)
    cylinder("Knot", (0, 0, 0.14), 0.03, 0.02, "brass", vertices=12, parent=root)
    cylinder("CupLow", (0, 0, 0.17), 0.045, 0.04, "brass", vertices=16, parent=root)
    cylinder("Cup", (0, 0, 0.22), 0.07, 0.07, "brass", vertices=16, parent=root)
    for side, x in (("L", -0.085), ("R", 0.085)):
        torus(f"Handle{side}", (x, 0, 0.22), 0.025, 0.007, "brass", rotation=(90, 0, 0), parent=root)
    # A tiny soapbox car on top.
    box("Car", (0, 0, 0.275), (0.07, 0.035, 0.02), "red", parent=root, bevel=0.005)
    for x in (-0.025, 0.025):
        cylinder(f"Wheel{x}", (x, 0, 0.268), 0.01, 0.045, "ink", vertices=8, rotation=(90, 0, 0), parent=root)
    return root


ASSETS = {
    "curiosity_cabinet": (build_curiosity_cabinet, {"focus": (0, 0, 1.0), "ortho_scale": 2.6}),
    "curio_pocket_watch": (build_curio_pocket_watch, {"focus": (0.05, 0.05, 0.05), "ortho_scale": 0.5}),
    "curio_slide_rule": (build_curio_slide_rule, {"focus": (0, 0, 0.03), "ortho_scale": 0.6}),
    "curio_engraved_wrench": (build_curio_engraved_wrench, {"focus": (0, 0, 0.02), "ortho_scale": 0.55}),
    "curio_tin_robot": (build_curio_tin_robot, {"focus": (0, 0, 0.17), "ortho_scale": 0.45}),
    "curio_spinning_top": (build_curio_spinning_top, {"focus": (0, 0, 0.13), "ortho_scale": 0.4}),
    "curio_tin_truck": (build_curio_tin_truck, {"focus": (0, 0, 0.08), "ortho_scale": 0.45}),
    "curio_signal_lantern": (build_curio_signal_lantern, {"focus": (0, 0, 0.16), "ortho_scale": 0.45}),
    "curio_ticket_punch": (build_curio_ticket_punch, {"focus": (0, 0, 0.02), "ortho_scale": 0.4}),
    "curio_enamel_sign": (build_curio_enamel_sign, {"focus": (0, 0, 0.12), "ortho_scale": 0.5}),
    "curio_cow_bell": (build_curio_cow_bell, {"focus": (0, 0.05, 0.1), "ortho_scale": 0.4}),
    "curio_miner_lamp": (build_curio_miner_lamp, {"focus": (0, 0, 0.15), "ortho_scale": 0.4}),
    "curio_soapbox_trophy": (build_curio_soapbox_trophy, {"focus": (0, 0, 0.15), "ortho_scale": 0.4}),
}
