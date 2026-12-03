"""Business buildings (docs/yard-buildings.md): break container, workshop and
office container. All face -Y (Godot +Z, the door side). Footprints: the two
containers 6 x 2.5 m, the workshop 4 x 3 m.
"""
import math

import kit
from kit import box, cylinder, patch, rivet, sphere, torus, wonk


def _r(a, b):
    return kit._rng.uniform(a, b)


def _container(root, colour, length=5.9, depth=2.4, height=2.5):
    """A shipping container with ribbed walls, corner posts and a roof edge."""
    body = box("Shell", (0, 0, height / 2 + 0.05), (length, depth, height), colour, parent=root, bevel=0.04)
    wonk(body, 0.3)
    ribs = int(length / 0.32)
    for index in range(ribs):
        x = -length / 2 + 0.2 + index * (length - 0.4) / (ribs - 1)
        for side, y in (("F", -depth / 2 - 0.02), ("B", depth / 2 + 0.02)):
            box(f"Rib{side}{index}", (x, y, height / 2 + 0.05), (0.08, 0.04, height - 0.25), colour, parent=root,
                bevel=0.01)
    for index, (x, y) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        box(f"Corner{index}", (x * (length / 2 - 0.06), y * (depth / 2 - 0.06), height / 2 + 0.05),
            (0.14, 0.14, height + 0.06), "steel", parent=root, bevel=0.02)
    box("RoofEdgeF", (0, -depth / 2 + 0.05, height + 0.08), (length, 0.1, 0.08), "steel", parent=root, bevel=0.01)
    box("RoofEdgeB", (0, depth / 2 - 0.05, height + 0.08), (length, 0.1, 0.08), "steel", parent=root, bevel=0.01)
    for index in range(3):
        box(f"RoofRust{index}", (_r(-2.2, 2.2), _r(-0.8, 0.8), height + 0.06), (_r(0.4, 0.8), _r(0.3, 0.6), 0.01),
            "rust_light", parent=root, bevel=0.0)


def _window(name, x, z, width, height, parent, depth_y):
    box(f"{name}Frame", (x, depth_y - 0.03, z), (width + 0.1, 0.06, height + 0.1), "cream", parent=parent, bevel=0.01)
    box(f"{name}Glass", (x, depth_y - 0.06, z), (width, 0.02, height), "glass", parent=parent, bevel=0.0)
    box(f"{name}Bar", (x, depth_y - 0.075, z), (0.03, 0.02, height), "cream", parent=parent, bevel=0.0)


def build_break_container():
    kit.seed(1901)
    root = kit.root("BreakContainer")
    _container(root, "teal")
    front = -1.22
    box("Door", (1.9, front - 0.03, 1.05), (0.9, 0.06, 1.95), "cream", parent=root, bevel=0.02)
    sphere("DoorKnob", (1.55, front - 0.08, 1.05), 0.04, "brass", parent=root)
    _window("Window", -0.6, 1.45, 1.3, 0.75, root, front)
    box("Curtain", (-0.95, front - 0.07, 1.6), (0.45, 0.01, 0.4), "red", parent=root, bevel=0.0)
    # Awning over door and window.
    box("Awning", (0.6, front - 0.45, 2.3), (3.6, 0.9, 0.05), "mustard", parent=root, bevel=0.01,
        rotation=(-12, 0, 0))
    for index, x in enumerate((-1.1, 2.3)):
        cylinder(f"AwningPost{index}", (x, front - 0.85, 1.1), 0.035, 2.2, "steel", vertices=8, parent=root)
    # Bench, a little table with coffee, a plant.
    box("Bench", (-0.6, front - 0.6, 0.42), (1.4, 0.4, 0.08), "wood", parent=root, bevel=0.02)
    for index, x in enumerate((-1.2, 0.0)):
        box(f"BenchLeg{index}", (x, front - 0.6, 0.2), (0.08, 0.35, 0.4), "wood_dark", parent=root, bevel=0.01)
    cylinder("TableTop", (0.6, front - 0.65, 0.6), 0.28, 0.04, "wood_light", vertices=14, parent=root)
    cylinder("TableLeg", (0.6, front - 0.65, 0.3), 0.04, 0.6, "steel", vertices=8, parent=root)
    cylinder("Mug", (0.55, front - 0.6, 0.67), 0.04, 0.09, "red", vertices=10, parent=root)
    cylinder("Thermos", (0.7, front - 0.7, 0.72), 0.045, 0.2, "teal", vertices=10, parent=root)
    cylinder("Pot", (-1.7, front - 0.4, 0.2), 0.16, 0.36, "rust_light", vertices=10, parent=root)
    sphere("Plant", (-1.7, front - 0.4, 0.5), 0.22, "green", parent=root, scale=(1, 1, 0.8))
    # Sign "Pause" (a coffee cup).
    box("SignBoard", (1.9, front - 0.04, 2.15), (0.6, 0.03, 0.3), "cream", parent=root, bevel=0.01)
    torus("SignCup", (1.9, front - 0.07, 2.13), 0.06, 0.02, "ink", rotation=(90, 0, 0), parent=root)
    return root


def build_workshop():
    kit.seed(1911)
    root = kit.root("Workshop")
    box("Floor", (0, 0, 0.04), (3.9, 2.9, 0.08), "concrete", parent=root, bevel=0.02)
    # Half-open lean-to: walls and roof only over the back, so the bench shows.
    box("BackWall", (0, 1.35, 1.3), (3.9, 0.2, 2.5), "wood_dark", parent=root, bevel=0.03)
    for side, x in (("L", -1.85), ("R", 1.85)):
        box(f"Wall{side}", (x, 0.9, 1.15), (0.2, 1.1, 2.2), "wood", parent=root, bevel=0.03)
    roof = box("Roof", (0, 0.75, 2.45), (4.2, 1.6, 0.1), "rust", parent=root, bevel=0.03, rotation=(-14, 0, 0))
    wonk(roof, 0.4)
    for index in range(7):
        box(f"RoofRib{index}", (-1.8 + index * 0.6, 0.75, 2.51), (0.06, 1.6, 0.05), "rust_light", parent=root,
            bevel=0.005, rotation=(-14, 0, 0))
    for index, x in enumerate((-1.85, 1.85)):
        box(f"RoofPost{index}", (x, 0.05, 1.1), (0.12, 0.12, 2.2), "wood_dark", parent=root, bevel=0.02)
    # Workbench along the back with a vice; tools on a pegboard.
    box("Bench", (-0.3, 1.0, 0.85), (2.4, 0.6, 0.08), "wood_light", parent=root, bevel=0.02)
    for index, x in enumerate((-1.4, 0.8)):
        box(f"BenchLeg{index}", (x, 1.0, 0.42), (0.08, 0.5, 0.84), "wood_dark", parent=root, bevel=0.01)
    box("Vice", (0.6, 0.85, 0.98), (0.2, 0.18, 0.18), "teal", parent=root, bevel=0.02)
    box("Pegboard", (-0.3, 1.23, 1.6), (2.2, 0.03, 0.9), "cream", parent=root, bevel=0.01)
    for index in range(6):
        x = -1.2 + index * 0.36
        box(f"Tool{index}", (x, 1.2, 1.6 + _r(-0.15, 0.15)), (0.05, 0.02, _r(0.25, 0.45)),
            ["red", "steel_light", "mustard", "ink", "teal", "steel"][index], parent=root, bevel=0.005,
            rotation=(0, _r(-15, 15), 0))
    # Anvil, gas bottles, a drill press.
    box("AnvilBase", (1.1, 0.1, 0.3), (0.3, 0.3, 0.5), "ink", parent=root, bevel=0.02)
    box("Anvil", (1.1, 0.1, 0.62), (0.55, 0.22, 0.16), "steel", parent=root, bevel=0.03)
    for index, x in enumerate((-1.55, -1.3)):
        cylinder(f"Gas{index}", (x, -0.2, 0.55), 0.12, 1.0, "red" if index == 0 else "green", vertices=12,
                 parent=root)
        sphere(f"GasCap{index}", (x, -0.2, 1.08), 0.08, "steel_light", parent=root)
    cylinder("DrillColumn", (1.5, 0.95, 1.0), 0.05, 1.9, "steel", vertices=10, parent=root)
    box("DrillHead", (1.5, 0.85, 1.75), (0.25, 0.4, 0.3), "mustard", parent=root, bevel=0.03)
    # Sign on the roof edge: a spanner.
    box("SignBoard", (0, -0.05, 2.3), (0.9, 0.04, 0.32), "wood_light", parent=root, bevel=0.01)
    box("SignSpanner", (0, -0.08, 2.3), (0.55, 0.02, 0.07), "ink", parent=root, bevel=0.0, rotation=(0, 20, 0))
    for index, x in enumerate((-0.38, 0.38)):
        rivet(f"SignRivet{index}", (x, -0.08, 2.3), (90, 0, 0), "steel_light", parent=root)
    # A wheel on a stand being trued and a crate of parts at the front.
    box("PartsCrate", (-0.6, -0.9, 0.25), (0.6, 0.45, 0.4), "wood", parent=root, bevel=0.02)
    for index in range(4):
        box(f"Part{index}", (-0.75 + index * 0.1, -0.9, 0.5), (0.08, 0.3, 0.06), "steel_light", parent=root,
            bevel=0.005, rotation=(0, 0, index * 25))
    return root


def build_office_container():
    kit.seed(1921)
    root = kit.root("OfficeContainer")
    _container(root, "mustard")
    front = -1.22
    box("Door", (-2.1, front - 0.03, 1.05), (0.9, 0.06, 1.95), "steel_light", parent=root, bevel=0.02)
    sphere("DoorKnob", (-1.75, front - 0.08, 1.05), 0.04, "brass", parent=root)
    box("Step", (-2.1, front - 0.35, 0.1), (1.1, 0.5, 0.2), "steel", parent=root, bevel=0.02)
    _window("WindowA", -0.4, 1.45, 1.0, 0.8, root, front)
    _window("WindowB", 1.2, 1.45, 1.0, 0.8, root, front)
    # Desk behind the window, a lamp, a pile of folders.
    box("DeskTop", (0.4, front + 0.25, 1.02), (1.8, 0.04, 0.02), "wood", parent=root, bevel=0.0)
    box("Folders", (1.05, front - 0.08, 1.15), (0.3, 0.01, 0.2), "red", parent=root, bevel=0.0)
    # Sign "Büro" plate and an air conditioner on the side.
    box("SignBoard", (0.4, front - 0.05, 2.25), (1.4, 0.04, 0.34), "cream", parent=root, bevel=0.01)
    for index in range(4):
        box(f"SignLetter{index}", (0.0 + index * 0.27, front - 0.08, 2.25), (0.14, 0.01, 0.18), "ink", parent=root,
            bevel=0.0)
    box("AirCon", (3.07, 0.2, 1.6), (0.25, 0.7, 0.5), "steel_light", parent=root, bevel=0.03)
    for index in range(4):
        box(f"AirConFin{index}", (3.2, 0.2, 1.45 + index * 0.1), (0.01, 0.6, 0.03), "steel", parent=root, bevel=0.0)
    # Letterbox and a mat.
    box("Letterbox", (-1.45, front - 0.1, 1.1), (0.3, 0.15, 0.4), "red", parent=root, bevel=0.03)
    box("Mat", (-2.1, front - 0.75, 0.03), (0.8, 0.4, 0.02), "rubber", parent=root, bevel=0.005)
    return root


def build_staff_trolley():
    """Transport trolley the workers push (docs/transport-trolley.md): a low
    platform with mesh sides, four castors and the push handle at +Y (the
    worker's side). Load sits on top at z ~0.42."""
    kit.seed(1931)
    root = kit.root("StaffTrolley")
    box("Deck", (0, 0, 0.28), (0.75, 0.9, 0.05), "green", parent=root, bevel=0.02)
    for side, x in (("L", -0.37), ("R", 0.37)):
        box(f"Side{side}", (x, 0, 0.42), (0.03, 0.9, 0.24), "steel_light", parent=root, bevel=0.005)
        for index in range(4):
            box(f"Mesh{side}{index}", (x, -0.33 + index * 0.22, 0.42), (0.035, 0.02, 0.22), "steel", parent=root,
                bevel=0.0)
    box("Front", (0, -0.45, 0.42), (0.75, 0.03, 0.24), "steel_light", parent=root, bevel=0.005)
    for index, (x, y) in enumerate(((-0.3, -0.36), (0.3, -0.36), (-0.3, 0.36), (0.3, 0.36))):
        cylinder(f"Castor{index}", (x, y, 0.11), 0.1, 0.06, "tyre", vertices=12, rotation=(0, 90, 0), parent=root)
        box(f"Fork{index}", (x, y, 0.2), (0.08, 0.06, 0.08), "steel", parent=root, bevel=0.01)
    for side, x in (("L", -0.3), ("R", 0.3)):
        cylinder(f"HandlePost{side}", (x, 0.47, 0.6), 0.02, 0.65, "steel", vertices=8, parent=root,
                 rotation=(-12, 0, 0))
    cylinder("HandleBar", (0, 0.54, 0.92), 0.025, 0.66, "red", vertices=8, rotation=(0, 90, 0), parent=root)
    patch("TrolleyPatch", (0.2, -0.47, 0.45), (0.18, 0.12), "mustard", parent=root, rotation=(90, 0, 0), rivets=2)
    return root


def build_collection_bin():
    """Roll-off skip (docs/collection-bin.md): sloped ends, rails, a painted
    number. The pile inside is the group Fill (the game scales it)."""
    kit.seed(1941)
    root = kit.root("CollectionBin")
    box("Floor", (0, 0, 0.12), (2.6, 1.5, 0.08), "mustard", parent=root, bevel=0.02)
    for side, y in (("F", -0.74), ("B", 0.74)):
        wall = box(f"Wall{side}", (0, y, 0.55), (2.6, 0.08, 0.9), "mustard", parent=root, bevel=0.03)
        wonk(wall, 0.5)
        for index in range(5):
            box(f"Rib{side}{index}", (-1.0 + index * 0.5, y + (-0.05 if side == "F" else 0.05), 0.55),
                (0.07, 0.05, 0.86), "mustard", parent=root, bevel=0.01)
    for side, x, angle in (("L", -1.38, 18), ("R", 1.38, -18)):
        box(f"End{side}", (x, 0, 0.55), (0.08, 1.5, 1.0), "mustard", parent=root, bevel=0.03, rotation=(0, angle, 0))
    for side, y in (("F", -0.55), ("B", 0.55)):
        box(f"Rail{side}", (0, y, 0.05), (2.8, 0.12, 0.1), "steel", parent=root, bevel=0.01)
    box("Number", (0.4, -0.79, 0.62), (0.5, 0.01, 0.28), "cream", parent=root, bevel=0.0)
    box("NumberInk", (0.4, -0.795, 0.62), (0.32, 0.005, 0.14), "ink", parent=root, bevel=0.0)
    for index, x in enumerate((-1.1, 1.1)):
        torus(f"Hook{index}", (x * 1.2, 0, 0.9), 0.08, 0.02, "steel", rotation=(90, 0, 90), parent=root)
    fill = kit.group("Fill", (0, 0, 0.16), parent=root)
    box("PileCore", (0, 0, 0.35), (2.3, 1.3, 0.7), "steel", parent=fill, bevel=0.1, jitter=0.03)
    for index in range(14):
        x = -1.0 + (index % 7) * 0.33
        y = -0.4 + (index // 7) * 0.7
        box(f"Junk{index}", (x, y, 0.72), (0.22, 0.14, 0.1), ["rust", "copper", "steel_light", "wood", "teal"][index % 5],
            parent=fill, bevel=0.01, rotation=(index * 13 % 30, index * 7 % 25, index * 31 % 90))
    return root


ASSETS = {
    "collection_bin": (build_collection_bin, {"focus": (0, 0, 0.5), "ortho_scale": 3.6}),
    "staff_trolley": (build_staff_trolley, {"focus": (0, 0, 0.4), "ortho_scale": 1.6}),
    "break_container": (build_break_container, {"focus": (0, -0.3, 1.2), "ortho_scale": 7.5}),
    "workshop": (build_workshop, {"focus": (0, 0, 1.3), "ortho_scale": 6.0}),
    "office_container": (build_office_container, {"focus": (0, -0.3, 1.2), "ortho_scale": 7.5}),
}
