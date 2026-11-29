"""Scrap intake (docs/scrap-intake.md): a platform scale with a big dial and a
small desk with cash box and ledger; separately the goods a seller puts on the
scale. Footprint about 2 x 2 m, front at -Y (Godot +Z), platform at the front.
"""
import kit
from kit import box, cylinder, patch, rivet, sphere, torus, wonk


def build_scrap_intake():
    kit.seed(401)
    root = kit.root("ScrapIntake")
    # Platform scale.
    box("PlatformBase", (0.0, -0.2, 0.06), (1.5, 1.15, 0.12), "steel", parent=root, bevel=0.03)
    plate = box("Plate", (0.0, -0.2, 0.135), (1.4, 1.05, 0.04), "steel_light", parent=root, bevel=0.015)
    wonk(plate, 0.4)
    for index, x in enumerate((-0.45, 0.0, 0.45)):
        box(f"Tread{index}", (x, -0.2, 0.158), (0.06, 0.95, 0.008), "steel", parent=root, bevel=0.0)
    patch("PlatePatch", (0.42, -0.5, 0.16), (0.32, 0.22), "rust_light", parent=root, rivets=4)
    # Dial post behind the platform.
    box("Post", (0.55, 0.55, 0.75), (0.12, 0.12, 1.5), "teal", parent=root, bevel=0.02)
    box("PostFoot", (0.55, 0.55, 0.05), (0.3, 0.3, 0.1), "steel", parent=root, bevel=0.02)
    cylinder("DialCase", (0.55, 0.47, 1.45), 0.3, 0.12, "teal", vertices=24, rotation=(90, 0, 0), parent=root)
    cylinder("DialFace", (0.55, 0.405, 1.45), 0.26, 0.02, "cream", vertices=24, rotation=(90, 0, 0), parent=root,
             bevel=0.0)
    for index in range(8):
        angle = -110 + index * 31
        box(f"Tick{index}", (0.55, 0.392, 1.45), (0.012, 0.004, 0.05), "ink", parent=root, bevel=0.0,
            rotation=(0, angle, 0))
    needle = box("Needle", (0.55, 0.388, 1.45), (0.018, 0.006, 0.22), "red", parent=root, bevel=0.0,
                 rotation=(0, 35, 0))
    needle.location.x += 0.06
    needle.location.z += 0.08
    sphere("Hub", (0.55, 0.385, 1.45), 0.03, "brass", parent=root)
    torus("Bezel", (0.55, 0.4, 1.45), 0.27, 0.025, "brass", rotation=(90, 0, 0), parent=root, segments=24)
    # Desk with cash box and ledger.
    box("DeskTop", (-0.5, 0.55, 0.82), (0.8, 0.55, 0.06), "wood_light", parent=root, bevel=0.02)
    for side, x in (("L", -0.85), ("R", -0.15)):
        for depth, y in (("F", 0.33), ("B", 0.77)):
            box(f"Leg{side}{depth}", (x, y, 0.4), (0.06, 0.06, 0.8), "wood_dark", parent=root, bevel=0.01)
    box("CashBox", (-0.68, 0.6, 0.92), (0.3, 0.22, 0.14), "red", parent=root, bevel=0.02)
    box("CashLid", (-0.68, 0.6, 1.0), (0.31, 0.23, 0.03), "red", parent=root, bevel=0.01)
    box("CashHandle", (-0.68, 0.6, 1.03), (0.12, 0.03, 0.02), "steel_light", parent=root, bevel=0.005)
    box("Ledger", (-0.32, 0.5, 0.86), (0.3, 0.22, 0.03), "plum", parent=root, bevel=0.005, rotation=(0, 0, 12))
    box("LedgerPage", (-0.32, 0.5, 0.878), (0.27, 0.2, 0.006), "paper", parent=root, bevel=0.0, rotation=(0, 0, 12))
    cylinder("Pen", (-0.2, 0.42, 0.885), 0.01, 0.16, "ink", vertices=6, rotation=(0, 90, 30), parent=root)
    box("PriceBoard", (-0.5, 0.82, 1.25), (0.7, 0.04, 0.5), "ink", parent=root, bevel=0.01)
    for line in range(3):
        box(f"Chalk{line}", (-0.5, 0.795, 1.38 - line * 0.12), (0.5 - line * 0.08, 0.004, 0.025), "cream",
            parent=root, bevel=0.0)
    for side, x in (("L", -0.82), ("R", -0.18)):
        box(f"BoardPost{side}", (x, 0.84, 1.2), (0.04, 0.04, 0.8), "wood_dark", parent=root, bevel=0.005)
    return root


def build_intake_goods():
    kit.seed(411)
    root = kit.root("IntakeGoods")
    box("Crate", (-0.3, -0.15, 0.32), (0.45, 0.4, 0.34), "wood", parent=root, bevel=0.02, rotation=(0, 0, 8))
    for index, z in enumerate((0.24, 0.4)):
        box(f"CrateSlat{index}", (-0.3, -0.36, z), (0.46, 0.02, 0.05), "wood_dark", parent=root, bevel=0.005,
            rotation=(0, 0, 8))
    sack = sphere("Sack", (0.3, -0.1, 0.33), 0.24, "sand", parent=root, scale=(1.0, 0.85, 0.85))
    sack.rotation_euler.z = 0.3
    torus("SackTie", (0.3, -0.1, 0.52), 0.06, 0.015, "rust_light", parent=root)
    for index, (x, angle) in enumerate(((0.05, 20), (0.15, -15))):
        cylinder(f"Pipe{index}", (x, -0.45, 0.2), 0.035, 0.7, "copper", vertices=8, rotation=(90, 0, angle),
                 parent=root)
    cylinder("Can", (-0.05, 0.2, 0.22), 0.06, 0.13, "steel_light", vertices=10, parent=root)
    rivet("Bolt", (0.45, -0.4, 0.17), (0, 0, 0), "rust", parent=root, size=0.04)
    return root


ASSETS = {
    "scrap_intake": (build_scrap_intake, {"focus": (0, 0, 0.7), "ortho_scale": 2.8}),
    "intake_goods": (build_intake_goods, {"focus": (0, 0, 0.3), "ortho_scale": 1.6}),
}
