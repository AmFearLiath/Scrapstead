"""Scrappy's modules (docs/scrappy-modules.md, scrappy-companion.md sections 3,
24, 25): head, drives, bodies, arms, antennas and accessories as separate
models with their origin at the mount point. The game puts them together at
the sockets listed in data/scrappy/scrappy_parts.tres.

Drives keep their wheels as groups Wheel0.. (they roll) or legs as LegL/LegR
(they swing). Arms are built for the right side; the left one is mirrored.
"""
import math

import kit
from kit import box, cylinder, group, patch, rivet, sphere, torus, wonk


def build_head():
    import props_story
    kit.seed(700)
    root = kit.root("ScrappyHead")
    cylinder("Neck", (0, 0, -0.03), 0.035, 0.08, "steel", vertices=8, parent=root)
    props_story._head(root, antenna_part=False)
    return root


# --- Drives (origin on the ground) --------------------------------------------------

def build_drive_skateboard():
    kit.seed(701)
    root = kit.root("DriveSkateboard")
    box("Board", (0, 0, 0.09), (0.34, 0.56, 0.035), "wood_dark", parent=root, bevel=0.015)
    box("BoardStripe", (0, 0, 0.11), (0.08, 0.5, 0.005), "mustard", parent=root, bevel=0.0)
    for index, (x, y) in enumerate(((-0.14, -0.2), (0.14, -0.2), (-0.14, 0.2), (0.14, 0.2))):
        wheel = group(f"Wheel{index}", location=(x, y, 0.045), parent=root)
        cylinder(f"Tyre{index}", (0, 0, 0), 0.045, 0.035, "red", vertices=12, rotation=(0, 90, 0), parent=wheel)
    return root


def build_drive_wheels():
    """Two big lawnmower wheels and a little caster: quick on flat ground."""
    kit.seed(702)
    root = kit.root("DriveWheels")
    box("Deck", (0, 0, 0.2), (0.4, 0.42, 0.05), "green", parent=root, bevel=0.015)
    box("DeckEdge", (0, -0.21, 0.2), (0.4, 0.02, 0.06), "mustard", parent=root, bevel=0.005)
    for index, x in enumerate((-0.25, 0.25)):
        wheel = group(f"Wheel{index}", location=(x, 0.05, 0.13), parent=root)
        cylinder(f"Tyre{index}", (0, 0, 0), 0.13, 0.07, "tyre", vertices=16, rotation=(0, 90, 0), parent=wheel)
        cylinder(f"Hub{index}", (0, 0, 0), 0.06, 0.08, "mustard", vertices=10, rotation=(0, 90, 0), parent=wheel)
    cylinder("Axle", (0, 0.05, 0.13), 0.015, 0.5, "steel", vertices=8, rotation=(0, 90, 0), parent=root)
    caster = group("Wheel2", location=(0, -0.17, 0.05), parent=root)
    cylinder("Caster", (0, 0, 0), 0.05, 0.03, "tyre", vertices=10, rotation=(0, 90, 0), parent=caster)
    box("CasterFork", (0, -0.17, 0.13), (0.05, 0.03, 0.12), "steel", parent=root, bevel=0.005)
    return root


def build_drive_tracks():
    """Tracks from a toy excavator: steady on gravel, a bit slower."""
    kit.seed(703)
    root = kit.root("DriveTracks")
    for side, x in (("L", -0.17), ("R", 0.17)):
        box(f"Track{side}", (x, 0, 0.08), (0.12, 0.52, 0.14), "tyre", parent=root, bevel=0.06)
        box(f"TrackGuard{side}", (x, 0, 0.16), (0.13, 0.46, 0.03), "mustard", parent=root, bevel=0.01)
        for index in range(5):
            box(f"Tread{side}{index}", (x, -0.22 + index * 0.11, 0.015), (0.13, 0.03, 0.02), "steel", parent=root,
                bevel=0.003)
    for index, (x, y) in enumerate(((-0.17, -0.2), (0.17, -0.2), (-0.17, 0.2), (0.17, 0.2))):
        wheel = group(f"Wheel{index}", location=(x, y, 0.08), parent=root)
        cylinder(f"Roller{index}", (0, 0, 0), 0.05, 0.13, "steel_light", vertices=10, rotation=(0, 90, 0),
                 parent=wheel)
    box("Frame", (0, 0, 0.17), (0.3, 0.36, 0.04), "steel", parent=root, bevel=0.01)
    return root


def build_drive_legs():
    """Two spring legs with big feet. Slow, clumsy and very proud of it."""
    kit.seed(704)
    root = kit.root("DriveLegs")
    box("Hip", (0, 0, 0.36), (0.32, 0.2, 0.05), "steel", parent=root, bevel=0.015)
    for side, x in (("L", -0.1), ("R", 0.1)):
        leg = group(f"Leg{side}", location=(x, 0, 0.35), parent=root)
        cylinder(f"Thigh{side}", (0, 0, -0.08), 0.022, 0.16, "steel_light", vertices=8, parent=leg)
        for index in range(4):
            torus(f"Spring{side}{index}", (0, 0, -0.18 - index * 0.025), 0.03, 0.007, "red", parent=leg,
                  segments=10)
        cylinder(f"Shin{side}", (0, 0, -0.27), 0.02, 0.1, "steel_light", vertices=8, parent=leg)
        box(f"Foot{side}", (0, -0.05, -0.33), (0.1, 0.2, 0.04), "tyre", parent=leg, bevel=0.015)
    return root


# --- Bodies (origin at the bottom) -------------------------------------------------

def build_body_bucket():
    """Walt's emergency chassis: an old paint bucket."""
    kit.seed(711)
    root = kit.root("BodyBucket")
    cylinder("Bucket", (0, 0, 0.15), 0.16, 0.3, "mustard", vertices=16, radius_top=0.18, parent=root, jitter=0.004)
    torus("BucketRim", (0, 0, 0.3), 0.18, 0.015, "steel", parent=root, segments=16)
    for index, (angle, length) in enumerate(((20, 0.1), (75, 0.06), (130, 0.13), (220, 0.08))):
        x = math.sin(math.radians(angle)) * 0.168
        y = -math.cos(math.radians(angle)) * 0.168
        box(f"Drip{index}", (x, y, 0.3 - length / 2), (0.035, 0.01, length), "teal", parent=root,
            rotation=(0, 0, -angle), bevel=0.004)
    torus("Handle", (0, 0.0, 0.33), 0.16, 0.01, "steel_light", rotation=(90, 0, 90), parent=root, segments=16)
    cylinder("NeckPlate", (0, 0, 0.33), 0.06, 0.03, "steel", vertices=10, parent=root)
    return root


def build_body_crate():
    """A fruit crate: room for three pieces in front, the head on a post behind."""
    kit.seed(712)
    root = kit.root("BodyCrate")
    box("CrateFloor", (0, 0, 0.02), (0.44, 0.36, 0.03), "wood", parent=root, bevel=0.005)
    for side, y in (("F", -0.17), ("B", 0.17)):
        for index in range(3):
            box(f"Slat{side}{index}", (0, y, 0.06 + index * 0.075), (0.44, 0.02, 0.05), "wood_light", parent=root,
                bevel=0.006, jitter=0.002)
    for side, x in (("L", -0.21), ("R", 0.21)):
        for index in range(3):
            box(f"Side{side}{index}", (x, 0, 0.06 + index * 0.075), (0.02, 0.34, 0.05), "wood_light", parent=root,
                bevel=0.006)
        box(f"Corner{side}", (x, -0.16, 0.12), (0.04, 0.04, 0.24), "wood", parent=root, bevel=0.006)
    box("Label", (0, -0.185, 0.14), (0.18, 0.005, 0.08), "red", parent=root, bevel=0.0)
    cylinder("Post", (0, 0.1, 0.32), 0.03, 0.2, "steel", vertices=8, parent=root)
    cylinder("NeckPlate", (0, 0.1, 0.42), 0.06, 0.03, "steel", vertices=10, parent=root)
    return root


def build_body_fridge():
    """A mini fridge. Four pieces fit inside. Nobody knows where the light went."""
    kit.seed(713)
    root = kit.root("BodyFridge")
    body = box("Fridge", (0, 0, 0.25), (0.36, 0.32, 0.5), "cream", parent=root, bevel=0.05)
    wonk(body, 1.0)
    box("Door", (0, -0.165, 0.25), (0.34, 0.02, 0.46), "cream", parent=root, bevel=0.02)
    box("Handle", (0.13, -0.18, 0.3), (0.025, 0.02, 0.2), "steel_light", parent=root, bevel=0.006)
    for index, (x, z, colour) in enumerate(((-0.08, 0.38, "red"), (-0.02, 0.32, "teal"), (-0.1, 0.24, "mustard"))):
        sphere(f"Magnet{index}", (x, -0.18, z), 0.022, colour, parent=root, scale=(1, 0.5, 1))
    box("Sticker", (0.02, -0.177, 0.14), (0.12, 0.004, 0.08), "green", parent=root, bevel=0.0, rotation=(0, 6, 0))
    patch("FridgeDent", (0.18, 0.05, 0.3), (0.1, 0.08), "rust_light", parent=root, rotation=(90, 0, 90), rivets=0)
    cylinder("NeckPlate", (0, 0, 0.51), 0.06, 0.03, "steel", vertices=10, parent=root)
    return root


# --- Arms (right side, origin at the shoulder) --------------------------------------

def _arm_rod(root):
    cylinder("Rod", (0.03, 0, -0.07), 0.018, 0.16, "steel", vertices=8, rotation=(0, 20, 0), parent=root)
    sphere("Shoulder", (0, 0, 0), 0.03, "steel_light", parent=root)


def build_arm_flashlight():
    kit.seed(721)
    root = kit.root("ArmFlashlight")
    _arm_rod(root)
    cylinder("Flashlight", (0.06, -0.02, -0.17), 0.035, 0.12, "steel_light", vertices=10, rotation=(70, 0, 0),
             parent=root)
    cylinder("FlashLens", (0.06, -0.08, -0.19), 0.036, 0.01, "cream", vertices=10, rotation=(70, 0, 0), parent=root)
    return root


def build_arm_claw():
    kit.seed(722)
    root = kit.root("ArmClaw")
    _arm_rod(root)
    for side, angle in (("A", 20), ("B", -20)):
        box(f"Claw{side}", (0.06, -0.03, -0.17), (0.015, 0.06, 0.06), "rust_light", parent=root,
            rotation=(angle, 0, 0), bevel=0.005)
    return root


def build_arm_magnet():
    """A horseshoe magnet on a rod: small iron scrap jumps to it."""
    kit.seed(723)
    root = kit.root("ArmMagnet")
    _arm_rod(root)
    torus("Horseshoe", (0.07, -0.02, -0.2), 0.05, 0.02, "red", rotation=(0, 0, 0), parent=root, segments=12)
    for index, x in enumerate((0.02, 0.12)):
        box(f"Pole{index}", (x, -0.02, -0.25), (0.04, 0.04, 0.04), "steel_light", parent=root, bevel=0.005)
    box("Bolt", (0.04, -0.02, -0.29), (0.02, 0.02, 0.05), "rust", parent=root, bevel=0.004, rotation=(0, 30, 0))
    return root


# --- Antennas (origin at the socket on the head) -----------------------------------

def build_antenna_wire():
    import props_story
    kit.seed(731)
    root = kit.root("AntennaWire")
    props_story._antenna_wire(root)
    return root


def build_antenna_dish():
    """A cake tin as a satellite dish: picks up valuable things nearby."""
    kit.seed(732)
    root = kit.root("AntennaDish")
    cylinder("Mast", (0, 0, 0.06), 0.012, 0.12, "steel", vertices=6, parent=root)
    for index in range(3):
        torus(f"Spring{index}", (0, 0, 0.12 + index * 0.02), 0.02, 0.005, "steel_light", parent=root, segments=8)
    cylinder("Dish", (0, -0.02, 0.2), 0.09, 0.03, "steel_light", vertices=16, radius_top=0.11, rotation=(-35, 0, 0),
             parent=root)
    cylinder("Feed", (0, -0.07, 0.25), 0.008, 0.08, "steel", vertices=6, rotation=(-35, 0, 0), parent=root)
    sphere("FeedTip", (0, -0.1, 0.28), 0.016, "red", parent=root)
    return root


# --- Accessories --------------------------------------------------------------------

def build_acc_bowtie():
    kit.seed(741)
    root = kit.root("AccBowtie")
    for side, x in (("L", -0.035), ("R", 0.035)):
        box(f"Bow{side}", (x, 0, 0), (0.06, 0.02, 0.045), "red", parent=root, rotation=(0, 25 if side == "L" else -25, 0),
            bevel=0.008)
    sphere("BowKnot", (0, -0.01, 0), 0.017, "red", parent=root)
    return root


def build_acc_hardhat():
    """A safety helmet two sizes too big. Safety first."""
    kit.seed(742)
    root = kit.root("AccHardhat")
    sphere("Dome", (0, 0, 0.02), 0.19, "mustard", parent=root, scale=(1.05, 1.0, 0.6))
    cylinder("Brim", (0, -0.02, 0.0), 0.23, 0.02, "mustard", vertices=18, parent=root)
    box("Ridge", (0, 0, 0.12), (0.04, 0.3, 0.03), "mustard", parent=root, bevel=0.01)
    box("Lamp", (0, -0.17, 0.06), (0.06, 0.03, 0.04), "cream", parent=root, bevel=0.008)
    return root


def build_acc_pennant():
    """A pennant on a whip pole, like on the go-karts at the fair."""
    kit.seed(743)
    root = kit.root("AccPennant")
    cylinder("Pole", (0, 0, 0.3), 0.008, 0.6, "steel_light", vertices=6, parent=root, bevel=0.0)
    box("Flag", (0.06, 0, 0.53), (0.12, 0.005, 0.08), "red", parent=root, bevel=0.0, rotation=(0, -8, 0))
    box("FlagStripe", (0.06, -0.004, 0.53), (0.12, 0.002, 0.02), "cream", parent=root, bevel=0.0, rotation=(0, -8, 0))
    return root


def build_charger():
    """Scrappy's charging station (docs/scrappy-life.md): a round pad with a
    yellow ring, a post with a lightning sign, a cable and a plug. Walt wired
    it into the shed's mains himself. Nobody checked."""
    kit.seed(751)
    root = kit.root("ScrappyCharger")
    cylinder("Pad", (0, 0, 0.03), 0.55, 0.06, "concrete", vertices=24, parent=root, bevel=0.01)
    torus("Ring", (0, 0, 0.065), 0.42, 0.025, "mustard", parent=root, segments=24)
    for index in range(4):
        angle = math.radians(index * 90 + 45)
        box(f"Stud{index}", (math.cos(angle) * 0.48, math.sin(angle) * 0.48, 0.07), (0.05, 0.05, 0.02), "steel",
            parent=root, bevel=0.005)
    box("Post", (0, 0.62, 0.45), (0.1, 0.1, 0.9), "steel", parent=root, bevel=0.02)
    box("Sign", (0, 0.56, 0.82), (0.32, 0.03, 0.26), "mustard", parent=root, bevel=0.02)
    for index, (x, z, angle) in enumerate(((0.03, 0.88, 25), (-0.02, 0.8, 25), (0.0, 0.84, -50))):
        box(f"Bolt{index}", (x, 0.54, z), (0.035, 0.01, 0.1), "ink", parent=root, bevel=0.0, rotation=(0, angle, 0))
    box("Socket", (0, 0.56, 0.55), (0.12, 0.04, 0.1), "cream", parent=root, bevel=0.01)
    cylinder("Cable", (0.12, 0.45, 0.3), 0.015, 0.55, "ink", vertices=6, rotation=(30, 0, 20), parent=root)
    box("Plug", (0.2, 0.3, 0.08), (0.06, 0.08, 0.04), "red", parent=root, bevel=0.01)
    sphere("Lamp", (0.12, 0.6, 0.93), 0.035, "green", parent=root)
    return root


ASSETS = {
    "scrappy_charger": (build_charger, {"focus": (0, 0.2, 0.35), "ortho_scale": 1.6}),
    "scrappy_head": (build_head, {"focus": (0, 0, 0.15), "ortho_scale": 0.8}),
    "scrappy_drive_skateboard": (build_drive_skateboard, {"focus": (0, 0, 0.08), "ortho_scale": 0.9}),
    "scrappy_drive_wheels": (build_drive_wheels, {"focus": (0, 0, 0.13), "ortho_scale": 0.9}),
    "scrappy_drive_tracks": (build_drive_tracks, {"focus": (0, 0, 0.1), "ortho_scale": 0.9}),
    "scrappy_drive_legs": (build_drive_legs, {"focus": (0, 0, 0.2), "ortho_scale": 0.9}),
    "scrappy_body_bucket": (build_body_bucket, {"focus": (0, 0, 0.17), "ortho_scale": 0.8}),
    "scrappy_body_crate": (build_body_crate, {"focus": (0, 0, 0.2), "ortho_scale": 0.9}),
    "scrappy_body_fridge": (build_body_fridge, {"focus": (0, 0, 0.27), "ortho_scale": 0.9}),
    "scrappy_arm_flashlight": (build_arm_flashlight, {"focus": (0.04, 0, -0.1), "ortho_scale": 0.5}),
    "scrappy_arm_claw": (build_arm_claw, {"focus": (0.04, 0, -0.1), "ortho_scale": 0.5}),
    "scrappy_arm_magnet": (build_arm_magnet, {"focus": (0.06, 0, -0.14), "ortho_scale": 0.5}),
    "scrappy_antenna_wire": (build_antenna_wire, {"focus": (0.02, 0, 0.14), "ortho_scale": 0.5}),
    "scrappy_antenna_dish": (build_antenna_dish, {"focus": (0, 0, 0.16), "ortho_scale": 0.5}),
    "scrappy_acc_bowtie": (build_acc_bowtie, {"focus": (0, 0, 0), "ortho_scale": 0.3}),
    "scrappy_acc_hardhat": (build_acc_hardhat, {"focus": (0, 0, 0.05), "ortho_scale": 0.6}),
    "scrappy_acc_pennant": (build_acc_pennant, {"focus": (0.03, 0, 0.3), "ortho_scale": 0.8}),
}
