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


# --- S4: more parts (docs/scrappy-modules.md, section S4) ------------------------

def build_drive_cart():
    """Wheels and frame from a shopping trolley: one of them always pulls left."""
    kit.seed(705)
    root = kit.root("DriveCart")
    box("Frame", (0, 0, 0.15), (0.36, 0.5, 0.03), "steel_light", parent=root, bevel=0.01)
    for side, x in (("L", -0.17), ("R", 0.17)):
        box(f"Rail{side}", (x, 0, 0.12), (0.025, 0.5, 0.025), "steel_light", parent=root, bevel=0.005)
    for index, (x, y) in enumerate(((-0.15, -0.2), (0.15, -0.2), (-0.15, 0.2), (0.15, 0.2))):
        box(f"Fork{index}", (x, y, 0.1), (0.04, 0.04, 0.06), "steel", parent=root, bevel=0.005)
        wheel = group(f"Wheel{index}", location=(x, y, 0.05), parent=root)
        cylinder(f"Castor{index}", (0, 0, 0), 0.05, 0.03, "tyre", vertices=12, rotation=(0, 90, 0), parent=wheel)
        cylinder(f"Cap{index}", (0, 0, 0), 0.025, 0.035, "red", vertices=8, rotation=(0, 90, 0), parent=wheel)
    box("Coin", (0.12, -0.24, 0.16), (0.06, 0.02, 0.04), "red", parent=root, bevel=0.005)
    return root


def build_drive_unicycle():
    """A single big wheel. He swears he has the balance for it."""
    kit.seed(706)
    root = kit.root("DriveUnicycle")
    wheel = group("Wheel0", location=(0, 0, 0.16), parent=root)
    cylinder("Tyre", (0, 0, 0), 0.16, 0.06, "tyre", vertices=20, rotation=(0, 90, 0), parent=wheel)
    cylinder("Rim", (0, 0, 0), 0.11, 0.065, "red", vertices=16, rotation=(0, 90, 0), parent=wheel)
    for index in range(4):
        box(f"Spoke{index}", (0, 0, 0), (0.07, 0.2, 0.012), "steel_light", parent=wheel,
            rotation=(index * 45, 0, 0), bevel=0.0)
    for side, x in (("L", -0.06), ("R", 0.06)):
        box(f"ForkLeg{side}", (x, 0, 0.26), (0.02, 0.02, 0.22), "steel", parent=root, bevel=0.005)
    box("Seat", (0, 0, 0.37), (0.2, 0.24, 0.04), "ink", parent=root, bevel=0.015)
    return root


def build_drive_hover():
    """A leaf blower turned upside down under a skirt: he floats a hand's width high."""
    kit.seed(707)
    root = kit.root("DriveHover")
    cylinder("Skirt", (0, 0, 0.1), 0.26, 0.08, "tyre", vertices=20, radius_top=0.22, parent=root)
    cylinder("Deck", (0, 0, 0.16), 0.22, 0.04, "teal", vertices=20, parent=root)
    torus("Bumper", (0, 0, 0.12), 0.25, 0.02, "mustard", parent=root, segments=20)
    fan = group("Wheel0", location=(0, 0, 0.07), parent=root)
    for index in range(3):
        box(f"Blade{index}", (0, 0, 0), (0.34, 0.05, 0.01), "steel_light", parent=fan,
            rotation=(0, 0, index * 60), bevel=0.0)
    box("Blower", (0.0, 0.24, 0.2), (0.12, 0.14, 0.1), "red", parent=root, bevel=0.02)
    cylinder("Nozzle", (0, 0.32, 0.18), 0.03, 0.12, "red", vertices=8, rotation=(90, 0, 0), parent=root)
    return root


def build_body_toolbox():
    """A red toolbox: room for two pieces, and spanners for helping you."""
    kit.seed(714)
    root = kit.root("BodyToolbox")
    box("Box", (0, 0, 0.13), (0.42, 0.26, 0.26), "red", parent=root, bevel=0.02)
    box("Lid", (0, 0, 0.27), (0.43, 0.27, 0.03), "red", parent=root, bevel=0.01)
    box("Latch", (0, -0.135, 0.22), (0.06, 0.01, 0.05), "steel_light", parent=root, bevel=0.003)
    for index, x in enumerate((-0.12, 0.12)):
        box(f"HandleFoot{index}", (x, 0, 0.3), (0.03, 0.03, 0.04), "steel", parent=root, bevel=0.005)
    box("Handle", (0, 0, 0.33), (0.27, 0.03, 0.025), "ink", parent=root, bevel=0.008)
    box("Spanner", (0.15, -0.14, 0.14), (0.03, 0.01, 0.16), "steel_light", parent=root, bevel=0.003,
        rotation=(0, 20, 0))
    cylinder("NeckPlate", (0, 0, 0.35), 0.06, 0.03, "steel", vertices=10, parent=root)
    return root


def build_body_barrel():
    """An oil barrel: six pieces fit in. Heavy, so a little slower."""
    kit.seed(715)
    root = kit.root("BodyBarrel")
    cylinder("Barrel", (0, 0, 0.22), 0.2, 0.44, "teal", vertices=18, parent=root, jitter=0.004)
    for index, z in enumerate((0.08, 0.36)):
        torus(f"Hoop{index}", (0, 0, z), 0.2, 0.014, "steel", parent=root, segments=18)
    torus("RimTop", (0, 0, 0.44), 0.2, 0.012, "steel_light", parent=root, segments=18)
    patch("BarrelLabel", (0, -0.2, 0.23), (0.16, 0.12), "mustard", parent=root, rotation=(90, 0, 0), rivets=0)
    box("Drip", (0.08, -0.198, 0.34), (0.03, 0.01, 0.1), "ink", parent=root, bevel=0.003)
    cylinder("NeckPlate", (0, 0, 0.45), 0.06, 0.03, "steel", vertices=10, parent=root)
    return root


def build_body_mailbox():
    """A post box with a flag. When there is news, the flag goes up."""
    kit.seed(716)
    root = kit.root("BodyMailbox")
    box("Box", (0, 0, 0.18), (0.3, 0.36, 0.3), "red", parent=root, bevel=0.03)
    cylinder("Roof", (0, 0, 0.33), 0.15, 0.36, "red", vertices=16, rotation=(90, 0, 0), parent=root)
    box("Slot", (0, -0.185, 0.26), (0.16, 0.01, 0.03), "ink", parent=root, bevel=0.002)
    box("Sign", (0, -0.185, 0.14), (0.2, 0.005, 0.07), "mustard", parent=root, bevel=0.0)
    flag = group("Flag", location=(0.16, 0.05, 0.3), parent=root)
    box("FlagPole", (0, 0, 0.0), (0.015, 0.015, 0.16), "steel", parent=flag, bevel=0.0)
    box("FlagPlate", (0, 0.05, 0.06), (0.012, 0.09, 0.06), "mustard", parent=flag, bevel=0.0)
    cylinder("NeckPlate", (0, 0, 0.47), 0.06, 0.03, "steel", vertices=10, parent=root)
    return root


def build_arm_spanner():
    kit.seed(724)
    root = kit.root("ArmSpanner")
    _arm_rod(root)
    box("Spanner", (0.06, -0.02, -0.2), (0.03, 0.02, 0.16), "steel_light", parent=root, bevel=0.004)
    torus("Jaw", (0.06, -0.02, -0.29), 0.03, 0.01, "steel_light", rotation=(90, 0, 0), parent=root, segments=10)
    return root


def build_arm_broom():
    kit.seed(725)
    root = kit.root("ArmBroom")
    _arm_rod(root)
    cylinder("Stick", (0.06, -0.02, -0.25), 0.012, 0.3, "wood_light", vertices=6, parent=root)
    box("Head", (0.06, -0.02, -0.41), (0.16, 0.05, 0.04), "wood", parent=root, bevel=0.008)
    for index in range(6):
        box(f"Bristle{index}", (0.0 + index * 0.024, -0.02, -0.45), (0.012, 0.04, 0.05), "mustard", parent=root,
            bevel=0.0)
    return root


def build_arm_umbrella():
    kit.seed(726)
    root = kit.root("ArmUmbrella")
    _arm_rod(root)
    cylinder("Shaft", (0.06, -0.02, -0.02), 0.008, 0.36, "steel", vertices=6, parent=root)
    cylinder("Canopy", (0.06, -0.02, 0.18), 0.2, 0.08, "teal", vertices=8, radius_top=0.01, parent=root)
    sphere("Tip", (0.06, -0.02, 0.23), 0.015, "mustard", parent=root)
    return root


def build_arm_shovel():
    """A garden shovel: now and then he digs something out of the yard."""
    kit.seed(727)
    root = kit.root("ArmShovel")
    _arm_rod(root)
    cylinder("Stick", (0.06, -0.02, -0.22), 0.012, 0.24, "wood_light", vertices=6, parent=root)
    box("Blade", (0.06, -0.03, -0.37), (0.09, 0.02, 0.11), "steel_light", parent=root, bevel=0.01)
    return root


def build_antenna_radar():
    """A radar dish from a garden centre's bird scarer: sees treasure further."""
    kit.seed(733)
    root = kit.root("AntennaRadar")
    cylinder("Mast", (0, 0, 0.08), 0.015, 0.16, "steel", vertices=6, parent=root)
    dish = group("Dish", location=(0, 0, 0.18), parent=root)
    box("Panel", (0, 0, 0.04), (0.26, 0.03, 0.12), "steel_light", parent=dish, bevel=0.01, rotation=(-15, 0, 0))
    for index in range(4):
        box(f"Grid{index}", (-0.09 + index * 0.06, -0.017, 0.04), (0.01, 0.005, 0.11), "steel", parent=dish,
            bevel=0.0, rotation=(-15, 0, 0))
    sphere("Lamp", (0, 0, 0.12), 0.02, "red", parent=dish)
    return root


def build_antenna_hanger():
    kit.seed(734)
    root = kit.root("AntennaHanger")
    cylinder("Hook", (0, 0, 0.06), 0.008, 0.12, "steel_light", vertices=6, parent=root, bevel=0.0)
    torus("HookCurl", (0, 0.02, 0.13), 0.025, 0.006, "steel_light", rotation=(0, 90, 0), parent=root, segments=10)
    for side, angle in (("L", 30), ("R", -30)):
        box(f"Arm{side}", (0.07 if side == "R" else -0.07, 0, 0.17), (0.16, 0.012, 0.012), "steel_light",
            parent=root, bevel=0.0, rotation=(0, angle, 0))
    box("Bar", (0, 0, 0.13), (0.28, 0.012, 0.012), "steel_light", parent=root, bevel=0.0)
    return root


def build_acc_tophat():
    kit.seed(744)
    root = kit.root("AccTophat")
    cylinder("Brim", (0, 0, 0.0), 0.17, 0.02, "ink", vertices=18, parent=root)
    cylinder("Crown", (0, 0, 0.1), 0.11, 0.18, "ink", vertices=18, parent=root)
    cylinder("Band", (0, 0, 0.04), 0.112, 0.04, "red", vertices=18, parent=root)
    return root


def build_acc_scarf():
    kit.seed(745)
    root = kit.root("AccScarf")
    torus("Loop", (0, 0.14, 0.0), 0.13, 0.03, "red", parent=root, segments=16)
    box("TailA", (0.05, 0.0, -0.08), (0.06, 0.02, 0.16), "red", parent=root, bevel=0.01, rotation=(0, 10, 0))
    box("TailB", (-0.03, 0.0, -0.06), (0.06, 0.02, 0.12), "cream", parent=root, bevel=0.01, rotation=(0, -12, 0))
    return root


def build_acc_sunglasses():
    kit.seed(746)
    root = kit.root("AccSunglasses")
    for side, x in (("L", -0.085), ("R", 0.09)):
        cylinder(f"Lens{side}", (x, 0, 0), 0.075, 0.015, "ink", vertices=14, rotation=(90, 0, 0), parent=root)
    box("Bridge", (0, 0, 0.02), (0.06, 0.012, 0.012), "steel", parent=root, bevel=0.0)
    return root


def build_acc_flower():
    kit.seed(747)
    root = kit.root("AccFlower")
    cylinder("Stem", (0, 0, 0.08), 0.008, 0.16, "green", vertices=6, parent=root, bevel=0.0)
    box("Leaf", (0.03, 0, 0.08), (0.05, 0.01, 0.025), "green", parent=root, bevel=0.003, rotation=(0, -30, 0))
    for index in range(5):
        angle = math.radians(index * 72)
        sphere(f"Petal{index}", (math.cos(angle) * 0.035, 0, 0.17 + math.sin(angle) * 0.035), 0.025, "red",
               parent=root, scale=(1, 0.4, 1))
    sphere("Centre", (0, -0.005, 0.17), 0.02, "mustard", parent=root)
    return root


def build_acc_cape():
    kit.seed(748)
    root = kit.root("AccCape")
    box("Cape", (0, 0.02, -0.12), (0.34, 0.02, 0.3), "plum", parent=root, bevel=0.01, rotation=(-8, 0, 0))
    box("Collar", (0, 0.0, 0.03), (0.3, 0.04, 0.03), "mustard", parent=root, bevel=0.008)
    box("Emblem", (0, 0.035, -0.1), (0.08, 0.005, 0.08), "mustard", parent=root, bevel=0.0, rotation=(-8, 0, 45))
    return root


def build_acc_partyhat():
    kit.seed(749)
    root = kit.root("AccPartyhat")
    cylinder("Cone", (0, 0, 0.09), 0.08, 0.18, "teal", vertices=12, radius_top=0.005, parent=root)
    for index in range(3):
        torus(f"Stripe{index}", (0, 0, 0.03 + index * 0.05), 0.07 - index * 0.02, 0.006, "mustard", parent=root,
              segments=12)
    sphere("Pompom", (0, 0, 0.19), 0.025, "red", parent=root)
    return root


def build_corner():
    """Scrappy's corner (docs/scrappy-work.md, Etappe 2): seven stages around
    his charging pad, each a group the game shows when he has built it:
    Stage1 roof, Stage2 gift shelf, Stage3 string lights, Stage4 radio,
    Stage5 hammock, Stage6 flower boxes, Stage7 car-seat sofa. The pad itself
    is the charger model; this sits on top of it (1.5 x 1.5 m)."""
    kit.seed(761)
    root = kit.root("ScrappyCorner")
    stage = group("Stage1", parent=root)
    for index, (x, y, h) in enumerate(((-0.7, 0.72, 1.45), (0.7, 0.72, 1.45), (-0.7, -0.05, 1.3), (0.7, -0.05, 1.3))):
        box(f"Post{index}", (x, y, h / 2), (0.07, 0.07, h), "wood_dark", parent=stage, bevel=0.01)
    roof = box("Roof", (0, 0.35, 1.4), (1.6, 0.95, 0.05), "rust_light", parent=stage, bevel=0.02, rotation=(-10, 0, 0))
    wonk(roof, 1.0)
    for index in range(6):
        box(f"Rib{index}", (-0.65 + index * 0.26, 0.35, 1.43), (0.04, 0.95, 0.03), "rust", parent=stage, bevel=0.0,
            rotation=(-10, 0, 0))
    box("SignBoard", (0, -0.1, 1.2), (0.6, 0.03, 0.16), "cream", parent=stage, bevel=0.01)
    box("SignInk", (0, -0.12, 1.2), (0.44, 0.01, 0.05), "teal", parent=stage, bevel=0.0)
    stage = group("Stage2", parent=root)
    box("ShelfBack", (0, 0.72, 0.55), (1.2, 0.04, 0.6), "wood", parent=stage, bevel=0.01)
    for index, z in enumerate((0.35, 0.65)):
        box(f"Shelf{index}", (0, 0.62, z), (1.2, 0.22, 0.03), "wood_light", parent=stage, bevel=0.005)
    stage = group("Stage3", parent=root)
    colours = ["red", "mustard", "green", "teal", "cream"]
    for side, (x0, y0, x1, y1) in enumerate(((-0.7, -0.05, 0.7, -0.05), (-0.7, -0.05, -0.7, 0.72),
                                             (0.7, -0.05, 0.7, 0.72))):
        for index in range(7):
            t = index / 6.0
            sag = math.sin(t * math.pi) * 0.08
            sphere(f"Bulb{side}{index}", (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 1.25 - sag), 0.03,
                   colours[(index + side) % len(colours)], parent=stage)
    stage = group("Stage4", parent=root)
    box("Stool", (0.55, 0.3, 0.2), (0.25, 0.25, 0.4), "wood_dark", parent=stage, bevel=0.01)
    box("Radio", (0.55, 0.3, 0.5), (0.28, 0.14, 0.18), "plum", parent=stage, bevel=0.02)
    cylinder("Speaker", (0.5, 0.225, 0.5), 0.05, 0.01, "ink", vertices=12, rotation=(90, 0, 0), parent=stage)
    box("Dial", (0.62, 0.225, 0.52), (0.06, 0.01, 0.04), "cream", parent=stage, bevel=0.0)
    cylinder("RadioAntenna", (0.66, 0.32, 0.72), 0.006, 0.28, "steel_light", vertices=6, rotation=(0, 15, 0),
             parent=stage)
    stage = group("Stage5", parent=root)
    box("Hammock", (0, 0.45, 0.55), (1.1, 0.35, 0.05), "teal", parent=stage, bevel=0.02, rotation=(0, 0, 0))
    for side, x in (("L", -0.62), ("R", 0.62)):
        cylinder(f"Rope{side}", (x, 0.55, 0.9), 0.008, 0.6, "cream", vertices=6, rotation=(0, -40 if x < 0 else 40, 0),
                 parent=stage, bevel=0.0)
    box("Pillow", (-0.38, 0.45, 0.6), (0.2, 0.25, 0.06), "cream", parent=stage, bevel=0.02)
    stage = group("Stage6", parent=root)
    for side, x in (("L", -0.6), ("R", 0.6)):
        x = x * 0.75
        torus(f"Tyre{side}", (x, -0.65, 0.08), 0.15, 0.07, "tyre", parent=stage)
        cylinder(f"Soil{side}", (x, -0.65, 0.1), 0.12, 0.04, "soil", vertices=12, parent=stage)
        for index in range(4):
            angle = math.radians(index * 90 + (20 if side == "L" else 60))
            cylinder(f"Stem{side}{index}", (x + math.cos(angle) * 0.05, -0.65 + math.sin(angle) * 0.05, 0.2), 0.006,
                     0.18, "green", vertices=5, parent=stage, bevel=0.0)
            sphere(f"Bloom{side}{index}", (x + math.cos(angle) * 0.05, -0.65 + math.sin(angle) * 0.05, 0.3), 0.03,
                   ["red", "mustard", "cream", "plum"][index], parent=stage)
    stage = group("Stage7", parent=root)
    box("SeatBase", (-0.6, 0.1, 0.18), (0.4, 0.6, 0.2), "ink", parent=stage, bevel=0.04)
    box("SeatCushion", (-0.6, 0.1, 0.32), (0.38, 0.55, 0.08), "red", parent=stage, bevel=0.03)
    box("SeatBack", (-0.78, 0.1, 0.55), (0.1, 0.55, 0.45), "red", parent=stage, bevel=0.04, rotation=(0, -10, 0))
    box("Headrest", (-0.8, 0.1, 0.85), (0.08, 0.25, 0.15), "red", parent=stage, bevel=0.03)
    return root


# --- S5, Etappe 3: projects (docs/scrappy-work.md) --------------------------------

def build_projects():
    """Scrappy's projects beside his bottle-cap tower (docs/scrappy-work.md,
    Etappe 3). Each project grows in phases the game shows one after another:
    Birdhouse1..3 on a pole (left), Soapbox1..4 (middle), Bolt1..5 - the scrap
    dog on a crate while he is being built (right). Origin: the project spot."""
    kit.seed(771)
    root = kit.root("ScrappyProjects")
    # Birdhouse: pole, box, roof with a can chimney.
    phase = group("Birdhouse1", parent=root)
    box("Pole", (-0.9, 0, 0.45), (0.06, 0.06, 0.9), "wood_dark", parent=phase, bevel=0.01)
    box("Floor", (-0.9, 0, 0.92), (0.26, 0.24, 0.03), "wood_light", parent=phase, bevel=0.005)
    phase = group("Birdhouse2", parent=root)
    box("House", (-0.9, 0, 1.03), (0.24, 0.22, 0.2), "wood", parent=phase, bevel=0.01)
    cylinder("Hole", (-0.9, -0.112, 1.05), 0.04, 0.01, "ink", vertices=12, rotation=(90, 0, 0), parent=phase)
    for index, x in enumerate((-0.97, -0.83)):
        rivet(f"Screw{index}", (x, -0.112, 0.97), (90, 0, 0), parent=phase, size=0.02)
    phase = group("Birdhouse3", parent=root)
    for side, angle in (("L", 35), ("R", -35)):
        box(f"Roof{side}", (-0.9 + (-0.07 if side == "L" else 0.07), 0, 1.17), (0.19, 0.3, 0.025), "rust_light",
            parent=phase, bevel=0.005, rotation=(0, angle, 0))
    cylinder("Chimney", (-0.84, 0.05, 1.24), 0.025, 0.08, "steel_light", vertices=10, parent=phase)
    box("Perch", (-0.9, -0.16, 1.0), (0.015, 0.08, 0.015), "wood_dark", parent=phase, bevel=0.0)
    # Soapbox: plank chassis, rims as wheels, pipe steering, a wire seat back.
    phase = group("Soapbox1", parent=root)
    box("Plank", (0.2, 0, 0.16), (0.32, 0.85, 0.04), "wood", parent=phase, bevel=0.01)
    box("Side0", (0.05, 0, 0.24), (0.03, 0.7, 0.14), "wood_light", parent=phase, bevel=0.005)
    box("Side1", (0.35, 0, 0.24), (0.03, 0.7, 0.14), "wood_light", parent=phase, bevel=0.005)
    phase = group("Soapbox2", parent=root)
    for index, (x, y) in enumerate(((0.0, -0.3), (0.4, -0.3), (0.0, 0.3), (0.4, 0.3))):
        cylinder(f"Rim{index}", (x, y, 0.1), 0.1, 0.04, "alu", vertices=14, rotation=(0, 90, 0), parent=phase)
        cylinder(f"Hub{index}", (x, y, 0.1), 0.03, 0.05, "steel", vertices=8, rotation=(0, 90, 0), parent=phase)
    phase = group("Soapbox3", parent=root)
    cylinder("Column", (0.2, -0.3, 0.32), 0.015, 0.28, "copper", vertices=8, rotation=(-30, 0, 0), parent=phase)
    torus("Wheel", (0.2, -0.38, 0.45), 0.08, 0.012, "copper", rotation=(60, 0, 0), parent=phase)
    phase = group("Soapbox4", parent=root)
    box("SeatBack", (0.2, 0.33, 0.36), (0.28, 0.04, 0.22), "red", parent=phase, bevel=0.02)
    box("Number", (0.37, 0.0, 0.26), (0.01, 0.16, 0.1), "cream", parent=phase, bevel=0.0)
    box("NumberInk", (0.38, 0.0, 0.26), (0.005, 0.05, 0.07), "ink", parent=phase, bevel=0.0)
    # Bolt on his workbench crate, growing: body, legs, head, tail, toaster heart.
    box("Crate", (1.2, 0, 0.12), (0.45, 0.35, 0.24), "wood_dark", parent=root, bevel=0.01)
    phase = group("Bolt1", parent=root)
    cylinder("Body", (1.2, 0, 0.38), 0.1, 0.3, "steel_light", vertices=12, rotation=(90, 0, 0), parent=phase)
    phase = group("Bolt2", parent=root)
    for index, (x, y) in enumerate(((1.13, -0.1), (1.27, -0.1), (1.13, 0.1), (1.27, 0.1))):
        cylinder(f"Leg{index}", (x, y, 0.3), 0.02, 0.12, "rust", vertices=6, parent=phase)
    phase = group("Bolt3", parent=root)
    cylinder("Neck", (1.2, -0.17, 0.48), 0.02, 0.1, "copper", vertices=6, parent=phase)
    box("Head", (1.2, -0.23, 0.55), (0.14, 0.16, 0.11), "steel", parent=phase, bevel=0.02)
    phase = group("Bolt4", parent=root)
    cylinder("Tail", (1.2, 0.2, 0.47), 0.012, 0.16, "copper", vertices=6, rotation=(-35, 0, 0), parent=phase)
    for side, x in (("L", 1.15), ("R", 1.25)):
        box(f"Ear{side}", (x, -0.22, 0.63), (0.03, 0.05, 0.07), "rust_light", parent=phase, bevel=0.005)
    phase = group("Bolt5", parent=root)
    box("Toaster", (1.2, 0.0, 0.5), (0.1, 0.08, 0.06), "mustard", parent=phase, bevel=0.01)
    for side, x in (("L", 1.16), ("R", 1.24)):
        sphere(f"Eye{side}", (x, -0.315, 0.57), 0.02, "green", parent=phase)
    return root


def build_bolt():
    """Bolt, the scrap dog Scrappy built (docs/scrappy-work.md, Etappe 3). He
    trots after Scrappy; Head and Tail are groups the game wags. Faces -Y."""
    kit.seed(781)
    root = kit.root("Bolt")
    body = group("Body", parent=root)
    cylinder("Barrel", (0, 0, 0.2), 0.09, 0.28, "steel_light", vertices=12, rotation=(90, 0, 0), parent=body)
    box("Toaster", (0, 0.0, 0.3), (0.1, 0.08, 0.05), "mustard", parent=body, bevel=0.01)
    for index, (x, y) in enumerate(((-0.06, -0.09), (0.06, -0.09), (-0.06, 0.09), (0.06, 0.09))):
        cylinder(f"Leg{index}", (x, y, 0.07), 0.018, 0.14, "rust", vertices=6, parent=body)
        sphere(f"Foot{index}", (x, y, 0.015), 0.025, "ink", parent=body)
    head = group("Head", location=(0, -0.16, 0.3), parent=root)
    cylinder("Neck", (0, 0.01, -0.02), 0.018, 0.08, "copper", vertices=6, parent=head)
    box("Skull", (0, -0.04, 0.04), (0.12, 0.14, 0.1), "steel", parent=head, bevel=0.02)
    box("Snout", (0, -0.13, 0.02), (0.07, 0.06, 0.05), "steel_light", parent=head, bevel=0.01)
    sphere("Nose", (0, -0.165, 0.035), 0.015, "ink", parent=head)
    for side, x in (("L", -0.035), ("R", 0.035)):
        sphere(f"Eye{side}", (x, -0.11, 0.07), 0.016, "green", parent=head)
        box(f"Ear{side}", (x * 1.4, -0.02, 0.11), (0.03, 0.04, 0.07), "rust_light", parent=head, bevel=0.005,
            rotation=(0, -20 if x < 0 else 20, 0))
    tail = group("Tail", location=(0, 0.14, 0.26), parent=root)
    cylinder("Wire", (0, 0.06, 0.05), 0.01, 0.14, "copper", vertices=6, rotation=(-35, 0, 0), parent=tail)
    sphere("Tip", (0, 0.1, 0.11), 0.02, "red", parent=tail)
    return root


ASSETS = {
    "scrappy_projects": (build_projects, {"focus": (0.15, 0, 0.5), "ortho_scale": 2.8}),
    "scrappy_bolt": (build_bolt, {"focus": (0, -0.05, 0.2), "ortho_scale": 0.9}),
    "scrappy_corner": (build_corner, {"focus": (0, 0, 0.6), "ortho_scale": 2.4}),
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
    "scrappy_drive_cart": (build_drive_cart, {"focus": (0, 0, 0.1), "ortho_scale": 0.9}),
    "scrappy_drive_unicycle": (build_drive_unicycle, {"focus": (0, 0, 0.2), "ortho_scale": 0.9}),
    "scrappy_drive_hover": (build_drive_hover, {"focus": (0, 0, 0.12), "ortho_scale": 0.9}),
    "scrappy_body_toolbox": (build_body_toolbox, {"focus": (0, 0, 0.17), "ortho_scale": 0.8}),
    "scrappy_body_barrel": (build_body_barrel, {"focus": (0, 0, 0.23), "ortho_scale": 0.9}),
    "scrappy_body_mailbox": (build_body_mailbox, {"focus": (0, 0, 0.23), "ortho_scale": 0.9}),
    "scrappy_arm_spanner": (build_arm_spanner, {"focus": (0.04, 0, -0.1), "ortho_scale": 0.5}),
    "scrappy_arm_broom": (build_arm_broom, {"focus": (0.04, 0, -0.2), "ortho_scale": 0.7}),
    "scrappy_arm_umbrella": (build_arm_umbrella, {"focus": (0.06, 0, 0.05), "ortho_scale": 0.6}),
    "scrappy_arm_shovel": (build_arm_shovel, {"focus": (0.04, 0, -0.18), "ortho_scale": 0.6}),
    "scrappy_antenna_radar": (build_antenna_radar, {"focus": (0, 0, 0.18), "ortho_scale": 0.5}),
    "scrappy_antenna_hanger": (build_antenna_hanger, {"focus": (0, 0, 0.12), "ortho_scale": 0.5}),
    "scrappy_acc_tophat": (build_acc_tophat, {"focus": (0, 0, 0.08), "ortho_scale": 0.5}),
    "scrappy_acc_scarf": (build_acc_scarf, {"focus": (0, 0, 0), "ortho_scale": 0.5}),
    "scrappy_acc_sunglasses": (build_acc_sunglasses, {"focus": (0, 0, 0), "ortho_scale": 0.4}),
    "scrappy_acc_flower": (build_acc_flower, {"focus": (0, 0, 0.1), "ortho_scale": 0.4}),
    "scrappy_acc_cape": (build_acc_cape, {"focus": (0, 0, -0.1), "ortho_scale": 0.6}),
    "scrappy_acc_partyhat": (build_acc_partyhat, {"focus": (0, 0, 0.1), "ortho_scale": 0.4}),
}
