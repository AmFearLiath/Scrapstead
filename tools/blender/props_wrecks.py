"""Car wrecks (docs/car-wrecks.md): the wreck on its bay with removable wheels,
the concrete wreck bay, the car press and the new parts (aluminium rim, car
battery, aluminium bale, car bale). Machines face -Y (Godot +Z).

The wreck comes from the CC0 city cars (tools/blender/sources/quaternius,
LICENSE.md) like the scrap cars; its wheels stay separate groups
(WheelFL, WheelFR, WheelsBack) so the game can hide them as the rims come off.
"""
import math

import kit
from kit import box, cylinder, patch, rivet, sphere, torus, wonk


def _r(a, b):
    return kit._rng.uniform(a, b)


def build_wreck_car(source, body_colour, seed):
    import props_scrapcars as cars
    kit.seed(seed)
    root = kit.root("WreckCar")
    meshes = cars._import(source)
    body = next(o for o in meshes if "Wheel" not in o.name)
    wheels = cars._wheels(meshes)
    for obj in [body] + list(wheels.values()):
        cars._restyle(obj, body_colour)
    cars._dent(body, 0.18, seed)
    body_group = kit.group("Body", parent=root)
    body.parent = body_group
    names = {"FrontLeftWheel": "WheelFL", "FrontRightWheel": "WheelFR", "BackWheels": "WheelsBack"}
    for key, obj in wheels.items():
        wheel_group = kit.group(names[key], parent=root)
        obj.parent = wheel_group
    width = body.dimensions.x
    patch("Patch", (-width * 0.5 - 0.01, _r(-0.5, 0.3), 0.55), (0.4, 0.28), "rust_light", parent=body_group,
          rotation=(90, 0, 90), rivets=4)
    return root


def build_wreck_bay():
    """Concrete slab 3 x 5.5 m with wheel stops, oil stains and yellow corner
    marks; the strip at the front is where the parts are laid down."""
    kit.seed(1701)
    root = kit.root("WreckBay")
    box("Slab", (0, 0, 0.04), (2.9, 5.4, 0.08), "concrete", parent=root, bevel=0.03, jitter=0.01)
    for index, (x, y) in enumerate(((-1.38, 2.63), (1.38, 2.63), (-1.38, -2.63), (1.38, -2.63))):
        box(f"MarkA{index}", (x, y - math.copysign(0.19, y), 0.085), (0.12, 0.5, 0.01), "mustard", parent=root,
            bevel=0.0)
        box(f"MarkB{index}", (x - math.copysign(0.19, x), y, 0.085), (0.5, 0.12, 0.01), "mustard", parent=root,
            bevel=0.0)
    for index, x in enumerate((-0.72, 0.72)):
        box(f"WheelStop{index}", (x, 2.3, 0.14), (0.7, 0.18, 0.14), "concrete", parent=root, bevel=0.03)
        box(f"WheelStopPaint{index}", (x, 2.3, 0.215), (0.7, 0.19, 0.01), "mustard", parent=root, bevel=0.0)
    for index, (x, y, radius) in enumerate(((0.3, 0.6, 0.45), (-0.4, -0.5, 0.3), (0.5, -1.2, 0.22),
                                            (-0.2, 1.6, 0.35))):
        cylinder(f"Oil{index}", (x, y, 0.082), radius, 0.006, "ink", vertices=18, parent=root, bevel=0.0)
    # Parts strip at the front: a rubber mat.
    box("PartsMat", (0, -2.35, 0.09), (2.4, 0.6, 0.02), "rubber", parent=root, bevel=0.005)
    box("PartsStripe", (0, -2.02, 0.09), (2.4, 0.05, 0.02), "mustard", parent=root, bevel=0.0)
    # A jack and a wrench lying at the side.
    box("Jack", (1.25, 0.9, 0.16), (0.2, 0.5, 0.14), "red", parent=root, bevel=0.02)
    cylinder("JackHandle", (1.25, 1.35, 0.2), 0.02, 0.5, "steel_light", vertices=8, rotation=(90, 0, 0),
             parent=root)
    box("Wrench", (1.2, -1.6, 0.1), (0.06, 0.4, 0.02), "steel_light", parent=root, bevel=0.005,
        rotation=(0, 0, 25))
    return root


def build_car_press():
    """Car press 4 x 6 m: a steel trough with two side rams that close in and
    a crushing lid hinged at the back beam (the game swings it open); the
    bale leaves on the tray at the front."""
    kit.seed(1711)
    root = kit.root("CarPress")
    box("Base", (0, 0.5, 0.15), (2.9, 4.9, 0.3), "steel", parent=root, bevel=0.04)
    box("Floor", (0, 0.6, 0.32), (2.2, 4.4, 0.04), "steel_light", parent=root, bevel=0.01)
    box("BackWall", (0, 2.85, 0.85), (2.6, 0.2, 1.1), "mustard", parent=root, bevel=0.04)
    patch("BackPatch", (0.6, 2.74, 0.9), (0.4, 0.3), "rust_light", parent=root, rotation=(90, 0, 0), rivets=4)
    for side, x in (("L", -1), ("R", 1)):
        wall = kit.group(f"Wall{side}", parent=root)
        box(f"Plate{side}", (x * 1.2, 0.6, 0.85), (0.16, 4.3, 1.0), "mustard", parent=wall, bevel=0.03)
        box(f"PlateStripe{side}", (x * 1.12, 0.6, 1.2), (0.02, 4.3, 0.1), "ink", parent=wall, bevel=0.0)
        for index, y in enumerate((-0.8, 0.6, 2.0)):
            cylinder(f"Ram{side}{index}", (x * 1.42, y, 0.85), 0.11, 0.4, "steel_light", vertices=12,
                     rotation=(0, 90, 0), parent=wall)
        # Ram housings on the outside.
        for index, y in enumerate((-0.8, 0.6, 2.0)):
            cylinder(f"Housing{side}{index}", (x * 1.62, y, 0.85), 0.17, 0.3, "steel", vertices=12,
                     rotation=(0, 90, 0), parent=root)
    # Lid on four posts.
    for index, (x, y) in enumerate(((-1.35, -1.55), (1.35, -1.55), (-1.35, 2.75), (1.35, 2.75))):
        box(f"Post{index}", (x, y, 1.3), (0.18, 0.18, 2.3), "steel", parent=root, bevel=0.02)
    box("Beam1", (0, 2.75, 2.5), (2.9, 0.22, 0.22), "steel", parent=root, bevel=0.02)
    lid = kit.group("Lid", parent=root)
    box("LidPlate", (0, 0.6, 2.05), (2.1, 4.1, 0.16), "teal", parent=lid, bevel=0.04)
    for index, y in enumerate((-0.6, 0.6, 1.8)):
        box(f"LidRib{index}", (0, y, 2.16), (2.1, 0.1, 0.08), "steel", parent=lid, bevel=0.01)
    for index, y in enumerate((-0.4, 1.6)):
        cylinder(f"LidRod{index}", (0, y, 2.4), 0.08, 0.5, "steel_light", vertices=10, parent=lid)
    # Hydraulic unit and control box on the right.
    box("PumpUnit", (1.75, 2.2, 0.45), (0.5, 0.9, 0.7), "plum", parent=root, bevel=0.04)
    cylinder("Tank", (1.75, 1.5, 0.45), 0.2, 0.5, "red", vertices=14, rotation=(90, 0, 0), parent=root)
    box("ControlBox", (1.65, -1.3, 0.95), (0.22, 0.3, 0.4), "steel", parent=root, bevel=0.02)
    sphere("ButtonGreen", (1.53, -1.38, 1.0), 0.035, "green", parent=root)
    sphere("ButtonRed", (1.53, -1.22, 1.0), 0.035, "red", parent=root)
    cylinder("ControlPost", (1.65, -1.3, 0.38), 0.04, 0.75, "steel", vertices=8, parent=root)
    # Output tray at the front.
    box("Tray", (0, -2.45, 0.07), (2.4, 0.9, 0.06), "wood", parent=root, bevel=0.015)
    for side, x in (("L", -1.18), ("R", 1.18)):
        box(f"TrayRim{side}", (x, -2.45, 0.14), (0.05, 0.9, 0.1), "wood_dark", parent=root, bevel=0.01)
    box("TrayLip", (0, -2.88, 0.14), (2.4, 0.05, 0.1), "wood_dark", parent=root, bevel=0.01)
    box("Chute", (0, -1.75, 0.25), (1.2, 0.5, 0.04), "steel_light", parent=root, bevel=0.01, rotation=(-20, 0, 0))
    # Warning stripes on the front posts.
    for index, x in enumerate((-1.35, 1.35)):
        for stripe in range(3):
            box(f"Warn{index}{stripe}", (x, -1.65, 0.4 + stripe * 0.3), (0.19, 0.02, 0.12),
                "mustard" if stripe % 2 == 0 else "ink", parent=root, bevel=0.0)
    for index, x in enumerate((-0.9, 0.9)):
        rivet(f"BackRivet{index}", (x, 2.74, 1.2), (90, 0, 0), "steel_light", parent=root)
    return root


def build_alu_rim():
    kit.seed(1721)
    root = kit.root("AluRim")
    cylinder("Barrel", (0, 0, 0.055), 0.2, 0.1, "steel_light", vertices=20, parent=root)
    torus("Lip", (0, 0, 0.11), 0.205, 0.022, "alu", parent=root, segments=20)
    cylinder("Well", (0, 0, 0.1), 0.18, 0.01, "steel", vertices=20, parent=root, bevel=0.0)
    cylinder("Hub", (0, 0, 0.12), 0.055, 0.03, "alu", vertices=12, parent=root)
    for index in range(5):
        angle = math.radians(index * 72)
        box(f"Spoke{index}", (math.cos(angle) * 0.11, math.sin(angle) * 0.11, 0.115), (0.15, 0.04, 0.02),
            "alu", parent=root, rotation=(0, 0, index * 72), bevel=0.005)
    for index in range(5):
        angle = math.radians(index * 72 + 36)
        sphere(f"Nut{index}", (math.cos(angle) * 0.035, math.sin(angle) * 0.035, 0.14), 0.01, "steel_light",
               parent=root)
    return root


def build_car_battery():
    kit.seed(1731)
    root = kit.root("CarBattery")
    body = box("Case", (0, 0, 0.11), (0.3, 0.18, 0.2), "ink", parent=root, bevel=0.015)
    wonk(body, 1.5)
    box("Lid", (0, 0, 0.215), (0.31, 0.19, 0.03), "steel", parent=root, bevel=0.008)
    box("Label", (0, -0.091, 0.11), (0.2, 0.005, 0.08), "mustard", parent=root, bevel=0.0)
    cylinder("PolePlus", (-0.1, 0, 0.245), 0.022, 0.04, "red", vertices=10, parent=root)
    cylinder("PoleMinus", (0.1, 0, 0.245), 0.022, 0.04, "steel_light", vertices=10, parent=root)
    box("Handle", (0, 0, 0.26), (0.18, 0.02, 0.02), "rubber", parent=root, bevel=0.005)
    return root


def build_bale_aluminium():
    import props_press
    return props_press._bale("BaleAluminium", 1741, "alu", ["alu", "alu", "steel_light", "alu", "steel", "alu"],
                             "steel")


def build_bale_car():
    """A whole car pressed into a block: crumpled paint of every colour, a
    squashed tyre and a bit of bumper; bigger than the material bales."""
    import props_press
    root = props_press._bale("BaleCar", 1751, "rust",
                             ["wreck_teal", "steel", "wreck_orange", "rust", "window", "wreck_mustard", "steel_light",
                              "wreck_red", "tyre"], "steel_light")
    torus("Tyre", (0.2, -0.17, 0.2), 0.08, 0.03, "tyre", rotation=(90, 0, 0), parent=root)
    box("Bumper", (-0.05, -0.17, 0.08), (0.3, 0.03, 0.04), "steel_light", parent=root, bevel=0.005)
    root.scale = (1.5, 1.5, 1.45)
    return root


def build_wreck_bay_preview():
    """Catalog picture only: the bay with a wreck on it."""
    root = build_wreck_bay()
    car = build_wreck_car("car_sedan.glb", "wreck_teal", 1761)
    car.location = (0.05, 0.3, 0.08)
    car.parent = root
    return root


def build_shredder():
    """Shredder (docs/shredder.md), 4 x 4 m: a big hopper on a steel frame, the
    rotor housing below with a viewing slot (group Rotor spins), a chute down to
    the tray at the front, motor and control box on the right."""
    kit.seed(1791)
    root = kit.root("Shredder")
    box("Base", (0, 0.2, 0.15), (3.0, 2.6, 0.3), "steel", parent=root, bevel=0.04)
    for side, x in (("L", -1.2), ("R", 1.2)):
        for depth, y in (("F", -0.6), ("B", 1.1)):
            box(f"Leg{side}{depth}", (x, y, 0.9), (0.2, 0.2, 1.3), "steel", parent=root, bevel=0.02)
    box("Housing", (0, 0.3, 1.0), (2.2, 1.6, 0.9), "mustard", parent=root, bevel=0.06)
    box("Slot", (0, -0.52, 1.0), (1.5, 0.02, 0.32), "ink", parent=root, bevel=0.0)
    rotor = kit.group("Rotor", (0, -0.62, 1.0), parent=root)
    cylinder("Shaft", (0, 0, 0), 0.06, 1.3, "steel_light", vertices=10, rotation=(0, 90, 0), parent=rotor)
    for index in range(5):
        box(f"Tooth{index}", (-0.5 + index * 0.25, 0, 0.09), (0.06, 0.04, 0.1), "steel_light", parent=rotor,
            bevel=0.005, rotation=(index * 40, 0, 0))
    # Hopper on top.
    box("HopperFloor", (0, 0.4, 1.55), (2.0, 1.4, 0.06), "steel", parent=root, bevel=0.01)
    for side, x, angle in (("L", -1.15, -20), ("R", 1.15, 20)):
        box(f"HopperSide{side}", (x, 0.4, 1.95), (0.08, 1.6, 0.8), "teal", parent=root, bevel=0.02,
            rotation=(0, angle, 0))
    box("HopperBack", (0, 1.25, 1.95), (2.4, 0.08, 0.8), "teal", parent=root, bevel=0.02, rotation=(-15, 0, 0))
    box("HopperFront", (0, -0.45, 1.85), (2.2, 0.08, 0.6), "teal", parent=root, bevel=0.02, rotation=(15, 0, 0))
    for index in range(5):
        box(f"Warn{index}", (-0.8 + index * 0.4, -0.5, 1.75), (0.18, 0.02, 0.1), "mustard" if index % 2 else "ink",
            parent=root, bevel=0.0, rotation=(15, 0, 0))
    # Chute and tray at the front.
    box("Chute", (0, -1.0, 0.45), (1.2, 0.8, 0.05), "steel_light", parent=root, bevel=0.01, rotation=(35, 0, 0))
    box("Tray", (0, -1.55, 0.08), (2.2, 0.8, 0.06), "steel", parent=root, bevel=0.015)
    for side, x in (("L", -1.08), ("R", 1.08)):
        box(f"TrayRim{side}", (x, -1.55, 0.15), (0.05, 0.8, 0.12), "steel_light", parent=root, bevel=0.01)
    box("TrayLip", (0, -1.93, 0.15), (2.2, 0.05, 0.12), "steel_light", parent=root, bevel=0.01)
    # Motor and controls on the right.
    cylinder("Motor", (1.55, 0.6, 0.75), 0.3, 0.6, "plum", vertices=16, rotation=(0, 90, 0), parent=root)
    box("Belt", (1.4, 0.45, 0.95), (0.08, 0.25, 0.5), "ink", parent=root, bevel=0.02)
    box("ControlBox", (1.5, -0.6, 0.9), (0.25, 0.35, 0.45), "steel_light", parent=root, bevel=0.02)
    sphere("Stop", (1.37, -0.65, 1.0), 0.05, "red", parent=root)
    sphere("Go", (1.37, -0.5, 1.0), 0.035, "green", parent=root)
    patch("HousingPatch", (-0.7, -0.51, 1.25), (0.3, 0.2), "rust_light", parent=root, rotation=(90, 0, 0), rivets=4)
    return root


def build_shredded_steel():
    """A handful of shredder scrap: twisted bright steel chips."""
    kit.seed(1801)
    root = kit.root("ShreddedSteel")
    for index in range(9):
        angle = index * 40
        box(f"Chip{index}", (math.cos(math.radians(angle)) * 0.06 * (index % 3), math.sin(math.radians(angle)) * 0.06
            * (index % 3), 0.02 + (index % 3) * 0.025), (0.09, 0.05, 0.02),
            "steel_light" if index % 3 else "steel", parent=root, bevel=0.005, rotation=(index * 23, index * 17, angle))
    return root


ASSETS = {
    "shredder": (build_shredder, {"focus": (0, 0, 1.0), "ortho_scale": 5.0}),
    "mat_shredded_steel": (build_shredded_steel, {"focus": (0, 0, 0.05), "ortho_scale": 0.5}),
    "wreck_car_a": (lambda: build_wreck_car("car_sedan.glb", "wreck_teal", 1761),
                    {"focus": (0, 0, 0.5), "ortho_scale": 5.0}),
    "wreck_car_b": (lambda: build_wreck_car("car_hatch.glb", "wreck_orange", 1771),
                    {"focus": (0, 0, 0.5), "ortho_scale": 4.6}),
    "wreck_car_c": (lambda: build_wreck_car("car_suv.glb", "wreck_mustard", 1781),
                    {"focus": (0, 0, 0.6), "ortho_scale": 5.0}),
    "wreck_bay": (build_wreck_bay, {"focus": (0, 0, 0.1), "ortho_scale": 6.5}),
    "wreck_bay_preview": (build_wreck_bay_preview, {"focus": (0, 0, 0.4), "ortho_scale": 6.5}),
    "car_press": (build_car_press, {"focus": (0, 0.2, 1.0), "ortho_scale": 7.0}),
    "scrap_alu_rim": (build_alu_rim, {"focus": (0, 0, 0.1), "ortho_scale": 0.7}),
    "car_battery": (build_car_battery, {"focus": (0, 0, 0.12), "ortho_scale": 0.7}),
    "bale_aluminium": (build_bale_aluminium, {"focus": (0, 0, 0.17), "ortho_scale": 0.8}),
    "bale_car": (build_bale_car, {"focus": (0, 0, 0.25), "ortho_scale": 1.2}),
}
