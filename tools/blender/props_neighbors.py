"""The neighbours (docs/neighbors.md): Benno from the garage, Mrs Pohl and
Lotte (9). Phase 6 (T6) redrew them in the style of the player and the staff
(props_people.py): round limbs, faces with eyes and brows, stitched clothes.
Same pivoted groups as before (LegL/LegR, Torso with Head, ArmL/ArmR, optional
Basket with BasketFill) and the same heights, so PlayerAnimator moves them
unchanged. Face -Y (Godot +Z).
"""
import math

import kit
from kit import box, cylinder, group, patch, sphere, torus
from people import boot, cuff, face, hand, limb, neck, smooth, stitches, torso_shape, _squash
from props_people import _basket_wicker, _front


def _on_skull(x, z, radius, depth=1.0, lift=0.002):
    """Y of a point on the front of a head sphere (centre y -0.01), a hair in front."""
    inside = max(radius * radius - x * x - z * z, 0.0)
    return -0.01 - math.sqrt(inside) * depth - lift


# --- Benno ---------------------------------------------------------------------------

def _benno_front(z):
    """Front of Benno's overall at x = 0: the body cone or the belly, whichever sticks out."""
    body = -(0.25 + 0.02 * z) * 0.78
    lift = (z - 0.2) / 0.2185
    belly = -0.07 - 0.1955 * math.sqrt(1.0 - lift * lift) if abs(lift) < 1.0 else 0.0
    return min(body, belly)


def build_benno():
    """Benno, the old mechanic: oily blue overall with a zip and a name tag,
    flat cap, big grey moustache, a red rag in his back pocket and a belly that
    has seen many sausages. Height about 1.6 m."""
    kit.seed(301)
    root = kit.root("BennoModel")
    hip_z = 0.6
    for side, x in (("L", -0.13), ("R", 0.13)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        boot(f"Boot{side}", leg, hip_z, colour="wood_dark", toe="ink", laces="sand", size=1.08)
        limb(f"Trouser{side}", leg, (0, 0, -0.02), (0, 0, 0.21 - hip_z), 0.105, 0.09, "steel")
        cuff(f"TrouserCuff{side}", leg, (0, 0, 0.24 - hip_z), 0.095, "steel")
        if side == "R":
            patch("OilStain", (0.01, -0.093, 0.32 - hip_z), (0.08, 0.1), "ink", parent=leg, rivets=0)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape("Body", torso, 0.0, 0.5, 0.25, 0.26, "steel", depth_scale=0.78)
    _squash(sphere("Belly", (0, -0.07, 0.2), 0.23, "steel", segments=16, rings=10, parent=torso), 1.05, 0.85, 0.95)
    for index in range(10):
        z = 0.07 + index * 0.042
        box(f"Zip{index}", (0, _benno_front(z) - 0.003, z), (0.026, 0.012, 0.046), "steel_light", parent=torso,
            bevel=0.003)
    box("ZipPull", (0, _benno_front(0.43) - 0.012, 0.43), (0.022, 0.008, 0.045), "brass", parent=torso, bevel=0.004)
    # Pocket with a screwdriver on the left, the name tag on the right; both turned to the curve.
    box("ChestPocket", (-0.12, -0.182, 0.39), (0.12, 0.012, 0.1), "steel_light", parent=torso, bevel=0.01,
        rotation=(0, 0, -22))
    stitches("PocketSeam", torso, (-0.165, -0.172, 0.435), (-0.075, -0.208, 0.435), 4, colour="cream", size=0.007)
    cylinder("Screwdriver", (-0.1, -0.19, 0.47), 0.012, 0.12, "red", vertices=6, parent=torso)
    cylinder("ScrewdriverTip", (-0.1, -0.19, 0.545), 0.005, 0.04, "steel_light", vertices=6, parent=torso)
    box("NameTag", (0.12, -0.181, 0.4), (0.11, 0.01, 0.05), "cream", parent=torso, bevel=0.004, rotation=(0, 0, 22))
    box("NameInk", (0.12, -0.187, 0.4), (0.07, 0.004, 0.012), "red", parent=torso, bevel=0.0, rotation=(0, 0, 22))
    _squash(cylinder("Belt", (0, -0.005, 0.04), 0.258, 0.06, "ink", vertices=20, bevel=0.012, parent=torso),
            1.0, 0.8, 1.0)
    box("Buckle", (0, -0.222, 0.04), (0.08, 0.02, 0.05), "steel_light", parent=torso, bevel=0.01)
    box("BackPocket", (0.12, 0.178, 0.12), (0.12, 0.012, 0.1), "steel_light", parent=torso, bevel=0.008,
        rotation=(0, 0, -22))
    box("Rag", (0.13, 0.19, 0.19), (0.07, 0.014, 0.11), "red", parent=torso, bevel=0.01, rotation=(0, 14, -22))
    for side, x in (("L", -0.065), ("R", 0.065)):
        box(f"Collar{side}", (x, -0.155, 0.52), (0.1, 0.06, 0.03), "steel_light", parent=torso, bevel=0.01,
            rotation=(-30, 25 if side == "L" else -25, 0))
    shoulder_z = 0.48
    for side, x, angle in (("L", -0.31, 8), ("R", 0.31, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        limb(f"Sleeve{side}", arm, (0, 0, 0.0), (0, 0, -0.22), 0.082, 0.074, "steel")
        cuff(f"Roll{side}", arm, (0, 0, -0.23), 0.08, "steel", height=0.06)
        limb(f"Forearm{side}", arm, (0, 0, -0.24), (0, 0, -0.38), 0.06, 0.054, "skin")
        hand(f"Hand{side}", arm, -0.43, side, size=0.064)
    neck(torso, 0.48, length=0.08, radius=0.072)
    head = group("Head", location=(0, 0, 0.56), parent=torso)
    centre = 0.2
    smooth(sphere("Skull", (0, -0.01, centre), 0.21, "skin", segments=18, rings=12, parent=head,
                  scale=(1.05, 0.95, 1.0)))
    face(head, centre, 0.21, eye_gap=0.075, eye_size=0.03, brow="cream", brow_tilt=(10, -10), mouth="smile",
         nose_size=0.055)
    for side, x in (("L", -0.11), ("R", 0.11)):
        sphere(f"Cheek{side}", (x, -0.176, centre - 0.04), 0.03, "rust_light", segments=8, rings=5, parent=head,
               scale=(1.0, 0.4, 0.7))
    # The moustache is his pride: two big grey curls under the nose.
    for side, x in (("L", -0.055), ("R", 0.055)):
        _squash(sphere(f"Moustache{side}", (x, -0.205, centre - 0.055), 0.06, "cream", segments=12, rings=7,
                       parent=head), 1.35, 0.62, 0.55)
        _squash(sphere(f"SideHair{side}", (x * 3.1, 0.07, centre + 0.03), 0.07, "cream", segments=10, rings=6,
                       parent=head), 0.7, 1.1, 1.1)
    # Flat cap: a soft crown sitting above the brows, a short peak and a button.
    _squash(sphere("Cap", (0, 0.02, centre + 0.16), 0.226, "wood_dark", segments=18, rings=10, parent=head),
            1.04, 1.085, 0.42)
    _squash(cylinder("CapPeak", (0, -0.2, centre + 0.12), 0.12, 0.025, "wood_dark", vertices=16, bevel=0.008,
                     parent=head, rotation=(-10, 0, 0)), 1.05, 0.55, 1.0)
    sphere("CapButton", (0, 0.02, centre + 0.255), 0.02, "wood", parent=head)
    return root


# --- Mrs Pohl ------------------------------------------------------------------------

def build_pohl():
    """Mrs Pohl: retired, a hand-knitted moss cardigan with wooden buttons, a
    plum skirt, white curls, round brass glasses and the wicker basket on her
    back (her cellar never ends). Height about 1.55 m."""
    kit.seed(302)
    root = kit.root("PohlModel")
    hip_z = 0.58
    for side, x in (("L", -0.095), ("R", 0.095)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"ShoeSole{side}", (0, -0.035, 0.015 - hip_z), (0.13, 0.24, 0.03), "wood_dark", parent=leg, bevel=0.01)
        box(f"Shoe{side}", (0, -0.02, 0.06 - hip_z), (0.12, 0.2, 0.08), "plum", parent=leg, bevel=0.035)
        _squash(sphere(f"ShoeToe{side}", (0, -0.1, 0.05 - hip_z), 0.06, "plum", segments=10, rings=6, parent=leg),
                1.0, 1.0, 0.7)
        box(f"ShoeStrap{side}", (0, -0.05, 0.1 - hip_z), (0.125, 0.03, 0.014), "wood_dark", parent=leg, bevel=0.005)
        limb(f"Stocking{side}", leg, (0, 0, -0.08), (0, 0, 0.09 - hip_z), 0.07, 0.055, "sand")
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    # Skirt: a soft bell from the waist to below the knee, with a darker hem.
    _squash(cylinder("Skirt", (0, 0, -0.1), 0.27, 0.36, "plum", vertices=20, radius_top=0.21, bevel=0.02,
                     parent=torso), 1.0, 0.82, 1.0)
    _squash(cylinder("Hem", (0, 0, -0.265), 0.276, 0.03, "wood", vertices=20, bevel=0.008, parent=torso),
            1.0, 0.82, 1.0)
    torso_shape("Body", torso, 0.06, 0.46, 0.22, 0.22, "moss", depth_scale=0.75)
    box("Blouse", (0, -0.16, 0.38), (0.1, 0.02, 0.14), "cream", parent=torso, bevel=0.015)
    for side, x in (("L", -0.05), ("R", 0.05)):
        box(f"Collar{side}", (x, -0.14, 0.46), (0.09, 0.07, 0.025), "cream", parent=torso, bevel=0.01,
            rotation=(-30, 30 if side == "L" else -30, 0))
    for index in range(4):
        cylinder(f"Button{index}", (0.0, -0.172, 0.1 + index * 0.08), 0.016, 0.012, "wood_dark", vertices=8,
                 parent=torso, rotation=(90, 0, 0))
    for side, x in (("L", -0.1), ("R", 0.1)):
        stitches(f"Knit{side}", torso, (x, -0.151, 0.12), (x, -0.151, 0.34), 5, colour="green", size=0.008)
    _squash(sphere("Brooch", (-0.1, -0.152, 0.38), 0.025, "brass", segments=8, rings=5, parent=torso), 1.0, 0.5, 1.0)
    sphere("BroochStone", (-0.1, -0.163, 0.38), 0.011, "red", segments=6, rings=4, parent=torso)
    box("Pocket", (-0.12, -0.142, 0.15), (0.1, 0.012, 0.08), "green", parent=torso, bevel=0.008,
        rotation=(0, 0, -26))
    cylinder("Hanky", (-0.12, -0.142, 0.2), 0.02, 0.05, "cream", vertices=6, parent=torso)
    for side, x in (("L", -0.11), ("R", 0.11)):
        box(f"BasketStrap{side}", (x, -0.147, 0.37), (0.035, 0.015, 0.17), "wood_dark", parent=torso, bevel=0.006,
            rotation=(0, 18 if side == "L" else -18, 0))
    shoulder_z = 0.44
    for side, x, angle in (("L", -0.265, 8), ("R", 0.265, -8)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        limb(f"Sleeve{side}", arm, (0, 0, 0.0), (0, 0, -0.32), 0.07, 0.062, "moss")
        cuff(f"Cuff{side}", arm, (0, 0, -0.33), 0.066, "cream", height=0.04)
        hand(f"Hand{side}", arm, -0.39, side, size=0.055)
    neck(torso, 0.44, length=0.1, radius=0.058)
    head = group("Head", location=(0, 0, 0.54), parent=torso)
    centre = 0.18
    smooth(sphere("Skull", (0, -0.01, centre), 0.19, "skin", segments=18, rings=12, parent=head,
                  scale=(1.0, 0.95, 1.02)))
    face(head, centre, 0.19, eye_gap=0.068, eye_size=0.026, brow="cream", brow_tilt=(-8, 8), mouth="smile",
         nose_size=0.04)
    for side, x in (("L", -0.1), ("R", 0.1)):
        sphere(f"Cheek{side}", (x, -0.158, centre - 0.04), 0.03, "rust_light", segments=8, rings=5, parent=head,
               scale=(1.0, 0.4, 0.7))
    # Round brass glasses.
    for side, x in (("L", -0.068), ("R", 0.068)):
        torus(f"Glasses{side}", (x, -0.19, centre + 0.035), 0.045, 0.007, "brass", parent=head, rotation=(90, 0, 0),
              segments=16)
    box("Bridge", (0, -0.192, centre + 0.04), (0.05, 0.008, 0.008), "brass", parent=head, bevel=0.0)
    # White curls all round.
    curls = [(0, 0.03, 0.16), (-0.1, 0.0, 0.13), (0.1, 0.0, 0.13), (-0.16, 0.04, 0.05), (0.16, 0.04, 0.05),
             (0, 0.13, 0.1), (-0.09, 0.11, 0.15), (0.09, 0.11, 0.15), (-0.12, 0.12, 0.02), (0.12, 0.12, 0.02),
             (0, 0.16, 0.0), (-0.05, -0.08, 0.17), (0.05, -0.08, 0.17)]
    for index, (x, y, z) in enumerate(curls):
        smooth(sphere(f"Curl{index}", (x, y, centre + z), 0.085 if index < 11 else 0.06, "paper", segments=10,
                      rings=6, parent=head))
    basket = group("Basket", location=(0, 0.24, 0.3), parent=torso)
    _basket_wicker(basket, width=0.36, depth=0.22, height=0.32)
    fill = group("BasketFill", location=(0, 0.0, -0.08), parent=basket)
    box("Cloth", (0, 0, 0.27), (0.3, 0.18, 0.06), "red", parent=fill, bevel=0.025)
    for index in range(3):
        box(f"Check{index}", (-0.1 + index * 0.1, 0.0, 0.301), (0.03, 0.18, 0.004), "cream", parent=fill,
            bevel=0.0)
    cylinder("Jar", (0.07, 0.0, 0.32), 0.05, 0.12, "glass", vertices=12, parent=fill)
    cylinder("JarLid", (0.07, 0.0, 0.39), 0.053, 0.025, "red", vertices=12, parent=fill)
    cylinder("Bottle", (-0.08, 0.02, 0.35), 0.035, 0.18, "green", vertices=10, parent=fill)
    cylinder("BottleNeck", (-0.08, 0.02, 0.47), 0.014, 0.07, "green", vertices=8, parent=fill)
    return root


# --- Lotte ---------------------------------------------------------------------------

def build_lotte():
    """Lotte, nine: red dungaree shorts over a striped mustard shirt, copper
    pigtails with teal ties, freckles, a plaster on the knee, velcro sneakers
    and a backpack full of cans 'for the robot'. Height about 1.2 m, with a big
    head like children have."""
    kit.seed(303)
    root = kit.root("LotteModel")
    hip_z = 0.42
    for side, x in (("L", -0.08), ("R", 0.08)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        box(f"Sole{side}", (0, -0.03, 0.012 - hip_z), (0.125, 0.21, 0.024), "cream", parent=leg, bevel=0.01)
        box(f"Sneaker{side}", (0, -0.015, 0.06 - hip_z), (0.11, 0.17, 0.08), "teal", parent=leg, bevel=0.035)
        _squash(sphere(f"SneakerToe{side}", (0, -0.085, 0.045 - hip_z), 0.055, "teal", segments=10, rings=6,
                       parent=leg), 1.0, 1.0, 0.7)
        box(f"Velcro{side}", (0, -0.04, 0.1 - hip_z), (0.115, 0.04, 0.012), "cream", parent=leg, bevel=0.004)
        limb(f"Sock{side}", leg, (0, 0, 0.16 - hip_z), (0, 0, 0.08 - hip_z), 0.047, 0.047, "cream")
        cuff(f"SockStripe{side}", leg, (0, 0, 0.15 - hip_z), 0.05, "teal", height=0.02)
        limb(f"Shin{side}", leg, (0, 0, -0.12), (0, 0, 0.15 - hip_z), 0.05, 0.043, "skin")
        limb(f"Shorts{side}", leg, (0, 0, -0.02), (0, 0, -0.15), 0.08, 0.075, "red")
        cuff(f"ShortsHem{side}", leg, (0, 0, -0.15), 0.078, "red", height=0.03)
        if side == "L":
            y = -0.043 * 0.9 - 0.004
            box("Plaster", (0, y, -0.2), (0.055, 0.008, 0.026), "sand", parent=leg, bevel=0.0, rotation=(0, 15, 0))
            box("PlasterPad", (0, y - 0.004, -0.2), (0.02, 0.004, 0.018), "cream", parent=leg, bevel=0.0,
                rotation=(0, 15, 0))
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape("Body", torso, 0.0, 0.36, 0.16, 0.16, "mustard", depth_scale=0.75)
    for index in range(3):
        _squash(cylinder(f"Stripe{index}", (0, 0, 0.17 + index * 0.07), 0.163, 0.022, "cream", vertices=18,
                         bevel=0.0, parent=torso), 1.0, 0.76, 1.0)
    _squash(cylinder("Pants", (0, 0, 0.05), 0.168, 0.12, "red", vertices=18, bevel=0.03, parent=torso),
            1.0, 0.8, 1.0)
    box("Bib", (0, -0.115, 0.18), (0.18, 0.04, 0.18), "red", parent=torso, bevel=0.015)
    for side, x in (("L", -0.07), ("R", 0.07)):
        box(f"StrapFront{side}", (x, -0.105, 0.32), (0.035, 0.03, 0.1), "red", parent=torso, bevel=0.008)
        box(f"StrapBack{side}", (x, 0.105, 0.28), (0.035, 0.03, 0.18), "red", parent=torso, bevel=0.008)
        cylinder(f"StrapButton{side}", (x, -0.138, 0.265), 0.014, 0.01, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
        box(f"BagStrap{side}", (x * 1.75, -0.083, 0.26), (0.03, 0.015, 0.14), "plum", parent=torso, bevel=0.005)
    patch("Heart", (0, -0.142, 0.17), (0.06, 0.05), "mustard", parent=torso, rivets=0)
    shoulder_z = 0.34
    for side, x, angle in (("L", -0.19, 10), ("R", 0.19, -10)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        limb(f"Sleeve{side}", arm, (0, 0, 0.0), (0, 0, -0.1), 0.058, 0.054, "mustard")
        cuff(f"SleeveCuff{side}", arm, (0, 0, -0.105), 0.056, "cream", height=0.03)
        limb(f"Forearm{side}", arm, (0, 0, -0.11), (0, 0, -0.22), 0.042, 0.038, "skin")
        hand(f"Hand{side}", arm, -0.26, side, size=0.045)
    neck(torso, 0.34, length=0.06, radius=0.05)
    head = group("Head", location=(0, 0, 0.42), parent=torso)
    centre = 0.14
    smooth(sphere("Skull", (0, -0.01, centre), 0.19, "skin", segments=18, rings=12, parent=head))
    face(head, centre, 0.19, eye_gap=0.07, eye_size=0.034, brow="copper", brow_tilt=(-6, 6), mouth="grin",
         nose_size=0.034)
    for index, (x, z) in enumerate(((-0.1, -0.03), (-0.08, -0.05), (-0.12, -0.055), (0.1, -0.03), (0.08, -0.05),
                                    (0.12, -0.055))):
        sphere(f"Freckle{index}", (x, _on_skull(x, z, 0.19), centre + z), 0.009, "rust_light", segments=6, rings=4,
               parent=head)
    _squash(sphere("Hair", (0, 0.03, centre + 0.06), 0.2, "copper", segments=18, rings=10, parent=head),
            1.05, 1.05, 0.86)
    for index, x in enumerate((-0.08, 0.0, 0.08)):
        _squash(sphere(f"Bang{index}", (x, _on_skull(x, 0.125, 0.19, lift=-0.025), centre + 0.125), 0.055, "copper",
                       segments=10, rings=6, parent=head), 1.2, 0.6, 0.7)
    for side, x in (("L", -1), ("R", 1)):
        torus(f"Tie{side}", (x * 0.2, 0.04, centre), 0.03, 0.012, "teal", parent=head, rotation=(0, 90, 0))
        # The pigtail hangs down and a little outwards; its parts sit on that line
        # (no group of its own, so the head stays one mesh).
        def along(distance, x=x):
            return (x * (0.215 + distance * 0.5), 0.05, centre - 0.01 - distance * 0.866)
        for index in range(3):
            smooth(sphere(f"Plait{side}{index}", along(0.03 + index * 0.055), 0.04 - index * 0.004, "copper",
                          segments=10, rings=6, parent=head))
        sphere(f"TipTie{side}", along(0.18), 0.018, "teal", segments=6, rings=4, parent=head)
        smooth(sphere(f"Tuft{side}", along(0.21), 0.026, "copper", segments=8, rings=5, parent=head))
    basket = group("Basket", location=(0, 0.16, 0.22), parent=torso)
    box("Backpack", (0, 0.02, 0.0), (0.26, 0.14, 0.28), "teal", parent=basket, bevel=0.05)
    box("Flap", (0, 0.025, 0.11), (0.27, 0.15, 0.08), "plum", parent=basket, bevel=0.03)
    box("FrontPocket", (0, 0.1, -0.04), (0.18, 0.03, 0.12), "plum", parent=basket, bevel=0.02)
    _squash(sphere("Badge", (0.07, 0.118, -0.02), 0.025, "mustard", segments=8, rings=5, parent=basket),
            1.0, 0.4, 1.0)
    fill = group("BasketFill", location=(0, 0.02, 0.0), parent=basket)
    cylinder("Can", (0.05, 0, 0.18), 0.04, 0.1, "alu", vertices=12, parent=fill)
    cylinder("CanTwo", (-0.05, 0.01, 0.17), 0.035, 0.08, "red", vertices=12, parent=fill, rotation=(0, 12, 0))
    return root


def build_repair_box():
    """Benno's repair box at the gate (end of his story): an open wooden crate
    on two bricks, a hand-painted board 'Benno repariert' on a stake and a
    broken radio waiting inside. Front faces -Y."""
    kit.seed(304)
    root = kit.root("RepairBox")
    for side, x in (("L", -0.28), ("R", 0.28)):
        box(f"Brick{side}", (x, 0, 0.05), (0.18, 0.4, 0.1), "rust_light", parent=root, bevel=0.01, jitter=0.004)
    box("Floor", (0, 0, 0.12), (0.8, 0.5, 0.04), "wood_dark", parent=root, bevel=0.01)
    for index, z in enumerate((0.2, 0.33)):
        box(f"Front{index}", (0, -0.24, z), (0.8, 0.03, 0.11), "wood_light", parent=root, bevel=0.01, jitter=0.004)
        box(f"Back{index}", (0, 0.24, z), (0.8, 0.03, 0.11), "wood", parent=root, bevel=0.01, jitter=0.004)
        box(f"SideL{index}", (-0.39, 0, z), (0.03, 0.46, 0.11), "wood", parent=root, bevel=0.01)
        box(f"SideR{index}", (0.39, 0, z), (0.03, 0.46, 0.11), "wood", parent=root, bevel=0.01)
    box("Radio", (-0.12, 0.02, 0.27), (0.3, 0.16, 0.2), "mustard", parent=root, bevel=0.03, rotation=(0, 0, 12))
    cylinder("Speaker", (-0.17, -0.07, 0.28), 0.055, 0.02, "ink", vertices=12, parent=root, rotation=(90, 0, 12))
    cylinder("Antenna", (-0.02, 0.05, 0.47), 0.008, 0.26, "steel_light", vertices=6, parent=root, rotation=(0, 28, 0))
    box("Toaster", (0.2, 0.04, 0.24), (0.2, 0.14, 0.16), "steel_light", parent=root, bevel=0.03)
    cylinder("Stake", (0.3, 0.3, 0.5), 0.025, 1.0, "wood_dark", vertices=6, parent=root)
    box("Board", (0.3, 0.27, 0.86), (0.5, 0.03, 0.26), "cream", parent=root, bevel=0.02)
    box("Stripe", (0.3, 0.255, 0.955), (0.44, 0.01, 0.022), "red", parent=root, bevel=0.0)
    return root


ASSETS = {
    "repair_box": (build_repair_box, {"focus": (0, 0, 0.4), "ortho_scale": 1.6}),
    "benno_model": (_front(build_benno), {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "pohl_model": (_front(build_pohl), {"focus": (0, 0, 0.8), "ortho_scale": 2.2}),
    "lotte_model": (_front(build_lotte), {"focus": (0, 0, 0.6), "ortho_scale": 1.8}),
}
