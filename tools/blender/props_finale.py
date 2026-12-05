"""The main goal (docs/main-goal.md, Phase 5 Etappe 3): the level-5 yard sign,
the gold master plaque and the party decoration for the finale.
Models face -Y (Godot +Z).
"""
import math

import kit
from kit import box, cylinder, sphere, torus


def build_yard_sign_5():
    """Level 5: the gantry grows a second beam, a green network emblem of
    three linked rings and a row of bulbs along the frame."""
    import props_signs
    board_z = props_signs.BOARD_Z
    kit.seed(351)
    root = kit.root("YardSign5")
    for side, x in (("L", -1.85), ("R", 1.85)):
        box(f"Post{side}", (x, 0.06, 1.4), (0.24, 0.24, 2.8), "teal", parent=root, bevel=0.03)
        for index in range(6):
            box(f"Brace{side}{index}", (x, -0.07, 0.3 + index * 0.42), (0.26, 0.03, 0.04), "steel_light",
                parent=root, bevel=0.0, rotation=(0, 35 if index % 2 else -35, 0))
        box(f"Foot{side}", (x, 0.06, 0.08), (0.5, 0.5, 0.16), "concrete", parent=root, bevel=0.03)
    box("Frame", (0, 0.02, board_z), (3.7, 0.12, 1.1), "teal", parent=root, bevel=0.04)
    box("Border", (0, 0.0, board_z), (3.56, 0.12, 0.98), "mustard", parent=root, bevel=0.02)
    box("Board", (0, -0.01, board_z), (3.42, 0.12, 0.86), "ink", parent=root, bevel=0.01)
    for index in range(13):
        sphere(f"Bulb{index}", (-1.68 + index * 0.28, -0.08, board_z - 0.5), 0.045, "cream", parent=root)
    box("TopBeam", (0, 0.02, board_z + 0.7), (3.9, 0.16, 0.16), "steel", parent=root, bevel=0.03)
    box("TopBeam2", (0, 0.02, board_z + 1.32), (2.2, 0.12, 0.12), "steel", parent=root, bevel=0.03)
    for side, x in (("L", -1.0), ("R", 1.0)):
        box(f"Strut{side}", (x * 0.95, 0.02, board_z + 1.0), (0.1, 0.1, 0.62), "steel", parent=root, bevel=0.02)
    # Network emblem: three rings linked by bars.
    for index, (x, z) in enumerate(((-0.42, 1.0), (0.42, 1.0), (0.0, 1.38))):
        torus(f"Ring{index}", (x, -0.02, board_z + z), 0.14, 0.035, "green", rotation=(90, 0, 0), parent=root)
    for index, (x, z, angle) in enumerate(((0.0, 1.0, 0), (-0.21, 1.19, -42), (0.21, 1.19, 42))):
        box(f"Link{index}", (x, -0.02, board_z + z), (0.56, 0.03, 0.04), "green", parent=root, bevel=0.0,
            rotation=(0, angle, 0))
    return root


def build_master_plaque():
    """A small gold plaque with a star, screwed below the sign's board."""
    kit.seed(352)
    root = kit.root("MasterPlaque")
    box("Plate", (0, 0, 0), (0.7, 0.04, 0.26), "brass", parent=root, bevel=0.02)
    box("Rim", (0, -0.022, 0), (0.62, 0.01, 0.18), "mustard", parent=root, bevel=0.0)
    cylinder("Medal", (0, -0.03, 0), 0.085, 0.012, "cream", vertices=16, rotation=(90, 0, 0), parent=root)
    cylinder("MedalCore", (0, -0.04, 0), 0.055, 0.012, "mustard", vertices=16, rotation=(90, 0, 0), parent=root)
    for side, x in (("L", -0.19), ("R", 0.19)):
        box(f"Line{side}", (x, -0.03, 0), (0.18, 0.01, 0.025), "ink", parent=root, bevel=0.0)
    for x in (-0.3, 0.3):
        cylinder(f"Screw{x}", (x, -0.025, 0), 0.02, 0.01, "steel", vertices=8, rotation=(90, 0, 0), parent=root)
    return root


def build_party_bunting():
    """A 12 m string of triangle flags between two poles, sagging in the middle."""
    kit.seed(353)
    root = kit.root("PartyBunting")
    span = 12.0
    for side, x in (("L", -span / 2), ("R", span / 2)):
        cylinder(f"Pole{side}", (x, 0, 1.6), 0.06, 3.2, "wood_dark", vertices=8, parent=root)
        cylinder(f"Foot{side}", (x, 0, 0.06), 0.25, 0.12, "concrete", vertices=10, parent=root)
    colours = ("red", "mustard", "teal", "cream", "green", "plum")
    count = 26
    for index in range(count):
        t = (index + 0.5) / count
        x = -span / 2 + t * span
        sag = 0.9 * 4 * t * (1 - t)
        z = 3.05 - sag
        box(f"Flag{index}", (x, 0, z - 0.2), (0.32, 0.015, 0.34), colours[index % len(colours)], parent=root,
            bevel=0.0, rotation=(0, 45, 0), )
    for index in range(24):
        t0 = index / 24
        t1 = (index + 1) / 24
        x0, x1 = -span / 2 + t0 * span, -span / 2 + t1 * span
        z0, z1 = 3.05 - 0.9 * 4 * t0 * (1 - t0), 3.05 - 0.9 * 4 * t1 * (1 - t1)
        length = math.hypot(x1 - x0, z1 - z0)
        angle = math.degrees(math.atan2(z1 - z0, x1 - x0))
        box(f"Cord{index}", ((x0 + x1) / 2, 0, (z0 + z1) / 2), (length, 0.015, 0.015), "ink", parent=root,
            bevel=0.0, rotation=(0, -angle, 0))
    return root


def build_party_table():
    """A trestle table with a cake, lemonade and paper cups."""
    kit.seed(354)
    root = kit.root("PartyTable")
    box("Top", (0, 0, 0.78), (2.2, 0.9, 0.06), "wood_light", parent=root, bevel=0.02)
    box("Cloth", (0, 0, 0.815), (2.0, 0.92, 0.012), "cream", parent=root, bevel=0.0)
    for side, x in (("L", -0.85), ("R", 0.85)):
        box(f"Trestle{side}A", (x, -0.25, 0.38), (0.06, 0.06, 0.8), "wood_dark", parent=root, bevel=0.01,
            rotation=(18, 0, 0))
        box(f"Trestle{side}B", (x, 0.25, 0.38), (0.06, 0.06, 0.8), "wood_dark", parent=root, bevel=0.01,
            rotation=(-18, 0, 0))
    cylinder("CakePlate", (-0.4, 0, 0.83), 0.26, 0.02, "steel_light", vertices=16, parent=root)
    cylinder("Cake", (-0.4, 0, 0.92), 0.22, 0.16, "wood_light", vertices=16, parent=root)
    cylinder("Icing", (-0.4, 0, 1.005), 0.225, 0.03, "cream", vertices=16, parent=root)
    for index in range(6):
        a = math.radians(index * 60)
        sphere(f"Cherry{index}", (-0.4 + math.cos(a) * 0.15, math.sin(a) * 0.15, 1.04), 0.025, "red", parent=root)
    cylinder("Candle", (-0.4, 0, 1.08), 0.012, 0.1, "mustard", vertices=6, parent=root)
    cylinder("Jug", (0.35, 0.1, 0.94), 0.09, 0.24, "glass", vertices=12, parent=root)
    cylinder("Lemonade", (0.35, 0.1, 0.9), 0.085, 0.14, "mustard", vertices=12, parent=root)
    for index in range(4):
        cylinder(f"Cup{index}", (0.6 + (index % 2) * 0.16, -0.2 + (index // 2) * 0.18, 0.87), 0.04, 0.1,
                 ("red", "teal", "cream", "mustard")[index], vertices=10, parent=root)
    return root


def build_party_lanterns():
    """A short string of paper lanterns on a wire between two posts (6 m)."""
    kit.seed(355)
    root = kit.root("PartyLanterns")
    span = 6.0
    for side, x in (("L", -span / 2), ("R", span / 2)):
        cylinder(f"Post{side}", (x, 0, 1.4), 0.05, 2.8, "steel", vertices=8, parent=root)
        cylinder(f"Foot{side}", (x, 0, 0.05), 0.2, 0.1, "concrete", vertices=10, parent=root)
    box("Wire", (0, 0, 2.7), (span, 0.012, 0.012), "ink", parent=root, bevel=0.0)
    colours = ("red", "mustard", "teal", "cream", "plum", "green", "red")
    for index in range(7):
        x = -span / 2 + (index + 0.5) * span / 7
        cylinder(f"String{index}", (x, 0, 2.6), 0.006, 0.2, "ink", vertices=4, parent=root, bevel=0.0)
        sphere(f"Lantern{index}", (x, 0, 2.38), 0.17, colours[index], parent=root, scale=(1, 1, 1.2))
        cylinder(f"Cap{index}", (x, 0, 2.56), 0.07, 0.04, "ink", vertices=8, parent=root)
    return root


ASSETS = {
    "yard_sign_5": (build_yard_sign_5, {"focus": (0, 0, 1.6), "ortho_scale": 4.6}),
    "master_plaque": (build_master_plaque, {"focus": (0, 0, 0), "ortho_scale": 0.9}),
    "party_bunting": (build_party_bunting, {"focus": (0, 0, 1.8), "ortho_scale": 13.0}),
    "party_table": (build_party_table, {"focus": (0, 0, 0.7), "ortho_scale": 2.6}),
    "party_lanterns": (build_party_lanterns, {"focus": (0, 0, 1.6), "ortho_scale": 6.8}),
}
