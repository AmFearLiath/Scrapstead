"""Business level 4 (docs/freight-truck.md): Mira the truck driver (same
pivoted groups as the other workers, so PlayerAnimator can move her), the
company truck, the loading dock and the yard sign of level 4.
Everything faces -Y (Godot +Z).
"""
import kit
from kit import box, cylinder, group, patch, rivet, sphere, torus


def build_mira():
    kit.seed(191)
    root = kit.root("MiraModel")
    hip_z = 0.6
    for side, x in (("L", -0.12), ("R", 0.12)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Boot{side}", (0, -0.04, 0.07 - hip_z), (0.17, 0.3, 0.14), "ink", parent=leg, bevel=0.04)
        box(f"Toecap{side}", (0, -0.17, 0.07 - hip_z), (0.16, 0.05, 0.1), "steel", parent=leg, bevel=0.02)
        box(f"Shin{side}", (0, 0.0, 0.36 - hip_z), (0.15, 0.16, 0.5), "steel", parent=leg, bevel=0.04)
        if side == "L":
            patch("KneePatch", (0, -0.085, 0.38 - hip_z), (0.1, 0.08), "ink", parent=leg, rivets=0)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    # Cream shirt under plum overalls, oil on the knees.
    box("Shirt", (0, 0.01, 0.88 - hip_z), (0.48, 0.31, 0.54), "teal", parent=torso, bevel=0.12)
    box("Bib", (0, -0.13, 0.86 - hip_z), (0.46, 0.06, 0.06), "mustard", parent=torso, bevel=0.04)
    box("BibPocket", (0.1, -0.165, 0.98 - hip_z), (0.12, 0.02, 0.1), "teal", parent=torso, bevel=0.02)
    box("Rag", (-0.11, -0.17, 0.98 - hip_z), (0.08, 0.02, 0.1), "cream", parent=torso, bevel=0.01)
    for side, x in (("L", -0.13), ("R", 0.13)):
        box(f"Strap{side}", (x, -0.06, 1.05 - hip_z), (0.06, 0.24, 0.04), "mustard", parent=torso, bevel=0.01,
            rotation=(-60, 0, 0))
        cylinder(f"Button{side}", (x, -0.165, 1.02 - hip_z), 0.022, 0.015, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
    box("Belt", (0, 0, 0.64 - hip_z), (0.48, 0.32, 0.07), "wood_dark", parent=torso, bevel=0.02)
    box("Holster", (0.22, -0.08, 0.58 - hip_z), (0.08, 0.06, 0.1), "ink", parent=torso, bevel=0.015)
    box("Wrench", (0.22, -0.12, 0.62 - hip_z), (0.06, 0.02, 0.04), "brass", parent=torso, bevel=0.005)
    shoulder_z = 1.08 - hip_z
    for side, x, angle in (("L", -0.29, 8), ("R", 0.29, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        box(f"Sleeve{side}", (0, 0.0, -0.13), (0.14, 0.15, 0.26), "teal", parent=arm, bevel=0.05)
        box(f"Roll{side}", (0, 0.0, -0.27), (0.15, 0.16, 0.05), "teal", parent=arm, bevel=0.02)
        box(f"Forearm{side}", (0, 0.0, -0.37), (0.1, 0.11, 0.18), "skin", parent=arm, bevel=0.04)
        sphere(f"Glove{side}", (0, -0.02, -0.5), 0.08, "skin", parent=arm, scale=(1, 1, 1.1))
    neck_z = 1.16 - hip_z
    head = group("Head", location=(0, 0, neck_z), parent=torso)
    hz = -1.16
    sphere("Skull", (0, -0.01, 1.36 + hz), 0.2, "skin", segments=14, rings=8, parent=head, scale=(1.0, 0.95, 1.02))
    sphere("Nose", (0, -0.2, 1.33 + hz), 0.04, "skin", parent=head, scale=(1, 1, 1.2))
    for side, x in (("L", -0.07), ("R", 0.07)):
        sphere(f"Eye{side}", (x, -0.18, 1.4 + hz), 0.022, "ink", parent=head)
        box(f"Brow{side}", (x, -0.19, 1.44 + hz), (0.07, 0.02, 0.016), "ink", parent=head, bevel=0.006,
            rotation=(0, -6 if side == "L" else 6, 0))
        box(f"Laugh{side}", (x * 1.5, -0.17, 1.36 + hz), (0.03, 0.01, 0.008), "rust_light", parent=head, bevel=0.0,
            rotation=(0, 30 if side == "L" else -30, 0))
    box("Smile", (0, -0.195, 1.28 + hz), (0.08, 0.02, 0.016), "ink", parent=head, bevel=0.006)
    sphere("EarL", (-0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    sphere("EarR", (0.2, 0, 1.36 + hz), 0.042, "skin", parent=head)
    # Short dark hair under a mustard cap, a full beard, a pencil behind the ear.
    sphere("Hair", (0, 0.03, 1.42 + hz), 0.208, "ink", segments=14, rings=8, parent=head,
           scale=(1.04, 1.04, 0.7))
    cylinder("Cap", (0, 0.02, 1.53 + hz), 0.215, 0.14, "red", vertices=16, parent=head)
    sphere("CapTop", (0, 0.02, 1.6 + hz), 0.215, "red", parent=head, scale=(1, 1, 0.35))
    box("CapPeak", (0, 0.22, 1.47 + hz), (0.28, 0.16, 0.025), "red", parent=head, bevel=0.01,
        rotation=(8, 0, 0))
    sphere("Ponytail", (0, 0.24, 1.32 + hz), 0.07, "ink", parent=head, scale=(1, 1, 1.8))
    box("Shades", (0, -0.12, 1.6 + hz), (0.2, 0.05, 0.035), "window", parent=head, bevel=0.01,
        rotation=(-20, 0, 0))
    # A steel tote on a back frame instead of Juri's crate.
    basket = group("Basket", location=(0, 0.24, 0.92 - hip_z), parent=torso)
    for side, x in (("L", -0.18), ("R", 0.18)):
        box(f"Frame{side}", (x, 0.0, 0.0), (0.04, 0.04, 0.56), "steel", parent=basket, bevel=0.01)
    box("ToteBody", (0, 0.04, -0.03), (0.4, 0.25, 0.32), "teal", parent=basket, bevel=0.03)
    box("ToteRim", (0, 0.04, 0.14), (0.42, 0.27, 0.03), "steel_light", parent=basket, bevel=0.01)
    box("ToteLabel", (0, 0.17, -0.04), (0.16, 0.005, 0.07), "cream", parent=basket, bevel=0.0)
    fill = group("BasketFill", location=(0, 0.04, -0.12), parent=basket)
    box("FillCore", (0, 0, 0.2), (0.34, 0.2, 0.38), "steel", parent=fill, bevel=0.04)
    cylinder("FillPipe", (0.07, 0.02, 0.44), 0.03, 0.32, "copper", vertices=8, parent=fill, rotation=(12, -20, 0))
    torus("FillWire", (-0.06, 0.0, 0.42), 0.07, 0.016, "rust_light", parent=fill, rotation=(70, 0, 0))
    return root


# --- Company truck --------------------------------------------------------------

def build_company_truck():
    """Flatbed truck 6.2 x 2.2 m: teal cab-over at the front (-Y), steel bed
    at 1 m height for up to 12 bales, mustard stripe, a crane-less tailboard.
    The game puts the bale models on the bed (group "Bed" is added there)."""
    kit.seed(1901)
    root = kit.root("CompanyTruck")
    box("Chassis", (0, 0.1, 0.55), (1.7, 5.9, 0.3), "ink", parent=root, bevel=0.03)
    # Cab.
    box("Cab", (0, -2.35, 1.45), (2.15, 1.45, 1.7), "teal", parent=root, bevel=0.12, jitter=0.005)
    box("CabRoof", (0, -2.3, 2.36), (2.0, 1.3, 0.14), "teal", parent=root, bevel=0.06)
    box("Windscreen", (0, -3.07, 1.75), (1.9, 0.05, 0.75), "window", parent=root, bevel=0.03)
    for side, x in (("L", -1.08), ("R", 1.08)):
        box(f"SideWindow{side}", (x, -2.55, 1.8), (0.04, 0.75, 0.6), "window", parent=root, bevel=0.02)
        box(f"Mirror{side}", (x * 1.12, -2.95, 1.75), (0.06, 0.12, 0.3), "ink", parent=root, bevel=0.02)
        box(f"Step{side}", (x * 0.95, -2.75, 0.45), (0.2, 0.45, 0.06), "steel_light", parent=root, bevel=0.01)
        box(f"Stripe{side}", (x * 1.005, -2.35, 1.15), (0.02, 1.45, 0.16), "mustard", parent=root, bevel=0.0)
    box("Grille", (0, -3.09, 1.0), (1.6, 0.04, 0.45), "steel", parent=root, bevel=0.02)
    for index in range(4):
        box(f"GrilleBar{index}", (0, -3.12, 0.86 + index * 0.1), (1.5, 0.02, 0.03), "steel_light", parent=root,
            bevel=0.0)
    box("Bumper", (0, -3.12, 0.6), (2.15, 0.12, 0.22), "steel_light", parent=root, bevel=0.03)
    for side, x in (("L", -0.82), ("R", 0.82)):
        cylinder(f"Lamp{side}", (x, -3.12, 1.0), 0.11, 0.05, "cream", vertices=14, rotation=(90, 0, 0), parent=root)
    box("RoofSign", (0, -2.9, 2.55), (1.2, 0.12, 0.25), "mustard", parent=root, bevel=0.02)
    cylinder("Exhaust", (0.98, -1.55, 1.9), 0.06, 1.2, "steel", vertices=10, parent=root)
    # Bed.
    box("Bed", (0, 0.85, 0.95), (2.2, 4.3, 0.12), "wood", parent=root, bevel=0.02, jitter=0.004)
    for index in range(5):
        box(f"BedPlank{index}", (-0.88 + index * 0.44, 0.85, 1.02), (0.02, 4.3, 0.02), "wood_dark", parent=root,
            bevel=0.0)
    for side, x in (("L", -1.08), ("R", 1.08)):
        box(f"Rail{side}", (x, 0.85, 1.17), (0.06, 4.3, 0.32), "steel", parent=root, bevel=0.02)
        box(f"RailStripe{side}", (x * 1.01, 0.85, 1.17), (0.02, 4.3, 0.06), "mustard", parent=root, bevel=0.0)
    box("Headboard", (0, -1.3, 1.6), (2.2, 0.1, 1.2), "steel", parent=root, bevel=0.03)
    box("Tailboard", (0, 3.0, 1.17), (2.2, 0.06, 0.32), "steel", parent=root, bevel=0.02)
    patch("TailPatch", (0.5, 3.04, 1.17), (0.3, 0.22), "rust_light", parent=root, rotation=(90, 0, 0), rivets=4)
    for side, x in (("L", -0.82), ("R", 0.82)):
        box(f"TailLight{side}", (x, 3.04, 0.75), (0.24, 0.04, 0.1), "red", parent=root, bevel=0.01)
    # Wheels: one axle under the cab, a double axle under the bed.
    for index, y in enumerate((-2.25, 1.45, 2.35)):
        for side, x in (("L", -0.98), ("R", 0.98)):
            cylinder(f"Tyre{index}{side}", (x, y, 0.45), 0.45, 0.34, "tyre", vertices=18, rotation=(0, 90, 0),
                     parent=root)
            cylinder(f"Hub{index}{side}", (x * 1.1, y, 0.45), 0.2, 0.06, "steel_light", vertices=12,
                     rotation=(0, 90, 0), parent=root)
        box(f"Mudguard{index}", (0, y, 0.98), (2.1, 0.75, 0.05), "ink", parent=root, bevel=0.02)
    box("FuelTank", (-0.9, -0.6, 0.6), (0.3, 0.8, 0.35), "steel_light", parent=root, bevel=0.06)
    return root


# --- Loading dock ---------------------------------------------------------------

def build_loading_dock():
    """Loading dock 5 x 7 m (Godot x / z), faces -Y: a concrete ramp 0.6 m high
    on the left (x -2.5..-0.5) where the bales wait, the truck bay with wheel
    guides on the right, rubber bumpers at the back, a departure board."""
    kit.seed(1911)
    root = kit.root("LoadingDock")
    # Ramp platform (Godot x -2.5..-0.5, z -3.5..3.0 -> Blender y 3.5..-3.0).
    box("Ramp", (-1.5, 0.25, 0.3), (2.0, 6.5, 0.6), "concrete", parent=root, bevel=0.04, jitter=0.01)
    box("RampEdge", (-0.52, 0.25, 0.61), (0.06, 6.5, 0.03), "mustard", parent=root, bevel=0.0)
    box("RampFront", (-1.5, -3.02, 0.61), (2.0, 0.06, 0.03), "mustard", parent=root, bevel=0.0)
    for index in range(6):
        box(f"Bumper{index}", (-0.45, 2.8 - index * 1.2, 0.35), (0.12, 0.3, 0.35), "rubber", parent=root,
            bevel=0.03)
    box("Stair1", (-2.15, -3.2, 0.1), (0.6, 0.4, 0.2), "concrete", parent=root, bevel=0.02)
    box("Stair2", (-2.15, -2.95, 0.3), (0.6, 0.3, 0.2), "concrete", parent=root, bevel=0.02)
    # Railing at the back and the outer side.
    for index, y in enumerate((3.4, 1.4, -0.6, -2.6)):
        cylinder(f"Post{index}", (-2.45, y, 1.05), 0.035, 0.9, "mustard", vertices=8, parent=root)
    cylinder("RailTop", (-2.45, 0.4, 1.48), 0.03, 6.0, "mustard", vertices=8, rotation=(90, 0, 0), parent=root)
    # Truck bay: slab with wheel guides and markings.
    box("Bay", (1.1, 0.0, 0.03), (2.8, 7.0, 0.06), "concrete", parent=root, bevel=0.02)
    for side, x in (("L", 0.0), ("R", 2.2)):
        box(f"Guide{side}", (x, 1.6, 0.1), (0.12, 2.8, 0.14), "concrete", parent=root, bevel=0.03)
        box(f"GuidePaint{side}", (x, 1.6, 0.175), (0.13, 2.8, 0.01), "mustard", parent=root, bevel=0.0)
    for index in range(4):
        box(f"Chevron{index}", (0.55 + index * 0.37, -3.3, 0.065), (0.18, 0.5, 0.01),
            "mustard" if index % 2 == 0 else "ink", parent=root, bevel=0.0, rotation=(0, 0, 35))
    box("StopBlock", (1.1, 3.35, 0.15), (1.6, 0.2, 0.2), "rubber", parent=root, bevel=0.03)
    for index, (x, y, radius) in enumerate(((1.3, 0.8, 0.4), (0.8, -1.4, 0.25))):
        cylinder(f"Oil{index}", (x, y, 0.062), radius, 0.006, "ink", vertices=16, parent=root, bevel=0.0)
    # Departure board on a post at the front of the ramp.
    cylinder("BoardPost", (-2.3, -3.3, 0.75), 0.04, 1.5, "steel", vertices=8, parent=root)
    box("Board", (-2.3, -3.35, 1.45), (0.7, 0.05, 0.5), "ink", parent=root, bevel=0.02)
    box("BoardFrame", (-2.3, -3.33, 1.45), (0.76, 0.04, 0.56), "mustard", parent=root, bevel=0.02)
    # A pallet jack resting on the ramp.
    box("JackFork", (-1.0, -2.2, 0.66), (0.5, 0.9, 0.06), "red", parent=root, bevel=0.01)
    cylinder("JackHandle", (-1.0, -2.75, 0.95), 0.025, 0.6, "ink", vertices=8, rotation=(30, 0, 0), parent=root)
    return root


def build_loading_dock_preview():
    """Catalog picture: the dock with the truck in its bay."""
    root = build_loading_dock()
    truck = build_company_truck()
    truck.location = (1.1, 0.2, 0.0)
    truck.parent = root
    return root


# --- Yard sign, level 4 ---------------------------------------------------------

def build_yard_sign_4():
    """Level 4: a wide steel gantry sign on two lattice posts, lamps and a
    little truck emblem."""
    import props_signs
    board_z = props_signs.BOARD_Z
    kit.seed(341)
    root = kit.root("YardSign4")
    for side, x in (("L", -1.75), ("R", 1.75)):
        box(f"Post{side}", (x, 0.06, 1.3), (0.2, 0.2, 2.6), "teal", parent=root, bevel=0.03)
        for index in range(5):
            box(f"Brace{side}{index}", (x, -0.05, 0.3 + index * 0.45), (0.22, 0.03, 0.04), "steel_light",
                parent=root, bevel=0.0, rotation=(0, 35 if index % 2 else -35, 0))
        box(f"Foot{side}", (x, 0.06, 0.07), (0.45, 0.45, 0.14), "concrete", parent=root, bevel=0.03)
    box("Frame", (0, 0.02, board_z), (3.5, 0.12, 1.05), "teal", parent=root, bevel=0.04)
    box("Border", (0, 0.0, board_z), (3.36, 0.12, 0.93), "mustard", parent=root, bevel=0.02)
    box("Board", (0, -0.01, board_z), (3.22, 0.12, 0.81), "ink", parent=root, bevel=0.01)
    box("TopBeam", (0, 0.02, board_z + 0.68), (3.7, 0.16, 0.16), "steel", parent=root, bevel=0.03)
    for side, x in (("L", -1.2), ("R", 0.0), ("M", 1.2)):
        box(f"LampArm{side}", (x, -0.25, board_z + 0.68), (0.05, 0.5, 0.05), "steel", parent=root, bevel=0.01)
        cylinder(f"LampShade{side}", (x, -0.48, board_z + 0.64), 0.12, 0.12, "steel", vertices=12, parent=root)
        sphere(f"LampBulb{side}", (x, -0.48, board_z + 0.56), 0.06, "cream", parent=root)
    # Truck emblem on top.
    box("EmblemCab", (-0.25, 0.02, board_z + 0.92), (0.28, 0.08, 0.26), "mustard", parent=root, bevel=0.03)
    box("EmblemBed", (0.12, 0.02, board_z + 0.86), (0.5, 0.08, 0.14), "mustard", parent=root, bevel=0.02)
    for x in (-0.25, 0.25):
        cylinder(f"EmblemWheel{x}", (x, -0.03, board_z + 0.78), 0.06, 0.04, "ink", vertices=10,
                 rotation=(90, 0, 0), parent=root)
    return root


ASSETS = {
    "mira_model": (build_mira, {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "company_truck": (build_company_truck, {"focus": (0, 0, 1.2), "ortho_scale": 7.5}),
    "loading_dock": (build_loading_dock, {"focus": (0, 0, 0.4), "ortho_scale": 8.0}),
    "loading_dock_preview": (build_loading_dock_preview, {"focus": (0, 0, 0.8), "ortho_scale": 8.5}),
    "yard_sign_4": (build_yard_sign_4, {"focus": (0, 0, 1.5), "ortho_scale": 4.4}),
}
