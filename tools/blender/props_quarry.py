"""The walkable gravel pit (docs/quarry.md, Phase 6 T7): three old machines
left behind when the gravel works closed - an excavator, a screening plant and
a dumper - each with named part groups that come off one by one, the gravel
heaps with scrap in them, Kalle (the pit's keeper) and his old scale hut.
Models face -Y (Godot +Z); everything stands on z 0.
"""
import math

import kit
from kit import box, cylinder, group, patch, sphere, torus
from people import face, neck, smooth, _squash
from props_people import _overall_legs, _work_arms


def _rust_spots(parent, name, spots, colour="rust"):
    """Flat rust flecks: [(x, y, z, size, rotation)]."""
    for index, (x, y, z, size, rot) in enumerate(spots):
        box(f"{name}{index}", (x, y, z), (size, size * 0.7, 0.012), colour, parent=parent, bevel=0.004,
            rotation=rot)


# --- Excavator ---------------------------------------------------------------------

def build_quarry_excavator():
    """Old crawler excavator, 6.4 m from tail to bucket, faded mustard with rust.
    Groups that come off in this order: Bucket, Arm, Boom, Cab, Body. Tracks
    stay behind as the last remains."""
    kit.seed(2701)
    root = kit.root("QuarryExcavator")
    tracks = group("Tracks", parent=root)
    for side, x in (("L", -1.05), ("R", 1.05)):
        box(f"Track{side}", (x, 0, 0.42), (0.62, 3.6, 0.72), "tyre", parent=tracks, bevel=0.2)
        for index in range(7):
            y = -1.5 + index * 0.5
            cylinder(f"Roller{side}{index}", (x + (0.33 if x > 0 else -0.33), y, 0.36), 0.16, 0.06, "steel",
                     vertices=10, rotation=(0, 90, 0), parent=tracks, bevel=0.01)
        for index in range(12):
            y = -1.65 + index * 0.3
            box(f"Shoe{side}{index}", (x, y, 0.8), (0.64, 0.12, 0.05), "rust", parent=tracks, bevel=0.01)
    box("TrackFrame", (0, 0, 0.55), (1.5, 2.2, 0.36), "steel", parent=tracks, bevel=0.06)
    cylinder("Slew", (0, 0, 0.82), 0.7, 0.2, "steel_light", vertices=20, parent=tracks, bevel=0.02)
    for index in range(5):
        sphere(f"Weed{index}", (-1.4 + index * 0.7, 1.9 - (index % 2) * 3.7, 0.12), 0.18, "moss", segments=8,
               rings=5, parent=tracks)

    body = group("Body", location=(0, 0, 0.92), parent=root)
    box("Deck", (0, 0.35, 0.12), (2.3, 3.0, 0.24), "wreck_mustard", parent=body, bevel=0.06)
    box("Engine", (0.25, 1.15, 0.62), (1.7, 1.2, 0.8), "wreck_mustard", parent=body, bevel=0.1)
    box("Counterweight", (0, 1.85, 0.5), (2.2, 0.45, 0.75), "rust", parent=body, bevel=0.12)
    for index in range(4):
        box(f"Louvre{index}", (0.25, 1.15 - 0.4 + index * 0.25, 1.03), (1.4, 0.06, 0.03), "ink", parent=body,
            bevel=0.01)
    cylinder("Exhaust", (0.8, 1.05, 1.3), 0.06, 0.55, "rust", vertices=8, parent=body, bevel=0.01)
    _rust_spots(body, "BodyRust", [(1.16, 1.0, 0.5, 0.35, (0, 90, 0)), (-0.6, 1.4, 1.03, 0.3, (0, 0, 20)),
                                    (0.9, -0.6, 0.25, 0.4, (0, 0, -30))])

    cab = group("Cab", location=(-0.6, -0.35, 1.16), parent=root)
    box("CabBox", (0, 0, 0.75), (1.0, 1.2, 1.5), "wreck_mustard", parent=cab, bevel=0.06)
    box("CabRoof", (0, 0, 1.53), (1.08, 1.28, 0.08), "rust", parent=cab, bevel=0.03)
    box("CabWindowFront", (0, -0.61, 0.95), (0.8, 0.02, 0.8), "window", parent=cab, bevel=0.0)
    box("CabWindowSide", (-0.51, 0, 0.95), (0.02, 0.9, 0.75), "window", parent=cab, bevel=0.0)
    box("Crack", (-0.52, 0.1, 1.05), (0.01, 0.5, 0.02), "cream", parent=cab, bevel=0.0, rotation=(35, 0, 0))
    box("CabDoor", (0.51, 0.1, 0.7), (0.02, 0.6, 1.2), "wreck_mustard", parent=cab, bevel=0.01)
    box("Seat", (0, 0.2, 0.45), (0.5, 0.45, 0.12), "plum", parent=cab, bevel=0.04)

    boom = group("Boom", location=(0.35, -0.9, 1.3), parent=root)
    box("BoomLow", (0, -0.85, 0.65), (0.42, 2.0, 0.42), "wreck_mustard", parent=boom, bevel=0.06,
        rotation=(-38, 0, 0))
    box("BoomHigh", (0, -2.2, 1.15), (0.38, 1.2, 0.38), "wreck_mustard", parent=boom, bevel=0.06,
        rotation=(12, 0, 0))
    cylinder("BoomRam", (0.3, -0.6, 0.35), 0.08, 1.5, "steel_light", vertices=10, rotation=(-60, 0, 0), parent=boom,
             bevel=0.01)
    _rust_spots(boom, "BoomRust", [(0.22, -1.0, 0.8, 0.25, (0, 90, 0)), (-0.2, -2.1, 1.35, 0.2, (0, 0, 15))])

    arm = group("Arm", location=(0.35, -3.0, 1.0), parent=root)
    box("ArmBeam", (0, -0.15, -0.15), (0.32, 0.4, 1.6), "wreck_mustard", parent=arm, bevel=0.05,
        rotation=(-15, 0, 0))
    cylinder("ArmRam", (0.24, 0.1, 0.2), 0.065, 1.1, "steel_light", vertices=10, rotation=(20, 0, 0), parent=arm,
             bevel=0.01)

    bucket = group("Bucket", location=(0.35, -3.3, 0.0), parent=root)
    box("BucketShell", (0, 0, 0.32), (0.95, 0.7, 0.6), "rust", parent=bucket, bevel=0.12)
    box("BucketMouth", (0, -0.34, 0.45), (0.85, 0.06, 0.4), "ink", parent=bucket, bevel=0.02)
    for index in range(4):
        box(f"Tooth{index}", (-0.33 + index * 0.22, -0.42, 0.08), (0.09, 0.2, 0.08), "steel", parent=bucket,
            bevel=0.02)
    for index in range(3):
        sphere(f"Gravel{index}", (-0.2 + index * 0.2, -0.05, 0.62), 0.14, "concrete", segments=8, rings=5,
               parent=bucket)
    return root


# --- Screening plant ------------------------------------------------------------------

def build_quarry_sieve():
    """Old gravel screening plant on a steel frame, 5 m long: hopper on top, a
    sloping screen deck, the motor and a conveyor out to the side. Groups that
    come off: Hopper, Screen, Conveyor, Motor; the Frame stays."""
    kit.seed(2702)
    root = kit.root("QuarrySieve")
    frame = group("Frame", parent=root)
    for index, (x, y) in enumerate(((-1.0, -1.3), (1.0, -1.3), (-1.0, 1.3), (1.0, 1.3))):
        box(f"Leg{index}", (x, y, 1.1), (0.16, 0.16, 2.2), "steel", parent=frame, bevel=0.02)
        box(f"Foot{index}", (x, y, 0.04), (0.4, 0.4, 0.08), "concrete", parent=frame, bevel=0.02)
    for index, z in enumerate((0.7, 2.15)):
        box(f"RailL{index}", (-1.0, 0, z), (0.12, 2.7, 0.12), "steel", parent=frame, bevel=0.02)
        box(f"RailR{index}", (1.0, 0, z), (0.12, 2.7, 0.12), "steel", parent=frame, bevel=0.02)
    for index in range(2):
        box(f"Brace{index}", (-1.0 if index == 0 else 1.0, 0, 1.4), (0.06, 2.8, 0.06), "rust", parent=frame,
            bevel=0.01, rotation=(28, 0, 0))
    box("Ladder", (1.12, 0.9, 1.1), (0.04, 0.4, 2.2), "rust_light", parent=frame, bevel=0.01)
    for index in range(7):
        box(f"Rung{index}", (1.14, 0.9, 0.2 + index * 0.3), (0.04, 0.4, 0.03), "rust", parent=frame, bevel=0.0)
    box("Gravel", (0, 0.2, 0.15), (2.4, 2.2, 0.3), "concrete", parent=frame, bevel=0.15, jitter=0.03)

    hopper = group("Hopper", location=(0, 0.6, 2.25), parent=root)
    box("HopperBox", (0, 0, 0.55), (2.0, 1.4, 1.1), "wreck_teal", parent=hopper, bevel=0.06)
    box("HopperRim", (0, 0, 1.12), (2.15, 1.55, 0.08), "rust", parent=hopper, bevel=0.02)
    box("HopperInner", (0, 0, 1.08), (1.8, 1.2, 0.04), "ink", parent=hopper, bevel=0.0)
    _rust_spots(hopper, "HopperRust", [(1.01, 0.2, 0.6, 0.4, (0, 90, 0)), (-0.3, -0.71, 0.4, 0.45, (90, 0, 0))])

    screen = group("Screen", location=(0, -0.5, 1.55), parent=root)
    box("Deck", (0, 0, 0), (1.85, 1.9, 0.1), "steel_light", parent=screen, bevel=0.02, rotation=(-14, 0, 0))
    for index in range(8):
        box(f"Mesh{index}", (-0.8 + index * 0.23, 0, 0.06), (0.03, 1.85, 0.02), "ink", parent=screen, bevel=0.0,
            rotation=(-14, 0, 0))
    box("SideL", (-0.95, 0, 0.12), (0.06, 1.9, 0.3), "wreck_teal", parent=screen, bevel=0.02, rotation=(-14, 0, 0))
    box("SideR", (0.95, 0, 0.12), (0.06, 1.9, 0.3), "wreck_teal", parent=screen, bevel=0.02, rotation=(-14, 0, 0))

    conveyor = group("Conveyor", location=(1.2, -1.2, 0.0), parent=root)
    box("Belt", (1.5, 0, 0.85), (3.4, 0.6, 0.12), "rubber", parent=conveyor, bevel=0.03, rotation=(0, -20, 0))
    box("BeltFrame", (1.5, 0, 0.75), (3.5, 0.7, 0.1), "steel", parent=conveyor, bevel=0.02, rotation=(0, -20, 0))
    for index in range(2):
        box(f"BeltLeg{index}", (0.6 + index * 1.9, 0, 0.35 + index * 0.35), (0.1, 0.5, 0.7 + index * 0.7), "steel",
            parent=conveyor, bevel=0.02)
    cylinder("Drum", (3.1, 0, 1.43), 0.14, 0.7, "steel_light", vertices=12, rotation=(90, 0, 0), parent=conveyor,
             bevel=0.01)

    motor = group("Motor", location=(-1.25, -0.6, 0.75), parent=root)
    box("MotorBody", (-0.15, 0, 0.25), (0.5, 0.7, 0.5), "green", parent=motor, bevel=0.06)
    cylinder("MotorFan", (-0.15, 0.38, 0.25), 0.2, 0.05, "steel", vertices=14, rotation=(90, 0, 0), parent=motor,
             bevel=0.01)
    box("Cable", (0.05, -0.1, -0.2), (0.05, 0.05, 0.7), "ink", parent=motor, bevel=0.01)
    return root


# --- Dumper -------------------------------------------------------------------------

def build_quarry_dumper():
    """Old site dumper, 4.4 m: big tyres, a tipping bed at the back, a small
    cab and the engine hood. Groups that come off: Bed, Cab, Engine, Wheels;
    the Chassis stays."""
    kit.seed(2703)
    root = kit.root("QuarryDumper")
    chassis = group("Chassis", parent=root)
    box("Frame", (0, 0.2, 0.6), (1.2, 4.0, 0.3), "steel", parent=chassis, bevel=0.05)
    box("Axles", (0, 0.2, 0.55), (2.0, 0.2, 0.15), "ink", parent=chassis, bevel=0.03)
    box("Bumper", (0, -1.85, 0.6), (1.7, 0.18, 0.3), "rust", parent=chassis, bevel=0.04)
    for index in range(3):
        sphere(f"Weed{index}", (-0.8 + index * 0.8, 2.1, 0.12), 0.2, "moss", segments=8, rings=5, parent=chassis)

    wheels = group("Wheels", parent=root)
    for index, (x, y) in enumerate(((-1.0, -1.2), (1.0, -1.2), (-1.0, 1.5), (1.0, 1.5))):
        cylinder(f"Tyre{index}", (x, y, 0.55), 0.55, 0.45, "tyre", vertices=20, rotation=(0, 90, 0), parent=wheels,
                 bevel=0.1)
        cylinder(f"Rim{index}", (x + (0.2 if x > 0 else -0.2), y, 0.55), 0.28, 0.08, "rust", vertices=14,
                 rotation=(0, 90, 0), parent=wheels, bevel=0.02)
    wheels.rotation_euler = (0, 0, 0)

    bed = group("Bed", location=(0, 1.05, 0.8), parent=root)
    box("BedFloor", (0, 0, 0.1), (2.1, 2.3, 0.15), "wreck_orange", parent=bed, bevel=0.04, rotation=(6, 0, 0))
    box("BedBack", (0, -1.15, 0.6), (2.1, 0.12, 1.0), "wreck_orange", parent=bed, bevel=0.04)
    box("BedSideL", (-1.05, 0, 0.5), (0.1, 2.3, 0.8), "wreck_orange", parent=bed, bevel=0.03)
    box("BedSideR", (1.05, 0, 0.5), (0.1, 2.3, 0.8), "wreck_orange", parent=bed, bevel=0.03)
    box("BedSand", (0, 0.1, 0.45), (1.9, 2.0, 0.3), "concrete", parent=bed, bevel=0.12, jitter=0.03)
    _rust_spots(bed, "BedRust", [(1.11, 0.4, 0.5, 0.5, (0, 90, 0)), (-1.11, -0.5, 0.6, 0.4, (0, 90, 0)),
                                  (0.3, -1.22, 0.7, 0.45, (90, 0, 0))])

    cab = group("Cab", location=(0.5, -0.55, 0.75), parent=root)
    box("Seat", (0, 0, 0.35), (0.55, 0.5, 0.15), "plum", parent=cab, bevel=0.04)
    box("SeatBack", (0, 0.24, 0.65), (0.55, 0.1, 0.5), "plum", parent=cab, bevel=0.04)
    for index, (x, y) in enumerate(((-0.35, -0.35), (0.35, -0.35), (-0.35, 0.35), (0.35, 0.35))):
        box(f"Post{index}", (x, y, 1.0), (0.06, 0.06, 1.4), "rust_light", parent=cab, bevel=0.01)
    box("Roof", (0, 0, 1.72), (0.85, 0.85, 0.06), "wreck_orange", parent=cab, bevel=0.02)
    cylinder("Wheel", (0, -0.3, 0.75), 0.17, 0.03, "ink", vertices=14, rotation=(60, 0, 0), parent=cab, bevel=0.0)

    engine = group("Engine", location=(-0.3, -1.2, 0.75), parent=root)
    box("Hood", (0, 0, 0.35), (0.95, 1.0, 0.7), "wreck_orange", parent=engine, bevel=0.08)
    box("Grille", (0, -0.51, 0.35), (0.75, 0.02, 0.5), "ink", parent=engine, bevel=0.0)
    cylinder("Stack", (0.3, 0.2, 0.95), 0.05, 0.5, "rust", vertices=8, parent=engine, bevel=0.01)
    _rust_spots(engine, "HoodRust", [(0.0, -0.1, 0.71, 0.4, (0, 0, 25))])
    return root


# --- Gravel heap with scrap ---------------------------------------------------------

def build_quarry_heap():
    """A gravel heap, 2.6 m across, with old scrap sticking out (group Scrap,
    hidden once it is searched)."""
    kit.seed(2704)
    root = kit.root("QuarryHeap")
    gravel = group("Gravel", parent=root)
    smooth(_squash(sphere("Mound", (0, 0, 0.0), 1.3, "concrete", segments=16, rings=10, parent=gravel),
                   1.0, 0.9, 0.55))
    for index in range(7):
        angle = index * 0.9
        r = 0.9 + (index % 3) * 0.25
        _squash(sphere(f"Stone{index}", (math.cos(angle) * r, math.sin(angle) * r, 0.08), 0.18 + (index % 2) * 0.08,
                       "sand" if index % 2 else "concrete", segments=8, rings=5, parent=gravel), 1.2, 1.0, 0.6)
    scrap = group("Scrap", parent=root)
    box("Beam", (0.2, 0.1, 0.8), (0.2, 1.7, 0.18), "rust", parent=scrap, bevel=0.02, rotation=(22, 0, 30))
    cylinder("Pipe", (-0.45, -0.3, 0.72), 0.07, 1.1, "copper", vertices=8, rotation=(65, 0, -40), parent=scrap,
             bevel=0.01)
    box("Plate", (0.4, -0.5, 0.62), (0.6, 0.06, 0.5), "steel", parent=scrap, bevel=0.02, rotation=(25, 0, 15))
    torus("Coil", (-0.3, 0.45, 0.72), 0.2, 0.045, "rust_light", rotation=(55, 0, 0), parent=scrap)
    cylinder("Drum", (0.6, 0.4, 0.55), 0.24, 0.55, "wreck_teal", vertices=12, rotation=(75, 0, 10), parent=scrap,
             bevel=0.02)
    box("Bolt", (-0.1, -0.6, 0.55), (0.25, 0.08, 0.08), "rust", parent=scrap, bevel=0.02, rotation=(0, 30, 50))
    return root


# --- Kalle's scale hut --------------------------------------------------------------

def build_quarry_hut():
    """The gravel works' old weighing hut: a small block hut with a flat roof,
    window, door, a faded sign board and a bench, 3.2 x 2.4 m."""
    kit.seed(2705)
    root = kit.root("QuarryHut")
    box("Base", (0, 0, 0.1), (3.4, 2.6, 0.2), "concrete", parent=root, bevel=0.03)
    box("Walls", (0, 0, 1.3), (3.2, 2.4, 2.2), "sandstone", parent=root, bevel=0.05)
    box("Roof", (0, 0, 2.48), (3.6, 2.8, 0.16), "rust", parent=root, bevel=0.03)
    box("RoofEdge", (0, -1.4, 2.4), (3.6, 0.06, 0.12), "steel", parent=root, bevel=0.01)
    box("Door", (-0.8, -1.21, 1.05), (0.8, 0.05, 1.9), "teal", parent=root, bevel=0.02)
    cylinder("Knob", (-0.5, -1.25, 1.05), 0.03, 0.04, "brass", vertices=8, rotation=(90, 0, 0), parent=root)
    box("Window", (0.65, -1.21, 1.45), (1.0, 0.04, 0.8), "window", parent=root, bevel=0.0)
    box("WindowFrame", (0.65, -1.23, 1.45), (1.1, 0.03, 0.9), "cream", parent=root, bevel=0.01)
    box("Sill", (0.65, -1.3, 1.0), (1.2, 0.16, 0.06), "concrete", parent=root, bevel=0.01)
    box("Sign", (0.0, -1.24, 2.15), (2.0, 0.04, 0.38), "cream", parent=root, bevel=0.02)
    box("SignStripe", (0.0, -1.265, 2.15), (1.8, 0.01, 0.06), "red", parent=root, bevel=0.0)
    box("Bench", (1.1, -1.65, 0.42), (1.2, 0.38, 0.06), "wood", parent=root, bevel=0.015)
    for index, x in enumerate((0.6, 1.6)):
        box(f"BenchLeg{index}", (x, -1.65, 0.2), (0.06, 0.32, 0.4), "wood_dark", parent=root, bevel=0.01)
    cylinder("Thermos", (1.4, -1.65, 0.56), 0.05, 0.22, "red", vertices=10, parent=root, bevel=0.01)
    box("Pallet", (-1.75, 0.6, 0.08), (0.3, 1.1, 0.16), "wood_light", parent=root, bevel=0.01)
    cylinder("Barrel", (1.85, 0.7, 0.45), 0.3, 0.9, "wreck_teal", vertices=14, parent=root, bevel=0.02)
    for index, (x, y) in enumerate(((-1.1, 1.21), (0.5, 1.21))):
        _rust_spots(root, f"WallStain{index}", [(x, y, 0.8, 0.5, (90, 0, 0))], colour="soil")
    return root


# --- Kalle --------------------------------------------------------------------------

def build_kalle_model():
    """Kalle (docs/outposts.md), keeper of the gravel pit: an older, stocky
    man in a mustard hi-vis vest over a grey shirt, green work trousers, a
    white hard hat, a grey walrus moustache and a thermos-cup in hand.
    Height about 1.74 m; same pivot groups as the staff."""
    kit.seed(2706)
    root = kit.root("KalleModel")
    hip_z = 0.6
    _overall_legs(root, hip_z, "green", patch_colour="ink", radius=0.105)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape_args = dict(depth_scale=0.76)
    from people import torso_shape
    torso_shape("Body", torso, 0.0, 0.5, 0.25, 0.27, "steel_light", **torso_shape_args)
    box("Vest", (0, -0.02, 0.27), (0.5, 0.4, 0.42), "mustard", parent=torso, bevel=0.1)
    for index, z in enumerate((0.14, 0.32)):
        box(f"Reflector{index}", (0, -0.205, z), (0.5, 0.012, 0.04), "cream", parent=torso, bevel=0.005)
    box("VestPocket", (0.12, -0.215, 0.38), (0.11, 0.012, 0.09), "mustard", parent=torso, bevel=0.008)
    cylinder("Pen", (0.15, -0.222, 0.43), 0.008, 0.08, "red", vertices=6, parent=torso)
    box("Belt", (0, 0, 0.035), (0.51, 0.38, 0.06), "wood_dark", parent=torso, bevel=0.02)
    box("Buckle", (0, -0.192, 0.035), (0.07, 0.02, 0.05), "steel_light", parent=torso, bevel=0.01)
    _work_arms(torso, 0.48, "steel_light", "wood_dark", x=0.31)
    neck(torso, 0.48, length=0.08, radius=0.07)
    head = group("Head", location=(0, 0, 0.55), parent=torso)
    centre = 0.2
    smooth(sphere("Skull", (0, -0.01, centre), 0.2, "skin", segments=18, rings=12, parent=head,
                  scale=(1.02, 0.95, 1.0)))
    face(head, centre, 0.2, eye_gap=0.074, eye_size=0.027, brow="steel_light", brow_tilt=(6, -6), mouth="smile",
         nose_size=0.055)
    for side, x in (("L", -0.06), ("R", 0.06)):
        _squash(sphere(f"Moustache{side}", (x, -0.2, centre - 0.06), 0.06, "steel_light", segments=10, rings=6,
                       parent=head), 1.35, 0.6, 0.6)
    for side, x in (("L", -0.19), ("R", 0.19)):
        _squash(sphere(f"Sideburn{side}", (x, 0.0, centre - 0.02), 0.06, "steel_light", segments=8, rings=5,
                       parent=head), 0.6, 1.0, 1.3)
    _squash(sphere("HatDome", (0, 0.0, centre + 0.11), 0.225, "cream", segments=18, rings=9, parent=head),
            1.0, 1.05, 0.72)
    cylinder("HatBrim", (0, -0.02, centre + 0.1), 0.25, 0.025, "cream", vertices=20, parent=head, bevel=0.008)
    box("HatRidge", (0, 0.0, centre + 0.27), (0.05, 0.36, 0.04), "cream", parent=head, bevel=0.015)
    box("HatBadge", (0, -0.22, centre + 0.18), (0.07, 0.01, 0.05), "red", parent=head, bevel=0.005)
    return root


ASSETS = {
    "quarry_excavator": (build_quarry_excavator, {"focus": (0, -0.6, 1.2), "ortho_scale": 7.5}),
    "quarry_sieve": (build_quarry_sieve, {"focus": (0.6, 0, 1.3), "ortho_scale": 6.5}),
    "quarry_dumper": (build_quarry_dumper, {"focus": (0, 0.2, 0.9), "ortho_scale": 5.5}),
    "quarry_heap": (build_quarry_heap, {"focus": (0, 0, 0.4), "ortho_scale": 3.6}),
    "quarry_hut": (build_quarry_hut, {"focus": (0, 0, 1.2), "ortho_scale": 4.8}),
    "kalle_model": (build_kalle_model, {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
}
