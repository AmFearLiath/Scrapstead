"""Props for the yard's week (docs/day-rhythm.md, Etappe 2).

The travelling trader's little van with an awning and a counter, parked at the
gate on Fridays. Built by build_props.py (see ASSETS at the bottom).
"""

import kit
from kit import box, cylinder, sphere


def build_trader_van():
    """A small, round-shouldered plum van; the side opens into a counter under
    a striped awning. Blender -Y is the open side (towards the yard)."""
    kit.seed(4101)
    root = kit.root("TraderVan")
    # Body and cab.
    box("Body", (0.35, 0.0, 1.05), (2.7, 1.7, 1.45), "plum", parent=root, bevel=0.12, jitter=0.01)
    box("Roof", (0.35, 0.0, 1.82), (2.8, 1.78, 0.1), "cream", parent=root, bevel=0.04)
    box("Cab", (-1.45, 0.0, 0.85), (1.0, 1.6, 1.05), "cream", parent=root, bevel=0.14, jitter=0.01)
    box("Bonnet", (-1.98, 0.0, 0.58), (0.35, 1.5, 0.5), "cream", parent=root, bevel=0.1)
    box("Windscreen", (-1.6, 0.0, 1.18), (0.62, 1.4, 0.42), "window", parent=root, bevel=0.05)
    box("Bumper", (-2.18, 0.0, 0.38), (0.12, 1.66, 0.16), "steel_light", parent=root, bevel=0.03)
    for side in (-1, 1):
        sphere(f"Headlight{'L' if side < 0 else 'R'}", (-2.16, side * 0.55, 0.66), 0.1, "mustard", parent=root)
    for index, (x, y) in enumerate(((-1.35, -0.86), (-1.35, 0.86), (1.15, -0.86), (1.15, 0.86))):
        cylinder(f"Wheel{index}", (x, y, 0.32), 0.32, 0.22, "tyre", rotation=(90, 0, 0), parent=root, vertices=14)
        cylinder(f"Hub{index}", (x, y * 1.08, 0.32), 0.12, 0.06, "steel_light", rotation=(90, 0, 0), parent=root,
                 vertices=10)
    # The open side: a counter with goods and a striped awning.
    box("Hatch", (0.35, -0.86, 1.12), (2.2, 0.04, 0.82), "wood_dark", parent=root, bevel=0.02)
    box("Counter", (0.35, -1.02, 0.72), (2.3, 0.4, 0.08), "wood_light", parent=root, bevel=0.02)
    for index in range(6):
        colour = "mustard" if index % 2 == 0 else "cream"
        box(f"Awning{index}", (-0.65 + index * 0.4, -1.32, 1.72), (0.4, 0.95, 0.05), colour, parent=root,
            rotation=(-14, 0, 0), bevel=0.01)
    for index, (x, colour) in enumerate(((-0.45, "copper"), (0.05, "brass"), (0.6, "teal"), (1.05, "red"))):
        box(f"Ware{index}", (x, -1.02, 0.84), (0.24, 0.22, 0.18), colour, parent=root, bevel=0.03, jitter=0.01)
    box("Sign", (0.35, 0.0, 2.12), (1.7, 0.08, 0.42), "mustard", parent=root, bevel=0.03)
    for index in range(4):
        box(f"Letter{index}", (-0.25 + index * 0.4, -0.05, 2.12), (0.22, 0.02, 0.2), "ink", parent=root, bevel=0.0)
    cylinder("SignPost", (0.35, 0.0, 1.95), 0.03, 0.2, "steel", parent=root, vertices=8)
    sphere("Lamp", (1.45, -1.3, 1.45), 0.09, "mustard", parent=root)
    # Crates on the ground next to the van.
    box("Crate0", (1.75, -1.25, 0.22), (0.5, 0.45, 0.44), "wood", parent=root, bevel=0.03, jitter=0.02)
    box("Crate1", (1.8, -1.2, 0.62), (0.4, 0.38, 0.34), "wood_light", parent=root, bevel=0.03, jitter=0.02,
        rotation=(0, 0, 12))
    return root


ASSETS = {
    "trader_van": (build_trader_van, {"focus": (0, -0.3, 1.0), "ortho_scale": 6.0}),
}
