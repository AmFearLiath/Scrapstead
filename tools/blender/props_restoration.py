"""Restoring rare finds (docs/restoration.md, Phase 6 T6): the restoration
stand beside the workbench and the three pieces - tube radio, moped and
jukebox - once as found (worn, the items) and once restored (the decorations
they become). Models face -Y (Godot +Z); pieces stand on their base at z 0.
"""
import math

import kit
from kit import box, cylinder, sphere, torus


# --- Tube radio ------------------------------------------------------------------

def _tube_radio(root, worn, base_z=0.0):
    """Cathedral radio 0.4 x 0.22 x 0.43 m: arched wooden case, cloth grille
    with fretwork, dial and two knobs. Worn: grey wood, torn grille, a knob gone."""
    wood = "dead_wood" if worn else "gloss_wood"
    dark = "wood_dark" if worn else "gloss_wood_dark"
    cloth = "soil" if worn else "gloss_cream"
    metal = "steel" if worn else "brass"
    w, d, h = 0.4, 0.22, 0.2
    z0 = base_z
    top = z0 + 0.03 + h
    fy = -d / 2
    box("RadioFoot", (0, 0, z0 + 0.015), (w + 0.03, d + 0.02, 0.03), dark, parent=root, bevel=0.008)
    box("RadioBody", (0, 0, z0 + 0.03 + h / 2), (w, d, h), wood, parent=root, bevel=0.012)
    cylinder("RadioArch", (0, 0, top), w / 2, d, wood, vertices=28, rotation=(90, 0, 0), parent=root, bevel=0.01)
    # Grille: half disc plus the square part below it, with three wooden bars.
    cylinder("Grille", (0, fy - 0.002, top), 0.15, 0.01, cloth, vertices=24, rotation=(90, 0, 0), parent=root,
             bevel=0.0)
    box("GrilleLow", (0, fy - 0.002, top - 0.05), (0.3, 0.01, 0.1), cloth, parent=root, bevel=0.0)
    for index, (x, length) in enumerate(((-0.075, 0.22), (0.0, 0.27), (0.075, 0.22))):
        box(f"Fret{index}", (x, fy - 0.008, top - 0.1 + length / 2), (0.018, 0.012, length), dark, parent=root,
            bevel=0.004)
    box("FretArc", (0, fy - 0.008, top - 0.1), (0.3, 0.012, 0.018), dark, parent=root, bevel=0.004)
    # Dial with its glass and the knobs below the grille.
    dial_z = z0 + 0.03 + 0.055
    cylinder("DialRim", (0, fy - 0.006, dial_z), 0.042, 0.012, metal, vertices=18, rotation=(90, 0, 0), parent=root,
             bevel=0.003)
    cylinder("DialFace", (0, fy - 0.012, dial_z), 0.033, 0.006, "sand" if worn else "gloss_mustard", vertices=18,
             rotation=(90, 0, 0), parent=root, bevel=0.0)
    box("DialNeedle", (0.008, fy - 0.016, dial_z + 0.008), (0.004, 0.003, 0.05), "red" if not worn else "ink",
        parent=root, bevel=0.0, rotation=(0, 25, 0))
    knobs = (-0.12,) if worn else (-0.12, 0.12)
    for index, x in enumerate(knobs):
        cylinder(f"Knob{index}", (x, fy - 0.014, dial_z), 0.024, 0.03, dark, vertices=12, rotation=(90, 0, 0),
                 parent=root, bevel=0.006)
    if worn:
        box("KnobStub", (0.12, fy - 0.006, dial_z), (0.008, 0.012, 0.008), "steel", parent=root, bevel=0.0)
        box("Tear", (0.05, fy - 0.009, top - 0.02), (0.07, 0.004, 0.012), "ink", parent=root, bevel=0.0,
            rotation=(0, 35, 0))
        box("Crack", (-w / 2 - 0.001, 0.02, z0 + 0.14), (0.004, 0.12, 0.006), "ink", parent=root, bevel=0.0,
            rotation=(30, 0, 0))
    else:
        box("Badge", (0, fy - 0.009, top + 0.11), (0.05, 0.006, 0.018), "brass", parent=root, bevel=0.003)


def build_restore_tube_radio():
    kit.seed(2611)
    root = kit.root("TubeRadioWorn")
    _tube_radio(root, True)
    return root


def build_decor_tube_radio():
    """The restored radio on a small side table with a doily."""
    kit.seed(2612)
    root = kit.root("TubeRadio")
    box("TableTop", (0, 0, 0.5), (0.56, 0.4, 0.04), "gloss_wood", parent=root, bevel=0.012)
    box("TableShelf", (0, 0, 0.15), (0.46, 0.3, 0.025), "gloss_wood", parent=root, bevel=0.006)
    for index, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        cylinder(f"Leg{index}", (sx * 0.22, sy * 0.14, 0.24), 0.022, 0.48, "gloss_wood_dark", vertices=8, parent=root,
                 bevel=0.004)
    cylinder("Doily", (0, 0, 0.523), 0.2, 0.006, "gloss_cream", vertices=24, parent=root, bevel=0.0)
    box("Book", (0.02, 0.02, 0.177), (0.2, 0.14, 0.03), "gloss_red", parent=root, bevel=0.006)
    _tube_radio(root, False, base_z=0.526)
    return root


def build_clean_tube_radio():
    """The restored radio alone, for the restoration stand's side table."""
    kit.seed(2613)
    root = kit.root("TubeRadioClean")
    _tube_radio(root, False)
    return root


# --- Moped -------------------------------------------------------------------------

def _moped(root, worn):
    """Step-through moped about 1.6 m long, the length along X (front at +X):
    leg shield, floorboard, round rear cowl, saddle, headlamp. Worn: faded
    rusty paint, a flat front tyre, torn saddle, one mirror left."""
    body = "wreck_teal" if worn else "gloss_teal"
    trim = "rust" if worn else "chrome"
    seat = "sand" if worn else "gloss_cream"
    rim = "steel" if worn else "chrome"
    for side, x in (("F", 0.56), ("R", -0.52)):
        flat = worn and side == "F"
        centre_z = 0.222 if flat else 0.255
        tyre = torus(f"Tyre{side}", (x, 0, centre_z), 0.2, 0.055, "tyre", rotation=(90, 0, 0), parent=root,
                     segments=22)
        if flat:
            tyre.scale = (1.0, 0.86, 1.0)
        cylinder(f"Rim{side}", (x, 0, centre_z), 0.15, 0.045, rim, vertices=18, rotation=(90, 0, 0), parent=root,
                 bevel=0.008)
        cylinder(f"Hub{side}", (x, 0, centre_z), 0.045, 0.12, "steel", vertices=10, rotation=(90, 0, 0),
                 parent=root, bevel=0.006)
    # Fork from the steering head down to the front axle.
    for index, y in enumerate((-0.065, 0.065)):
        cylinder(f"Fork{index}", (0.51, y, 0.47), 0.019, 0.46, trim, vertices=8, rotation=(0, -12, 0),
                 parent=root, bevel=0.004)
    box("Fender", (0.56, 0, 0.52), (0.34, 0.13, 0.04), body, parent=root, bevel=0.015, rotation=(0, -8, 0))
    # Leg shield with a rounded top, steering column behind it.
    box("Shield", (0.36, 0, 0.56), (0.06, 0.44, 0.5), body, parent=root, bevel=0.02, rotation=(0, -12, 0))
    cylinder("ShieldTop", (0.41, 0, 0.8), 0.22, 0.06, body, vertices=20, rotation=(0, 78, 0), parent=root,
             bevel=0.01)
    cylinder("Column", (0.44, 0, 0.88), 0.035, 0.26, trim, vertices=10, rotation=(0, -12, 0), parent=root,
             bevel=0.006)
    # Floorboard with rubber strips, the frame tube under it.
    box("Floor", (0.08, 0, 0.32), (0.5, 0.36, 0.05), body, parent=root, bevel=0.012)
    for index in range(4):
        box(f"Mat{index}", (0.08, -0.12 + index * 0.08, 0.35), (0.42, 0.03, 0.012), "rubber", parent=root,
            bevel=0.003)
    box("Frame", (0.12, 0, 0.27), (0.6, 0.08, 0.06), "steel", parent=root, bevel=0.01)
    # Round rear body over the engine and the rear wheel.
    sphere("Cowl", (-0.4, 0, 0.56), 0.3, body, parent=root, scale=(1.35, 0.85, 0.62))
    box("Engine", (-0.22, 0.07, 0.3), (0.26, 0.18, 0.17), "steel", parent=root, bevel=0.02)
    cylinder("Exhaust", (-0.5, 0.15, 0.24), 0.028, 0.46, trim, vertices=10, rotation=(0, 86, 0), parent=root,
             bevel=0.006)
    # Saddle, rack and the lights.
    box("Seat", (-0.3, 0, 0.8), (0.52, 0.27, 0.08), seat, parent=root, bevel=0.03)
    box("SeatBase", (-0.3, 0, 0.75), (0.44, 0.22, 0.04), "rubber", parent=root, bevel=0.01)
    for index, y in enumerate((-0.1, 0.1)):
        box(f"Rack{index}", (-0.68, y, 0.78), (0.26, 0.02, 0.02), trim, parent=root, bevel=0.004)
    box("RackBar", (-0.79, 0, 0.78), (0.02, 0.22, 0.02), trim, parent=root, bevel=0.004)
    box("TailLight", (-0.79, 0, 0.66), (0.04, 0.09, 0.05), "red", parent=root, bevel=0.01)
    box("Plate", (-0.8, 0, 0.55), (0.012, 0.16, 0.09), "paper" if worn else "gloss_cream", parent=root, bevel=0.0)
    # Handlebar with grips, lamp and mirrors.
    cylinder("Bar", (0.42, 0, 1.0), 0.018, 0.62, trim, vertices=8, rotation=(90, 0, 0), parent=root, bevel=0.004)
    for index, y in enumerate((-0.28, 0.28)):
        cylinder(f"Grip{index}", (0.42, y, 1.0), 0.026, 0.11, "rubber", vertices=8, rotation=(90, 0, 0),
                 parent=root, bevel=0.006)
    sphere("LampHousing", (0.5, 0, 0.97), 0.085, body, parent=root, scale=(0.9, 1.0, 1.0))
    cylinder("Lens", (0.575, 0, 0.97), 0.062, 0.02, "glass", vertices=16, rotation=(0, 90, 0), parent=root,
             bevel=0.0)
    mirrors = (0.22,) if worn else (-0.22, 0.22)
    for index, y in enumerate(mirrors):
        cylinder(f"MirrorStem{index}", (0.42, y, 1.1), 0.008, 0.2, trim, vertices=6, parent=root, bevel=0.0)
        cylinder(f"Mirror{index}", (0.42, y, 1.21), 0.05, 0.015, trim, vertices=14, rotation=(0, 80, 0),
                 parent=root, bevel=0.003)
    box("Stand", (-0.12, -0.12, 0.13), (0.03, 0.03, 0.26), "steel", parent=root, bevel=0.004, rotation=(25, 0, 0))
    if worn:
        sphere("Tear", (-0.34, -0.06, 0.845), 0.06, "cream", parent=root, scale=(1.2, 0.7, 0.25))
        for index, (x, y, z) in enumerate(((-0.5, -0.24, 0.6), (0.37, -0.2, 0.48), (-0.28, -0.25, 0.47))):
            sphere(f"Rust{index}", (x, y, z), 0.07, "rust", parent=root, scale=(1.0, 0.25, 0.8))
    else:
        box("Stripe", (-0.4, -0.262, 0.6), (0.5, 0.006, 0.035), "gloss_cream", parent=root, bevel=0.0)
        box("Stripe2", (-0.4, 0.262, 0.6), (0.5, 0.006, 0.035), "gloss_cream", parent=root, bevel=0.0)
        box("Badge", (0.32, -0.1, 0.72), (0.012, 0.1, 0.035), "chrome", parent=root, bevel=0.004,
            rotation=(0, -12, 0))


def build_restore_moped():
    kit.seed(2621)
    root = kit.root("MopedWorn")
    _moped(root, True)
    return root


def build_decor_moped():
    kit.seed(2622)
    root = kit.root("Moped")
    _moped(root, False)
    return root


# --- Jukebox ------------------------------------------------------------------------

def _jukebox(root, worn):
    """Jukebox 0.86 x 0.55 x 1.53 m: wooden case with an arched top, glass
    window over the records, coloured tubes round the arch, push buttons and a
    speaker grille. Worn: grey wood, dull tubes (one gone), a cracked window."""
    wood = "dead_wood" if worn else "gloss_wood"
    dark = "wood_dark" if worn else "gloss_wood_dark"
    trim = "steel" if worn else "chrome"
    tubes = ("sand", "dead_wood", "soil") if worn else ("gloss_red", "gloss_mustard", "gloss_teal")
    w, d, hb = 0.86, 0.55, 1.0
    top = 0.1 + hb
    fy = -d / 2
    box("Plinth", (0, 0, 0.05), (w + 0.04, d + 0.04, 0.1), dark, parent=root, bevel=0.02)
    box("Body", (0, 0, 0.1 + hb / 2), (w, d, hb), wood, parent=root, bevel=0.03)
    cylinder("Arch", (0, 0, top), w / 2, d, wood, vertices=32, rotation=(90, 0, 0), parent=root, bevel=0.02)
    # Window over the records, the records themselves.
    cylinder("Window", (0, fy - 0.004, top + 0.02), 0.3, 0.012, "glass", vertices=28, rotation=(90, 0, 0),
             parent=root, bevel=0.0)
    box("WindowLow", (0, fy - 0.004, top - 0.08), (0.6, 0.012, 0.2), "glass", parent=root, bevel=0.0)
    for index, x in enumerate((-0.15, 0.0, 0.15)):
        cylinder(f"Record{index}", (x, fy - 0.014, top - 0.02 + (0.05 if index == 1 else 0.0)), 0.085, 0.008, "ink",
                 vertices=18, rotation=(90, 0, 0), parent=root, bevel=0.0)
        cylinder(f"Label{index}", (x, fy - 0.02, top - 0.02 + (0.05 if index == 1 else 0.0)), 0.028, 0.006,
                 tubes[index], vertices=12, rotation=(90, 0, 0), parent=root, bevel=0.0)
    # Coloured tubes round the arch and down both sides.
    segments = 11
    for index in range(segments):
        if worn and index == 7:
            continue
        angle = math.pi * index / (segments - 1)
        x = math.cos(angle) * 0.39
        z = top + math.sin(angle) * 0.39
        cylinder(f"Tube{index}", (x, fy - 0.02, z), 0.034, 0.14, tubes[index % 3], vertices=10,
                 rotation=(0, -math.degrees(angle), 0), parent=root, bevel=0.008)
    for index, x in enumerate((-0.39, 0.39)):
        cylinder(f"Pillar{index}", (x, fy - 0.02, 0.1 + 0.5), 0.034, 0.95, tubes[index], vertices=10, parent=root,
                 bevel=0.008)
    # Title plate, push buttons, coin slot.
    box("Plate", (0, fy - 0.01, top - 0.28), (0.5, 0.02, 0.06), trim, parent=root, bevel=0.008)
    for index in range(8):
        box(f"Button{index}", (-0.245 + index * 0.07, fy - 0.016, top - 0.37), (0.045, 0.03, 0.035),
            "sand" if worn else "gloss_cream", parent=root, bevel=0.008)
    box("CoinSlot", (0.3, fy - 0.012, top - 0.47), (0.08, 0.02, 0.08), trim, parent=root, bevel=0.008)
    box("Slot", (0.3, fy - 0.024, top - 0.47), (0.008, 0.004, 0.04), "ink", parent=root, bevel=0.0)
    # Speaker grille with chrome bars.
    box("Grille", (0, fy - 0.004, 0.36), (0.6, 0.012, 0.36), dark, parent=root, bevel=0.0)
    for index in range(6):
        box(f"Bar{index}", (0, fy - 0.014, 0.22 + index * 0.056), (0.58, 0.016, 0.018), trim, parent=root,
            bevel=0.004)
    for index, x in enumerate((-w / 2 + 0.01, w / 2 - 0.01)):
        box(f"Edge{index}", (x, fy + 0.02, 0.1 + hb / 2), (0.03, 0.05, hb), trim, parent=root, bevel=0.008)
    if worn:
        box("Crack", (0.08, fy - 0.012, top + 0.08), (0.2, 0.004, 0.006), "ink", parent=root, bevel=0.0,
            rotation=(0, 32, 0))
        box("Crack2", (0.14, fy - 0.012, top + 0.02), (0.1, 0.004, 0.006), "ink", parent=root, bevel=0.0,
            rotation=(0, -20, 0))
        box("Board", (-0.2, fy - 0.02, 0.36), (0.22, 0.012, 0.3), "dead_wood", parent=root, bevel=0.004,
            rotation=(0, 8, 0))


def build_restore_jukebox():
    kit.seed(2631)
    root = kit.root("JukeboxWorn")
    _jukebox(root, True)
    return root


def build_decor_jukebox():
    kit.seed(2632)
    root = kit.root("Jukebox")
    _jukebox(root, False)
    return root


# --- Restoration stand ----------------------------------------------------------------

def build_restoration_stand():
    """Low wooden deck (2.0 x 1.1 m) for the big pieces, a side table for the
    small ones with a vice and the paint underneath, and a work lamp. 2.9 m
    wide in all, centred on the origin; pieces stand at (-0.45, 0, 0.16) on
    the deck or at (1.1, 0, 0.825) on the table."""
    kit.seed(2601)
    root = kit.root("RestorationStand")
    px, pw, pd = -0.45, 2.0, 1.1
    for index, y in enumerate((-0.44, 0.0, 0.44)):
        box(f"Runner{index}", (px, y, 0.045), (pw - 0.08, 0.1, 0.09), "wood_dark", parent=root, bevel=0.012)
    planks = 7
    for index in range(planks):
        x = px - pw / 2 + pw / planks * (index + 0.5)
        box(f"Plank{index}", (x, 0, 0.12), (pw / planks - 0.015, pd, 0.04), "wood_light" if index % 2 else "wood",
            parent=root, bevel=0.008, jitter=0.003)
    box("Cloth", (px + 0.05, 0.03, 0.144), (1.55, 0.82, 0.008), "cream", parent=root, bevel=0.002)
    # Side table for the radio.
    tx = 1.1
    box("TableTop", (tx, 0.02, 0.8), (0.72, 0.62, 0.05), "wood", parent=root, bevel=0.012)
    for index, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        box(f"TableLeg{index}", (tx + sx * 0.31, 0.02 + sy * 0.26, 0.39), (0.05, 0.05, 0.78), "wood_dark",
            parent=root, bevel=0.008)
    box("TableShelf", (tx, 0.02, 0.2), (0.64, 0.54, 0.03), "wood_light", parent=root, bevel=0.006)
    # Vice on the right front corner.
    box("ViceBase", (tx + 0.26, -0.2, 0.85), (0.12, 0.16, 0.05), "steel", parent=root, bevel=0.01)
    box("ViceJawA", (tx + 0.26, -0.27, 0.9), (0.12, 0.03, 0.06), "steel_light", parent=root, bevel=0.006)
    box("ViceJawB", (tx + 0.26, -0.15, 0.9), (0.12, 0.03, 0.06), "steel_light", parent=root, bevel=0.006)
    cylinder("ViceScrew", (tx + 0.26, -0.33, 0.89), 0.01, 0.16, "steel", vertices=6, rotation=(90, 0, 0),
             parent=root, bevel=0.0)
    cylinder("ViceHandle", (tx + 0.26, -0.4, 0.89), 0.008, 0.16, "steel_light", vertices=6, rotation=(0, 90, 0),
             parent=root, bevel=0.0)
    # Paint, brush, rag and oil on the shelf.
    cylinder("PaintCan", (tx - 0.16, 0.06, 0.285), 0.075, 0.14, "red", vertices=14, parent=root, bevel=0.008)
    cylinder("PaintLid", (tx - 0.16, 0.06, 0.358), 0.077, 0.008, "steel_light", vertices=14, parent=root, bevel=0.0)
    box("BrushHandle", (tx + 0.05, -0.12, 0.23), (0.2, 0.025, 0.02), "wood_light", parent=root, bevel=0.004,
        rotation=(0, 0, 20))
    box("BrushHead", (tx + 0.16, -0.08, 0.23), (0.05, 0.05, 0.03), "mustard", parent=root, bevel=0.006,
        rotation=(0, 0, 20))
    box("Rag", (tx + 0.18, 0.12, 0.222), (0.16, 0.14, 0.015), "cream", parent=root, bevel=0.004, rotation=(0, 0, -15))
    cylinder("OilCan", (tx - 0.02, 0.16, 0.265), 0.045, 0.1, "brass", vertices=12, parent=root, bevel=0.006)
    cylinder("OilSpout", (tx - 0.02, 0.16, 0.35), 0.012, 0.08, "brass", vertices=6, parent=root, bevel=0.0,
             radius_top=0.005)
    # Work lamp at the back left corner of the deck.
    lx, ly = px - pw / 2 + 0.12, 0.42
    cylinder("LampFoot", (lx, ly, 0.165), 0.09, 0.03, "steel", vertices=14, parent=root, bevel=0.006)
    cylinder("LampPole", (lx, ly, 0.78), 0.016, 1.2, "steel", vertices=8, parent=root, bevel=0.0)
    box("LampArm", (lx + 0.17, ly - 0.08, 1.36), (0.38, 0.025, 0.025), "steel", parent=root, bevel=0.004,
        rotation=(0, -12, -25))
    cylinder("LampShade", (lx + 0.34, ly - 0.16, 1.3), 0.11, 0.15, "mustard", vertices=14, rotation=(0, 35, -25),
             parent=root, bevel=0.006, radius_top=0.045)
    sphere("LampBulb", (lx + 0.37, ly - 0.17, 1.25), 0.04, "cream", parent=root)
    return root


ASSETS = {
    "restoration_stand": (build_restoration_stand, {"focus": (0, 0, 0.6), "ortho_scale": 3.4}),
    "restore_tube_radio": (build_restore_tube_radio, {"focus": (0, 0, 0.22), "ortho_scale": 0.7}),
    "decor_tube_radio": (build_decor_tube_radio, {"focus": (0, 0, 0.5), "ortho_scale": 1.2}),
    "clean_tube_radio": (build_clean_tube_radio, {"focus": (0, 0, 0.22), "ortho_scale": 0.7}),
    "restore_moped": (build_restore_moped, {"focus": (0, 0, 0.6), "ortho_scale": 2.0}),
    "decor_moped": (build_decor_moped, {"focus": (0, 0, 0.6), "ortho_scale": 2.0}),
    "restore_jukebox": (build_restore_jukebox, {"focus": (0, 0, 0.78), "ortho_scale": 1.9}),
    "decor_jukebox": (build_decor_jukebox, {"focus": (0, 0, 0.78), "ortho_scale": 1.9}),
}
