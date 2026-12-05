"""The people in more detail (05.12.2026: "schönere Modelle" for the player and
the staff, in the existing style). Same pivot groups as before - LegL/LegR,
Torso with Head, ArmL/ArmR, Basket with BasketFill - and the same heights, so
PlayerAnimator moves them unchanged. Models face -Y (Godot +Z).
"""
import math
import os

import kit
from kit import box, cylinder, group, patch, sphere, torus
from people import (boot, cuff, face, glove, hand, limb, neck, smooth, sneaker, stitches, straps, torso_shape,
                    _squash)


def _basket_wicker(parent, width=0.42, depth=0.24, height=0.5):
    """A woven basket: staves, bands and a thick rim."""
    box("BasketBody", (0, 0, 0), (width, depth, height), "wood_light", parent=parent, bevel=0.06, jitter=0.006)
    for index in range(6):
        x = -width / 2 + 0.04 + index * (width - 0.08) / 5
        cylinder(f"Stave{index}", (x, depth / 2 + 0.005, 0), 0.014, height * 0.96, "wood", vertices=6, bevel=0.0,
                 parent=parent)
    for index in range(4):
        box(f"Weave{index}", (0, depth / 2 + 0.012, -height * 0.36 + index * height * 0.24),
            (width + 0.02, 0.02, 0.035), "wood_dark" if index % 2 else "wood", parent=parent, bevel=0.01)
    _squash(torus("BasketRim", (0, 0, height / 2 + 0.01), width * 0.58, 0.028, "wood_dark", parent=parent),
            1.0, depth / width * 1.25, 1.0)


def _basket_fill(parent):
    fill = group("BasketFill", location=(0, 0, -0.2), parent=parent)
    box("FillCore", (0, 0, 0.25), (0.36, 0.18, 0.5), "rust", parent=fill, bevel=0.04)
    cylinder("FillPipe", (0.08, 0.02, 0.55), 0.035, 0.4, "teal", vertices=8, parent=fill, rotation=(12, -18, 0))
    box("FillSheet", (-0.1, -0.02, 0.5), (0.18, 0.04, 0.24), "steel", parent=fill, rotation=(0, 16, 0), bevel=0.01)
    torus("FillWire", (0.0, 0.0, 0.52), 0.08, 0.018, "rust_light", parent=fill, rotation=(70, 0, 0))
    return fill


# --- The player --------------------------------------------------------------------

def build_player():
    """The yard's new owner: rust coveralls with rolled sleeves over a cream
    shirt, teal cap, a red rag in the back pocket, sturdy boots, big gloves and
    Walt's wicker basket on the back. Height about 1.7 m."""
    kit.seed(111)
    root = kit.root("PlayerModel")
    hip_z = 0.55
    for side, x in (("L", -0.12), ("R", 0.12)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        boot(f"Boot{side}", leg, hip_z, colour="wood_dark", toe="ink", laces="mustard")
        limb(f"Trouser{side}", leg, (0, 0, -0.02), (0, 0, 0.2 - hip_z), 0.095, 0.08, "rust_light")
        cuff(f"TrouserCuff{side}", leg, (0, 0, 0.23 - hip_z), 0.088, "rust")
        if side == "L":
            patch("KneePatch", (0, -0.085, 0.36 - hip_z), (0.1, 0.1), "teal", parent=leg, rivets=0)
            stitches("KneeStitch", leg, (-0.05, -0.092, 0.415 - hip_z), (0.05, -0.092, 0.415 - hip_z), 4)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape("Body", torso, 0.0, 0.5, 0.21, 0.25, "rust_light")
    box("Belt", (0, 0, 0.03), (0.44, 0.34, 0.06), "wood_dark", parent=torso, bevel=0.02)
    box("Buckle", (0, -0.17, 0.03), (0.07, 0.02, 0.05), "brass", parent=torso, bevel=0.01)
    # Bib with a pocket, a pencil and the zip.
    box("Bib", (0, -0.165, 0.27), (0.26, 0.03, 0.24), "rust", parent=torso, bevel=0.02)
    box("Pocket", (0.05, -0.183, 0.27), (0.1, 0.012, 0.08), "rust_light", parent=torso, bevel=0.008)
    cylinder("Pencil", (0.08, -0.188, 0.33), 0.01, 0.1, "mustard", vertices=6, parent=torso, rotation=(0, 10, 0))
    stitches("BibSeam", torso, (-0.12, -0.182, 0.17), (-0.12, -0.182, 0.37), 4, colour="wood_dark")
    straps(torso, 0.36, 0.5, 0.12, "rust")
    for side, x in (("L", -0.12), ("R", 0.12)):
        cylinder(f"StrapButton{side}", (x, -0.185, 0.39), 0.018, 0.012, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
    # Shirt collar and the red rag in the back pocket.
    for side, x, angle in (("L", -0.06, 25), ("R", 0.06, -25)):
        box(f"Collar{side}", (x, -0.12, 0.5), (0.1, 0.06, 0.03), "cream", parent=torso, bevel=0.01,
            rotation=(-30, angle, 0))
    box("BackPocket", (0.1, 0.175, 0.1), (0.12, 0.015, 0.1), "rust", parent=torso, bevel=0.008)
    box("Rag", (0.12, 0.19, 0.04), (0.08, 0.015, 0.16), "red", parent=torso, bevel=0.01, rotation=(0, 8, 0))
    shoulder_z = 0.47
    for side, x, angle in (("L", -0.29, 10), ("R", 0.29, -10)):
        arm = group(f"Arm{side}", location=(x, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        limb(f"Sleeve{side}", arm, (0, 0, 0.0), (0, 0, -0.2), 0.075, 0.068, "cream")
        cuff(f"Roll{side}", arm, (0, 0, -0.21), 0.075, "cream", height=0.06)
        limb(f"Forearm{side}", arm, (0, 0, -0.22), (0, 0, -0.36), 0.056, 0.05, "skin")
        glove(f"Glove{side}", arm, -0.43, "mustard", side, size=0.085, cuff_colour="wood_light")
    neck(torso, 0.48, length=0.09, radius=0.07)
    head = group("Head", location=(0, 0, 0.55), parent=torso)
    centre = 0.2
    smooth(sphere("Skull", (0, -0.01, centre), 0.22, "skin", segments=18, rings=12, parent=head,
                  scale=(1.0, 0.95, 1.0)))
    face(head, centre - 0.02, 0.22, eye_gap=0.08, eye_size=0.034, brow="wood_dark", mouth="smile", nose_size=0.05)
    # Bushy moustache in two curls, sideburns under the cap.
    for side, x, angle in (("L", -0.04, -14), ("R", 0.04, 14)):
        _squash(sphere(f"Moustache{side}", (x, -0.215, centre - 0.055), 0.045, "wood_dark", segments=10, rings=6,
                       parent=head), 1.2, 0.6, 0.55)
        box(f"Sideburn{side}", (x * 5.0, -0.06, centre + 0.03), (0.03, 0.08, 0.09), "wood_dark", parent=head,
            bevel=0.012)
    # Cap: dome, band, button and a curved visor.
    _squash(sphere("Cap", (0, 0.01, centre + 0.14), 0.228, "teal", segments=18, rings=10, parent=head),
            1.0, 1.0, 0.6)
    _squash(cylinder("CapBand", (0, 0.01, centre + 0.12), 0.224, 0.04, "teal", vertices=18, bevel=0.01,
                     parent=head), 1.0, 0.98, 1.0)
    sphere("CapButton", (0, 0.01, centre + 0.275), 0.022, "mustard", parent=head)
    _squash(cylinder("Visor", (0, -0.25, centre + 0.115), 0.15, 0.022, "teal", vertices=16, bevel=0.008,
                     parent=head, rotation=(-14, 0, 0)), 1.0, 0.68, 1.0)
    box("CapPatch", (0.1, -0.16, centre + 0.2), (0.08, 0.06, 0.02), "mustard", parent=head,
        rotation=(-40, 0, 20), bevel=0.005)
    cylinder("EarPencil", (0.22, -0.04, centre + 0.04), 0.012, 0.16, "mustard", vertices=6, parent=head,
             rotation=(0, 70, 20))
    basket = group("Basket", location=(0, 0.27, 0.36), parent=torso)
    _basket_wicker(basket)
    for side, x in (("L", -0.14), ("R", 0.14)):
        box(f"BasketStrap{side}", (x, -0.1, 0.12), (0.04, 0.2, 0.03), "wood_dark", parent=basket, bevel=0.008,
            rotation=(-40, 0, 0))
    _basket_fill(basket)
    return root



def _back_frame(basket, height, colour="steel", x_gap=0.18):
    """Two posts of a carrying frame and the straps forward over the shoulders."""
    for side, x in (("L", -x_gap), ("R", x_gap)):
        cylinder(f"Frame{side}", (x, 0.0, 0.0), 0.022, height, colour, vertices=8, bevel=0.0, parent=basket)
        sphere(f"FrameCap{side}", (x, 0.0, height / 2), 0.03, colour, segments=8, rings=5, parent=basket)
        box(f"BasketStrap{side}", (x * 0.75, -0.1, 0.14), (0.04, 0.2, 0.03), "wood_dark", parent=basket,
            bevel=0.008, rotation=(-40, 0, 0))


def _tote(basket, body, rim, label="cream"):
    """A steel tote with a rolled rim, ribs, a label and two side handles."""
    box("ToteBody", (0, 0.04, -0.03), (0.4, 0.25, 0.32), body, parent=basket, bevel=0.04)
    box("ToteRim", (0, 0.04, 0.14), (0.43, 0.28, 0.035), rim, parent=basket, bevel=0.014)
    for index in range(2):
        box(f"ToteRib{index}", (0, 0.168, -0.11 + index * 0.1), (0.41, 0.012, 0.025), rim, parent=basket,
            bevel=0.005)
    box("ToteLabel", (0.06, 0.172, 0.02), (0.14, 0.005, 0.06), label, parent=basket, bevel=0.0)
    for side, x in (("L", -0.215), ("R", 0.215)):
        _squash(torus(f"ToteHandle{side}", (x, 0.04, 0.06), 0.04, 0.01, "ink", parent=basket,
                      rotation=(0, 90, 0)), 1.0, 1.0, 0.8)


def _tote_fill(basket, core="steel", pipe="copper"):
    fill = group("BasketFill", location=(0, 0.04, -0.12), parent=basket)
    box("FillCore", (0, 0, 0.2), (0.34, 0.2, 0.38), core, parent=fill, bevel=0.04)
    cylinder("FillPipe", (0.07, 0.02, 0.44), 0.03, 0.32, pipe, vertices=8, parent=fill, rotation=(12, -20, 0))
    torus("FillWire", (-0.06, 0.0, 0.42), 0.07, 0.016, "rust_light", parent=fill, rotation=(70, 0, 0))
    box("FillSheet", (-0.09, -0.03, 0.4), (0.14, 0.03, 0.18), "steel_light", parent=fill, rotation=(0, -14, 0),
        bevel=0.01)
    return fill


def _overall_legs(root, hip_z, trousers, boots="ink", toe="steel", laces="cream", patch_colour=None, cuff_colour=None,
                  x_gap=0.12, radius=0.1):
    for side, x in (("L", -x_gap), ("R", x_gap)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        boot(f"Boot{side}", leg, hip_z, colour=boots, toe=toe, laces=laces, size=1.05)
        limb(f"Trouser{side}", leg, (0, 0, -0.02), (0, 0, 0.21 - hip_z), radius, radius * 0.85, trousers)
        cuff(f"TrouserCuff{side}", leg, (0, 0, 0.24 - hip_z), radius * 0.92, cuff_colour or trousers)
        if side == "L" and patch_colour:
            patch("KneePatch", (0, -radius * 0.9, 0.38 - hip_z), (0.1, 0.09), patch_colour, parent=leg, rivets=2)
            stitches("KneeStitch", leg, (-0.05, -radius * 0.9 - 0.008, 0.43 - hip_z),
                     (0.05, -radius * 0.9 - 0.008, 0.43 - hip_z), 4, colour="cream")


def _bib_overalls(torso, colour, shirt, pocket_colour=None):
    """Shirt body with bib overalls on top: bib, straps, buttons, belt."""
    torso_shape("Body", torso, 0.0, 0.5, 0.22, 0.25, shirt)
    box("Waist", (0, 0.0, 0.1), (0.45, 0.33, 0.2), colour, parent=torso, bevel=0.07)
    box("Bib", (0, -0.165, 0.27), (0.28, 0.035, 0.26), colour, parent=torso, bevel=0.025)
    box("BibPocket", (0, -0.186, 0.3), (0.15, 0.012, 0.11), pocket_colour or colour, parent=torso, bevel=0.01)
    stitches("PocketSeam", torso, (-0.065, -0.194, 0.345), (0.065, -0.194, 0.345), 5, colour="cream", size=0.007)
    straps(torso, 0.37, 0.5, 0.12, colour)
    for side, x in (("L", -0.12), ("R", 0.12)):
        cylinder(f"StrapButton{side}", (x, -0.186, 0.39), 0.02, 0.012, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
    box("Belt", (0, 0, 0.035), (0.47, 0.35, 0.06), "wood_dark", parent=torso, bevel=0.02)
    box("Buckle", (0, -0.178, 0.035), (0.07, 0.02, 0.05), "brass", parent=torso, bevel=0.01)


def _work_arms(torso, shoulder_z, sleeve, glove_colour=None, x=0.29, bare=False):
    for side, sx, angle in (("L", -x, 8), ("R", x, -8)):
        arm = group(f"Arm{side}", location=(sx, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        limb(f"Sleeve{side}", arm, (0, 0, 0.0), (0, 0, -0.21), 0.078, 0.07, sleeve)
        cuff(f"Roll{side}", arm, (0, 0, -0.22), 0.077, sleeve, height=0.06)
        limb(f"Forearm{side}", arm, (0, 0, -0.23), (0, 0, -0.37), 0.057, 0.05, "skin")
        if bare:
            hand(f"Hand{side}", arm, -0.42, side, size=0.058)
        else:
            glove(f"Glove{side}", arm, -0.44, glove_colour, side, size=0.083)


# --- Juri --------------------------------------------------------------------------

def build_juri():
    """Juri, Benno's former apprentice: lanky, bobble beanie, a hoodie one size
    too big, headphones round the neck, sneakers with red laces, a wooden crate
    on a back frame. Height about 1.85 m."""
    kit.seed(131)
    root = kit.root("JuriModel")
    hip_z = 0.66
    for side, x in (("L", -0.11), ("R", 0.11)):
        leg = group(f"Leg{side}", location=(x, 0, hip_z), parent=root)
        sneaker(f"Shoe{side}", leg, hip_z, colour="cream", sole="red", laces="red")
        limb(f"Jeans{side}", leg, (0, 0, -0.02), (0, 0, 0.16 - hip_z), 0.085, 0.072, "steel")
        cuff(f"JeansCuff{side}", leg, (0, 0, 0.17 - hip_z), 0.076, "steel_light", height=0.04)
        if side == "R":
            _squash(sphere("KneeRip", (0, -0.075, 0.42 - hip_z), 0.04, "cream", segments=8, rings=5, parent=leg),
                    1.0, 0.3, 0.7)
            for index in range(3):
                box(f"RipThread{index}", (-0.025 + index * 0.025, -0.082, 0.42 - hip_z), (0.006, 0.004, 0.06),
                    "steel_light", bevel=0.0, parent=leg)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape("Hoodie", torso, 0.0, 0.54, 0.24, 0.25, "green", depth_scale=0.74)
    cuff("HoodieHem", torso, (0, 0, 0.03), 0.245, "moss", height=0.07, depth_scale=0.76)
    box("Pouch", (0, -0.182, 0.17), (0.28, 0.03, 0.15), "moss", parent=torso, bevel=0.03)
    stitches("PouchSeam", torso, (-0.12, -0.199, 0.245), (0.12, -0.199, 0.245), 6, colour="green", size=0.007)
    box("Logo", (0, -0.186, 0.36), (0.12, 0.01, 0.08), "mustard", parent=torso, bevel=0.005, rotation=(0, 6, 0))
    box("LogoBolt", (0, -0.192, 0.36), (0.02, 0.004, 0.06), "ink", parent=torso, bevel=0.0, rotation=(0, 30, 0))
    for side, x in (("L", -0.05), ("R", 0.05)):
        cylinder(f"String{side}", (x, -0.172, 0.43), 0.008, 0.16, "cream", vertices=6, parent=torso)
        sphere(f"StringEnd{side}", (x, -0.172, 0.35), 0.014, "cream", segments=6, rings=4, parent=torso)
    _squash(torus("Hood", (0, 0.08, 0.53), 0.13, 0.06, "green", parent=torso, rotation=(-20, 0, 0)),
            1.15, 1.0, 1.0)
    shoulder_z = 0.52
    for side, sx, angle in (("L", -0.28, 9), ("R", 0.28, -9)):
        arm = group(f"Arm{side}", location=(sx, 0, shoulder_z), rotation=(0, angle, 0), parent=torso)
        limb(f"Sleeve{side}", arm, (0, 0, 0.0), (0, 0, -0.46), 0.075, 0.068, "green")
        cuff(f"Cuff{side}", arm, (0, 0, -0.48), 0.064, "moss", height=0.06)
        glove(f"Glove{side}", arm, -0.56, "mustard", side, size=0.078, cuff_colour="moss")
    neck(torso, 0.52, length=0.1, radius=0.062)
    head = group("Head", location=(0, 0, 0.6), parent=torso)
    centre = 0.21
    _squash(torus("Headphones", (0, 0.0, -0.02), 0.15, 0.025, "ink", parent=head), 1.0, 0.95, 1.0)
    for side, x in (("L", -0.15), ("R", 0.15)):
        _squash(cylinder(f"Earcup{side}", (x, -0.02, -0.02), 0.058, 0.05, "plum", vertices=12, bevel=0.012,
                         parent=head, rotation=(0, 90, 0)), 1.0, 1.0, 1.0)
        cylinder(f"EarPad{side}", (x * 0.84, -0.02, -0.02), 0.045, 0.03, "ink", vertices=12, bevel=0.0,
                 parent=head, rotation=(0, 90, 0))
    smooth(sphere("Skull", (0, -0.01, centre), 0.21, "skin", segments=18, rings=12, parent=head,
                  scale=(0.95, 0.95, 1.08)))
    face(head, centre, 0.21, eye_gap=0.075, eye_size=0.031, brow="wood", brow_tilt=(12, -8), mouth="grin",
         nose_size=0.045)
    for side, x in (("L", -0.09), ("R", 0.09)):
        for index in range(3):
            sphere(f"Freckle{side}{index}", (x + (index - 1) * 0.022, -0.19, centre - 0.03 + (index % 2) * 0.012),
                   0.0075, "rust_light", segments=6, rings=4, parent=head)
    _squash(sphere("Beanie", (0, 0.02, centre + 0.16), 0.218, "plum", segments=18, rings=10, parent=head),
            1.03, 1.03, 0.82)
    _squash(torus("BeanieRim", (0, 0.02, centre + 0.11), 0.205, 0.04, "plum", parent=head), 1.0, 1.0, 0.9)
    for index in range(8):
        angle = index * math.pi / 4
        box(f"BeanieRib{index}", (math.sin(angle) * 0.243, 0.02 - math.cos(angle) * 0.243, centre + 0.11),
            (0.012, 0.012, 0.07), "plum", bevel=0.0, parent=head,
            rotation=(0, 0, math.degrees(-angle)))
    smooth(sphere("Bobble", (0.03, 0.05, centre + 0.36), 0.068, "mustard", segments=12, rings=8, parent=head))
    _squash(sphere("Fringe", (-0.08, -0.16, centre + 0.12), 0.07, "wood", segments=10, rings=6, parent=head),
            1.4, 0.6, 0.6)
    basket = group("Basket", location=(0, 0.25, 0.34), parent=torso)
    _back_frame(basket, 0.62, colour="wood_dark")
    box("CrateBody", (0, 0.04, -0.02), (0.4, 0.26, 0.36), "wood_light", parent=basket, bevel=0.03, jitter=0.01)
    for index in range(3):
        box(f"Slat{index}", (0, 0.175, -0.14 + index * 0.12), (0.42, 0.02, 0.05), "wood", parent=basket,
            bevel=0.01)
        for side, x in (("L", -0.18), ("R", 0.18)):
            sphere(f"Nail{index}{side}", (x, 0.188, -0.14 + index * 0.12), 0.008, "steel", segments=6, rings=4,
                   parent=basket)
    box("Stencil", (0, 0.19, -0.02), (0.18, 0.005, 0.06), "red", parent=basket, bevel=0.0)
    fill = group("BasketFill", location=(0, 0.04, -0.12), parent=basket)
    box("FillCore", (0, 0, 0.22), (0.34, 0.2, 0.42), "rust", parent=fill, bevel=0.04)
    cylinder("FillPipe", (-0.07, 0.02, 0.48), 0.03, 0.36, "teal", vertices=8, parent=fill, rotation=(-14, 20, 0))
    torus("FillWire", (0.06, 0.0, 0.46), 0.07, 0.016, "rust_light", parent=fill, rotation=(70, 0, 0))
    return root


# --- Hanna -------------------------------------------------------------------------

def build_hanna():
    """Hanna (docs/second-employee.md): former shift supervisor. Teal bib
    overalls over a mustard shirt, grey bun with a red pin, goggles pushed up,
    a wrench in the holster, a steel tote on the back. Height about 1.7 m."""
    kit.seed(171)
    root = kit.root("HannaModel")
    hip_z = 0.6
    _overall_legs(root, hip_z, "teal", patch_colour="rust_light")
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    _bib_overalls(torso, "teal", "mustard")
    cylinder("Pencil", (0.04, -0.192, 0.37), 0.011, 0.13, "red", vertices=6, parent=torso, rotation=(0, 12, 0))
    box("Holster", (0.22, -0.08, -0.02), (0.08, 0.06, 0.14), "wood_dark", parent=torso, bevel=0.015)
    box("Wrench", (0.22, -0.12, 0.0), (0.025, 0.02, 0.24), "steel_light", parent=torso, bevel=0.005)
    _squash(torus("WrenchJaw", (0.22, -0.12, 0.13), 0.025, 0.01, "steel_light", parent=torso, rotation=(90, 0, 0)),
            1.0, 1.0, 1.0)
    for side, x in (("L", -0.06), ("R", 0.06)):
        box(f"Collar{side}", (x, -0.12, 0.5), (0.1, 0.06, 0.03), "mustard", parent=torso, bevel=0.01,
            rotation=(-30, 25 if side == "L" else -25, 0))
    _work_arms(torso, 0.48, "mustard", "rust_light")
    neck(torso, 0.48, length=0.09, radius=0.064)
    head = group("Head", location=(0, 0, 0.56), parent=torso)
    centre = 0.2
    smooth(sphere("Skull", (0, -0.01, centre), 0.2, "skin", segments=18, rings=12, parent=head,
                  scale=(1.0, 0.95, 1.02)))
    face(head, centre, 0.2, eye_gap=0.072, eye_size=0.03, brow="steel_light", brow_tilt=(-6, 6), mouth="smile",
         nose_size=0.042)
    for side, x in (("L", -0.115), ("R", 0.115)):
        box(f"Laugh{side}", (x, -0.165, centre + 0.03), (0.03, 0.008, 0.007), "rust_light", bevel=0.0,
            rotation=(0, 30 if side == "L" else -30, 0), parent=head)
        sphere(f"Cheek{side}", (x * 0.95, -0.17, centre - 0.03), 0.028, "rust_light", segments=8, rings=5,
               parent=head, scale=(1.0, 0.4, 0.7))
    _squash(sphere("Hair", (0, 0.035, centre + 0.075), 0.212, "steel_light", segments=18, rings=10, parent=head),
            1.04, 1.04, 0.86)
    for side, x in (("L", -1), ("R", 1)):
        _squash(sphere(f"HairSide{side}", (x * 0.17, -0.02, centre + 0.02), 0.07, "steel_light", segments=10,
                       rings=6, parent=head), 0.6, 1.0, 1.3)
    smooth(sphere("Bun", (0, 0.18, centre + 0.2), 0.088, "steel_light", segments=12, rings=8, parent=head))
    _squash(torus("BunTie", (0, 0.13, centre + 0.17), 0.05, 0.014, "red", parent=head, rotation=(55, 0, 0)),
            1.0, 1.0, 1.0)
    cylinder("HairPin", (0.02, 0.18, centre + 0.25), 0.008, 0.18, "red", vertices=6, parent=head,
             rotation=(0, 70, 20))
    _squash(torus("GoggleBand", (0, 0.01, centre + 0.12), 0.21, 0.014, "ink", parent=head, rotation=(8, 0, 0)),
            1.0, 1.0, 1.0)
    for side, x in (("L", -0.07), ("R", 0.07)):
        cylinder(f"GoggleRim{side}", (x, -0.19, centre + 0.14), 0.054, 0.035, "ink", vertices=14, bevel=0.008,
                 parent=head, rotation=(78, 0, 0))
        cylinder(f"Goggle{side}", (x, -0.205, centre + 0.143), 0.042, 0.012, "glass", vertices=14, bevel=0.0,
                 parent=head, rotation=(78, 0, 0))
    basket = group("Basket", location=(0, 0.24, 0.32), parent=torso)
    _back_frame(basket, 0.56)
    _tote(basket, "steel_light", "red")
    _tote_fill(basket)
    return root


# --- Ole ---------------------------------------------------------------------------

def build_ole():
    """Ole (docs/third-employee.md): the broad mechanic. Plum overalls over a
    cream shirt, mustard cap, full beard, red pencil behind the ear, a red
    tote on the back. Height about 1.75 m."""
    kit.seed(181)
    root = kit.root("OleModel")
    hip_z = 0.6
    _overall_legs(root, hip_z, "plum", patch_colour="ink", radius=0.105)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape("Body", torso, 0.0, 0.5, 0.24, 0.27, "cream", depth_scale=0.74)
    box("Waist", (0, 0.0, 0.1), (0.49, 0.36, 0.2), "plum", parent=torso, bevel=0.07)
    box("Bib", (0, -0.18, 0.27), (0.3, 0.035, 0.26), "plum", parent=torso, bevel=0.025)
    box("BibPocket", (0.03, -0.2, 0.3), (0.15, 0.012, 0.11), "plum", parent=torso, bevel=0.01)
    stitches("PocketSeam", torso, (-0.035, -0.208, 0.345), (0.095, -0.208, 0.345), 5, colour="cream", size=0.007)
    straps(torso, 0.37, 0.5, 0.13, "plum")
    for side, x in (("L", -0.13), ("R", 0.13)):
        cylinder(f"StrapButton{side}", (x, -0.2, 0.39), 0.02, 0.012, "brass", vertices=8, parent=torso,
                 rotation=(90, 0, 0))
    box("Belt", (0, 0, 0.035), (0.51, 0.38, 0.06), "wood_dark", parent=torso, bevel=0.02)
    box("Buckle", (0, -0.192, 0.035), (0.07, 0.02, 0.05), "brass", parent=torso, bevel=0.01)
    box("Rag", (-0.1, -0.205, 0.31), (0.09, 0.015, 0.15), "red", parent=torso, bevel=0.01, rotation=(0, -6, 0))
    for index in range(2):
        _squash(sphere(f"OilStain{index}", (0.08 - index * 0.16, -0.19, 0.12 + index * 0.04), 0.03, "ink",
                       segments=8, rings=5, parent=torso), 1.2, 0.2, 0.8)
    box("Holster", (0.24, -0.08, -0.02), (0.08, 0.06, 0.14), "wood_dark", parent=torso, bevel=0.015)
    box("Wrench", (0.24, -0.12, 0.0), (0.03, 0.02, 0.3), "steel_light", parent=torso, bevel=0.005)
    _work_arms(torso, 0.48, "cream", "ink", x=0.31)
    neck(torso, 0.48, length=0.09, radius=0.07)
    head = group("Head", location=(0, 0, 0.56), parent=torso)
    centre = 0.2
    smooth(sphere("Skull", (0, -0.01, centre), 0.2, "skin", segments=18, rings=12, parent=head,
                  scale=(1.0, 0.95, 1.02)))
    face(head, centre, 0.2, eye_gap=0.072, eye_size=0.029, brow="wood_dark", brow_tilt=(-4, 4), mouth="flat",
         nose_size=0.048)
    _squash(sphere("Beard", (0, -0.1, centre - 0.1), 0.155, "wood_dark", segments=14, rings=8, parent=head),
            1.05, 0.75, 0.8)
    for side, x, angle in (("L", -0.045, -12), ("R", 0.045, 12)):
        _squash(sphere(f"Moustache{side}", (x, -0.2, centre - 0.05), 0.045, "wood_dark", segments=10, rings=6,
                       parent=head), 1.25, 0.6, 0.55)
    _squash(sphere("Hair", (0, 0.035, centre + 0.06), 0.208, "wood_dark", segments=16, rings=8, parent=head),
            1.04, 1.04, 0.7)
    cylinder("CapBand", (0, 0.02, centre + 0.17), 0.214, 0.1, "mustard", vertices=18, bevel=0.012, parent=head)
    _squash(sphere("CapTop", (0, 0.02, centre + 0.22), 0.214, "mustard", segments=18, rings=8, parent=head),
            1.0, 1.0, 0.38)
    sphere("CapButton", (0, 0.02, centre + 0.3), 0.02, "plum", segments=8, rings=5, parent=head)
    _squash(cylinder("CapPeak", (0, -0.21, centre + 0.125), 0.15, 0.022, "mustard", vertices=16, bevel=0.008,
                     parent=head, rotation=(-8, 0, 0)), 1.0, 0.7, 1.0)
    box("CapBadge", (0, -0.205, centre + 0.18), (0.06, 0.01, 0.04), "plum", parent=head, bevel=0.005)
    cylinder("EarPencil", (0.2, -0.02, centre + 0.04), 0.01, 0.13, "red", vertices=6, parent=head,
             rotation=(70, 0, 0))
    basket = group("Basket", location=(0, 0.25, 0.32), parent=torso)
    _back_frame(basket, 0.56, x_gap=0.19)
    _tote(basket, "red", "steel_light")
    _tote_fill(basket)
    return root


# --- Mira --------------------------------------------------------------------------

def build_mira():
    """Mira (docs/freight-truck.md), the truck driver: teal work jacket with a
    mustard stripe, grey work trousers, red cap worn backwards with shades on
    it, black ponytail, bare hands for the steering wheel, a teal tote."""
    kit.seed(191)
    root = kit.root("MiraModel")
    hip_z = 0.6
    _overall_legs(root, hip_z, "steel", patch_colour="ink", cuff_colour="steel_light", radius=0.095)
    torso = group("Torso", location=(0, 0, hip_z), parent=root)
    torso_shape("Jacket", torso, 0.0, 0.5, 0.215, 0.245, "teal")
    cuff("JacketHem", torso, (0, 0, 0.03), 0.225, "teal", height=0.07, depth_scale=0.74)
    cuff("Stripe", torso, (0, 0, 0.27), 0.236, "mustard", height=0.05, depth_scale=0.74)
    box("Zip", (0, -0.176, 0.25), (0.018, 0.01, 0.42), "steel_light", parent=torso, bevel=0.0)
    box("ZipPull", (0.012, -0.184, 0.44), (0.02, 0.008, 0.04), "steel_light", parent=torso, bevel=0.003)
    box("BibPocket", (0.11, -0.172, 0.36), (0.1, 0.012, 0.09), "teal", parent=torso, bevel=0.01)
    box("Badge", (-0.11, -0.174, 0.38), (0.08, 0.008, 0.05), "cream", parent=torso, bevel=0.003)
    box("Rag", (-0.17, -0.12, 0.07), (0.08, 0.015, 0.12), "cream", parent=torso, bevel=0.01, rotation=(0, -8, 0))
    for side, x in (("L", -0.06), ("R", 0.06)):
        box(f"Collar{side}", (x, -0.12, 0.5), (0.11, 0.06, 0.04), "teal", parent=torso, bevel=0.012,
            rotation=(-30, 25 if side == "L" else -25, 0))
    box("Belt", (0, 0, -0.005), (0.44, 0.33, 0.05), "ink", parent=torso, bevel=0.02)
    box("KeyRing", (0.2, -0.1, -0.05), (0.03, 0.02, 0.06), "brass", parent=torso, bevel=0.005)
    _work_arms(torso, 0.48, "teal", bare=True)
    neck(torso, 0.48, length=0.09, radius=0.062)
    head = group("Head", location=(0, 0, 0.56), parent=torso)
    centre = 0.2
    smooth(sphere("Skull", (0, -0.01, centre), 0.2, "skin", segments=18, rings=12, parent=head,
                  scale=(0.98, 0.95, 1.03)))
    face(head, centre, 0.2, eye_gap=0.072, eye_size=0.032, brow="ink", brow_tilt=(-6, 6), mouth="smile",
         nose_size=0.04)
    _squash(sphere("Hair", (0, 0.035, centre + 0.065), 0.21, "ink", segments=16, rings=8, parent=head),
            1.04, 1.04, 0.8)
    for side, x in (("L", -1), ("R", 1)):
        _squash(sphere(f"HairSide{side}", (x * 0.175, -0.01, centre + 0.03), 0.065, "ink", segments=10, rings=6,
                       parent=head), 0.55, 1.0, 1.3)
    cylinder("CapBand", (0, 0.02, centre + 0.17), 0.212, 0.1, "red", vertices=18, bevel=0.012, parent=head)
    _squash(sphere("CapTop", (0, 0.02, centre + 0.22), 0.212, "red", segments=18, rings=8, parent=head),
            1.0, 1.0, 0.38)
    sphere("CapButton", (0, 0.02, centre + 0.3), 0.02, "cream", segments=8, rings=5, parent=head)
    _squash(cylinder("CapPeak", (0, 0.24, centre + 0.125), 0.15, 0.022, "red", vertices=16, bevel=0.008,
                     parent=head, rotation=(8, 0, 0)), 1.0, 0.7, 1.0)
    _squash(torus("PonytailTie", (0, 0.2, centre + 0.02), 0.04, 0.014, "mustard", parent=head,
                  rotation=(80, 0, 0)), 1.0, 1.0, 1.0)
    _squash(sphere("Ponytail", (0, 0.23, centre - 0.08), 0.07, "ink", segments=12, rings=8, parent=head),
            1.0, 0.9, 1.9)
    for side, x in (("L", -0.06), ("R", 0.06)):
        _squash(sphere(f"Shade{side}", (x, -0.15, centre + 0.25), 0.045, "window", segments=10, rings=6,
                       parent=head), 1.2, 0.4, 0.8)
    box("ShadeBridge", (0, -0.165, centre + 0.25), (0.05, 0.012, 0.012), "ink", bevel=0.0, parent=head)
    basket = group("Basket", location=(0, 0.24, 0.32), parent=torso)
    _back_frame(basket, 0.56)
    _tote(basket, "teal", "steel_light")
    _tote_fill(basket)
    return root


def _front(builder):
    """SCRAP_PREVIEW_FRONT=1 turns the model round for a face check (preview only)."""
    def build():
        root = builder()
        if os.environ.get("SCRAP_PREVIEW_FRONT"):
            root.rotation_euler.z = math.radians(160)
        return root
    return build


ASSETS = {
    "player_model": (_front(build_player), {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "juri_model": (_front(build_juri), {"focus": (0, 0, 0.92), "ortho_scale": 2.3}),
    "hanna_model": (_front(build_hanna), {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "ole_model": (_front(build_ole), {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
    "mira_model": (_front(build_mira), {"focus": (0, 0, 0.85), "ortho_scale": 2.2}),
}
