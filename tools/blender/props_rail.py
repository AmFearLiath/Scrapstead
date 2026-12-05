"""Rail siding (docs/region.md, Etappe 3): a track piece, the buffer stop, the
open freight wagon and the loading ramp inside the north fence.
Track and wagon run along X (Godot X); the ramp faces -Y (Godot +Z, the yard).
"""
import kit
from kit import box, cylinder, patch, rivet, sphere


def build_rail_track():
    """4 m of track along X: two steel rails on seven wooden sleepers, gravel."""
    kit.seed(2301)
    root = kit.root("RailTrack")
    box("Ballast", (0, 0, 0.05), (4.0, 2.6, 0.1), "concrete", parent=root, bevel=0.03, jitter=0.01)
    for index in range(7):
        x = -1.72 + index * 0.573
        box(f"Sleeper{index}", (x, 0, 0.14), (0.24, 2.2, 0.1), "wood_dark", parent=root, bevel=0.02, jitter=0.006)
    for side, y in (("L", -0.72), ("R", 0.72)):
        box(f"Rail{side}", (0, y, 0.25), (4.0, 0.08, 0.12), "steel", parent=root, bevel=0.01)
        box(f"RailHead{side}", (0, y, 0.32), (4.0, 0.11, 0.03), "steel_light", parent=root, bevel=0.0)
    return root


def build_buffer_stop():
    """Buffer stop at the end of the siding: red-white beam on a steel frame."""
    kit.seed(2302)
    root = kit.root("BufferStop")
    for side, y in (("L", -0.72), ("R", 0.72)):
        box(f"Post{side}", (0, y, 0.45), (0.18, 0.16, 0.8), "steel", parent=root, bevel=0.02)
        box(f"Strut{side}", (0.4, y, 0.4), (1.0, 0.12, 0.12), "steel", parent=root, bevel=0.02, rotation=(0, 40, 0))
        cylinder(f"Buffer{side}", (-0.18, y, 0.85), 0.14, 0.2, "ink", vertices=12, rotation=(0, 90, 0), parent=root)
    box("Beam", (0, 0, 0.85), (0.22, 2.0, 0.3), "cream", parent=root, bevel=0.03)
    for index in range(4):
        box(f"Stripe{index}", (-0.115, -0.75 + index * 0.5, 0.85), (0.01, 0.24, 0.3), "red", parent=root, bevel=0.0)
    cylinder("Lamp", (0, 0, 1.15), 0.09, 0.12, "red", vertices=10, parent=root)
    return root


def build_freight_wagon():
    """Open freight wagon 9 m along X: rusty brown sides with ribs, two bogies,
    a white plank with the yard's name painted on later in the game."""
    kit.seed(2303)
    root = kit.root("FreightWagon")
    box("Floor", (0, 0, 0.95), (8.6, 2.6, 0.16), "ink", parent=root, bevel=0.03)
    for side, y in (("L", -1.28), ("R", 1.28)):
        box(f"Side{side}", (0, y, 1.65), (8.6, 0.08, 1.25), "rust", parent=root, bevel=0.03, jitter=0.006)
        for index in range(9):
            box(f"Rib{side}{index}", (-4.0 + index * 1.0, y * 1.03, 1.65), (0.1, 0.06, 1.25), "wood_dark",
                parent=root, bevel=0.01)
        box(f"Rim{side}", (0, y, 2.3), (8.7, 0.12, 0.08), "steel", parent=root, bevel=0.01)
    patch("SidePatch", (1.6, -1.33, 1.5), (0.7, 0.45), "rust_light", parent=root, rotation=(90, 0, 0), rivets=6)
    box("Plank", (-1.8, -1.34, 1.9), (2.2, 0.03, 0.34), "cream", parent=root, bevel=0.01)
    box("PlankInk", (-1.8, -1.355, 1.9), (1.7, 0.01, 0.08), "ink", parent=root, bevel=0.0)
    for side, x in (("F", -4.3), ("B", 4.3)):
        box(f"End{side}", (x, 0, 1.65), (0.08, 2.6, 1.25), "rust", parent=root, bevel=0.03)
        for bside, y in (("L", -0.8), ("R", 0.8)):
            cylinder(f"Buffer{side}{bside}", (x * 1.04, y, 0.95), 0.12, 0.35, "ink", vertices=12,
                     rotation=(0, 90, 0), parent=root)
    # Bogies.
    for index, x in enumerate((-2.9, 2.9)):
        box(f"Bogie{index}", (x, 0, 0.58), (2.0, 1.8, 0.24), "ink", parent=root, bevel=0.03)
        for wheel, dx in enumerate((-0.6, 0.6)):
            for side, y in (("L", -0.72), ("R", 0.72)):
                cylinder(f"Wheel{index}{wheel}{side}", (x + dx, y, 0.42), 0.4, 0.12, "steel", vertices=16,
                         rotation=(90, 0, 0), parent=root)
    # Some scrap peeking over the edge.
    box("LoadA", (-2.5, 0.2, 2.15), (1.4, 1.2, 0.5), "steel_light", parent=root, bevel=0.06, rotation=(0, 6, 12))
    box("LoadB", (2.2, -0.3, 2.1), (1.0, 0.9, 0.4), "copper", parent=root, bevel=0.05, rotation=(4, 0, -20))
    cylinder("LoadPipe", (0.3, 0.4, 2.2), 0.12, 2.4, "rust_light", vertices=10, rotation=(0, 90, 18), parent=root)
    return root


def build_rail_ramp():
    """Concrete loading ramp 5 x 2.6 m inside the fence: a low platform with a
    steel edge, a sign post and room for twelve bales."""
    kit.seed(2304)
    root = kit.root("RailRamp")
    box("Platform", (0, 0, 0.18), (5.0, 2.6, 0.36), "concrete", parent=root, bevel=0.04, jitter=0.008)
    box("Edge", (0, 1.28, 0.37), (5.0, 0.1, 0.04), "mustard", parent=root, bevel=0.0)
    box("Slope", (-2.95, 0, 0.1), (0.9, 2.4, 0.08), "concrete", parent=root, bevel=0.02, rotation=(0, -12, 0))
    for index in range(6):
        rivet(f"Bolt{index}", (-2.2 + index * 0.88, 1.24, 0.37), (0, 0, 0), "steel", parent=root, size=0.04)
    box("SignPost", (2.3, -1.15, 0.95), (0.1, 0.1, 1.5), "wood_dark", parent=root, bevel=0.01)
    box("Sign", (2.3, -1.2, 1.6), (0.9, 0.05, 0.45), "cream", parent=root, bevel=0.01)
    box("SignStripe", (2.3, -1.23, 1.45), (0.9, 0.02, 0.08), "red", parent=root, bevel=0.0)
    sphere("SignLamp", (2.3, -1.15, 1.9), 0.07, "mustard", parent=root)
    return root


ASSETS = {
    "rail_track": (build_rail_track, {"focus": (0, 0, 0.2), "ortho_scale": 4.8}),
    "buffer_stop": (build_buffer_stop, {"focus": (0, 0, 0.6), "ortho_scale": 2.8}),
    "freight_wagon": (build_freight_wagon, {"focus": (0, 0, 1.3), "ortho_scale": 10.0}),
    "rail_ramp": (build_rail_ramp, {"focus": (0, 0, 0.5), "ortho_scale": 6.0}),
}
