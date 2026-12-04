"""The region (docs/region.md): Kowalski's old pickup for the salvage trips and
Walt's map board at the gate. Everything faces -Y (Godot +Z).
"""
import kit
from kit import box, cylinder, group, patch, rivet, sphere, torus


def build_pickup_truck():
    """Old pickup 4.6 x 1.9 m: rounded rust-red cab with a mustard door patch
    (Kowalski's), a wooden-sided bed with a spare tyre and a rope coil."""
    kit.seed(2201)
    root = kit.root("PickupTruck")
    box("Chassis", (0, 0.1, 0.42), (1.5, 4.4, 0.22), "ink", parent=root, bevel=0.03)
    # Bonnet and cab.
    box("Bonnet", (0, -1.55, 0.92), (1.75, 1.2, 0.62), "wreck_red", parent=root, bevel=0.14, jitter=0.006)
    box("Cab", (0, -0.45, 1.2), (1.8, 1.15, 1.15), "wreck_red", parent=root, bevel=0.16, jitter=0.006)
    box("CabRoof", (0, -0.42, 1.8), (1.65, 1.0, 0.1), "wreck_red", parent=root, bevel=0.06)
    box("Windscreen", (0, -1.03, 1.42), (1.55, 0.05, 0.5), "window", parent=root, bevel=0.03, rotation=(-14, 0, 0))
    box("RearWindow", (0, 0.13, 1.45), (1.2, 0.04, 0.35), "window", parent=root, bevel=0.02)
    for side, x in (("L", -0.91), ("R", 0.91)):
        box(f"SideWindow{side}", (x, -0.52, 1.45), (0.04, 0.7, 0.42), "window", parent=root, bevel=0.02)
        box(f"Door{side}", (x * 1.005, -0.45, 0.98), (0.03, 0.95, 0.5), "mustard", parent=root, bevel=0.02)
        rivet(f"Handle{side}", (x * 1.03, -0.1, 1.12), (0, 90, 0), "steel_light", parent=root, size=0.04)
        box(f"Mirror{side}", (x * 1.1, -0.98, 1.4), (0.05, 0.1, 0.2), "ink", parent=root, bevel=0.02)
    patch("DoorPatch", (0.92, -0.75, 0.88), (0.25, 0.2), "rust", parent=root, rotation=(0, 90, 0), rivets=4)
    box("Grille", (0, -2.16, 0.9), (1.3, 0.04, 0.38), "steel", parent=root, bevel=0.02)
    for index in range(5):
        box(f"GrilleBar{index}", (-0.52 + index * 0.26, -2.19, 0.9), (0.04, 0.02, 0.34), "steel_light", parent=root,
            bevel=0.0)
    box("Bumper", (0, -2.2, 0.55), (1.85, 0.12, 0.18), "steel_light", parent=root, bevel=0.04)
    for side, x in (("L", -0.66), ("R", 0.66)):
        cylinder(f"Lamp{side}", (x, -2.18, 1.0), 0.12, 0.06, "cream", vertices=14, rotation=(90, 0, 0), parent=root)
    # Bed with wooden sides.
    box("Bed", (0, 1.25, 0.72), (1.75, 2.0, 0.1), "steel", parent=root, bevel=0.02)
    for side, x in (("L", -0.86), ("R", 0.86)):
        box(f"Side{side}", (x, 1.25, 0.98), (0.07, 2.0, 0.45), "wood", parent=root, bevel=0.02, jitter=0.004)
        box(f"SideRail{side}", (x, 1.25, 1.22), (0.09, 2.04, 0.05), "wood_dark", parent=root, bevel=0.01)
    box("Tailgate", (0, 2.24, 0.98), (1.75, 0.07, 0.45), "wood", parent=root, bevel=0.02)
    box("Plate", (0, 2.29, 0.62), (0.5, 0.02, 0.14), "cream", parent=root, bevel=0.01)
    for side, x in (("L", -0.7), ("R", 0.7)):
        box(f"TailLight{side}", (x, 2.29, 0.85), (0.16, 0.03, 0.1), "red", parent=root, bevel=0.01)
    # Load: spare tyre, rope coil, a crate.
    cylinder("SpareTyre", (-0.35, 1.65, 0.86), 0.36, 0.2, "tyre", vertices=18, parent=root)
    cylinder("SpareHub", (-0.35, 1.65, 0.97), 0.16, 0.04, "steel_light", vertices=12, parent=root)
    torus("Rope", (0.42, 0.75, 0.82), 0.22, 0.05, "wood_light", parent=root)
    box("Crate", (0.4, 1.7, 0.95), (0.5, 0.5, 0.4), "wood_light", parent=root, bevel=0.03, rotation=(0, 0, 12))
    # Wheels.
    for index, y in enumerate((-1.45, 1.45)):
        for side, x in (("L", -0.84), ("R", 0.84)):
            cylinder(f"Tyre{index}{side}", (x, y, 0.38), 0.38, 0.28, "tyre", vertices=18, rotation=(0, 90, 0),
                     parent=root)
            cylinder(f"Hub{index}{side}", (x * 1.12, y, 0.38), 0.16, 0.05, "cream", vertices=12,
                     rotation=(0, 90, 0), parent=root)
            box(f"Fender{index}{side}", (x * 1.02, y, 0.8), (0.24, 0.9, 0.08), "wreck_red", parent=root, bevel=0.03)
    return root


def build_region_board():
    """Walt's map of the valley on a weathered board: two posts, a little roof,
    a paper map with coloured pins and string to the yard."""
    kit.seed(2202)
    root = kit.root("RegionBoard")
    for side, x in (("L", -0.82), ("R", 0.82)):
        box(f"Post{side}", (x, 0, 0.95), (0.12, 0.12, 1.9), "wood_dark", parent=root, bevel=0.02, jitter=0.004)
    box("Board", (0, 0, 1.25), (1.6, 0.08, 1.05), "wood", parent=root, bevel=0.03, jitter=0.004)
    box("Roof", (0, 0.02, 1.92), (1.95, 0.42, 0.07), "rust_light", parent=root, bevel=0.02, rotation=(14, 0, 0))
    box("Map", (0, -0.05, 1.25), (1.42, 0.02, 0.88), "paper", parent=root, bevel=0.005)
    # Hand-drawn valley: river, road, a forest, the town block.
    box("River", (-0.15, -0.065, 1.3), (1.3, 0.005, 0.05), "glass", parent=root, bevel=0.0, rotation=(0, 18, 0))
    box("Road", (0.1, -0.065, 1.2), (0.05, 0.005, 0.8), "sand", parent=root, bevel=0.0, rotation=(0, -25, 0))
    for index, (x, z) in enumerate(((-0.5, 1.0), (-0.4, 0.92), (-0.56, 0.9))):
        sphere(f"Tree{index}", (x, -0.07, z), 0.06, "green", parent=root, scale=(1, 0.3, 1))
    box("Town", (0.32, -0.068, 1.34), (0.22, 0.01, 0.14), "wood_light", parent=root, bevel=0.0)
    # Pins: yard (red), town, farm, industry, railway.
    pins = (("Yard", (0.0, 1.13), "red"), ("Town", (0.32, 1.34), "mustard"), ("Farm", (-0.45, 0.95), "green"),
            ("Industry", (-0.36, 1.53), "steel"), ("Railway", (0.4, 1.6), "plum"))
    for name, (x, z), colour in pins:
        sphere(f"Pin{name}", (x, -0.1, z), 0.035, colour, parent=root)
    box("Title", (0, -0.06, 1.74), (0.8, 0.02, 0.12), "cream", parent=root, bevel=0.01)
    box("TitleInk", (0, -0.075, 1.74), (0.6, 0.005, 0.03), "ink", parent=root, bevel=0.0)
    return root


ASSETS = {
    "pickup_truck": (build_pickup_truck, {"focus": (0, 0, 0.9), "ortho_scale": 5.6}),
    "region_board": (build_region_board, {"focus": (0, 0, 1.1), "ortho_scale": 2.8}),
}
