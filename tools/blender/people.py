"""Shared parts for the people (player, staff): rounder, more detailed bodies
than plain boxes, built from the kit primitives (docs/hud.md, 05.12.2026:
"schönere Modelle" in the existing style).

All parts keep the pivot groups the animators move (LegL/LegR at the hips,
Torso at the waist with Head at the neck, ArmL/ArmR at the shoulders,
Basket with BasketFill). Coordinates are relative to the group a part is
parented to, like in the character builders. Models face -Y (Godot +Z).
"""
import kit
from kit import box, cylinder, sphere, torus


def _squash(obj, sx=1.0, sy=1.0, sz=1.0):
    obj.scale = (sx, sy, sz)
    return smooth(obj)


def smooth(obj):
    """Soft shading for round parts (boxes stay crisp)."""
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def limb(name, parent, top, bottom, r_top, r_bottom, colour, depth_scale=0.9, vertices=14):
    """A tapered, round-ended limb from `top` to `bottom` (x, y, z tuples on a vertical line)."""
    x, y, z_top = top
    z_bottom = bottom[2]
    length = z_top - z_bottom
    body = cylinder(name, (x, y, (z_top + z_bottom) / 2), r_bottom, length, colour, vertices=vertices,
                    radius_top=r_top, bevel=0.0, parent=parent)
    _squash(body, 1.0, depth_scale, 1.0)
    _squash(sphere(name + "Top", (x, y, z_top), r_top, colour, segments=12, rings=6, parent=parent),
            1.0, depth_scale, 0.7)
    return body


def cuff(name, parent, location, radius, colour, height=0.05, depth_scale=0.9):
    """A rolled-up sleeve or trouser cuff."""
    ring = cylinder(name, location, radius, height, colour, vertices=14, bevel=0.015, parent=parent)
    return _squash(ring, 1.0, depth_scale, 1.0)


def glove(name, parent, z, colour, side, size=0.085, cuff_colour=None):
    """Mitten-style work glove: palm, thumb and a cuff; hangs at `z`."""
    sign = -1 if side == "L" else 1
    _squash(sphere(name, (0, -0.01, z), size, colour, segments=12, rings=7, parent=parent), 0.85, 0.75, 1.15)
    _squash(sphere(name + "Thumb", (-sign * size * 0.55, -size * 0.45, z + size * 0.25), size * 0.42, colour,
                   segments=8, rings=5, parent=parent), 1.0, 1.0, 1.3)
    cylinder(name + "Cuff", (0, -0.005, z + size * 1.0), size * 0.95, size * 0.6, cuff_colour or colour,
             vertices=12, bevel=0.01, parent=parent)


def hand(name, parent, z, side, size=0.06):
    """Bare hand: palm, thumb and a hint of fingers."""
    sign = -1 if side == "L" else 1
    _squash(sphere(name, (0, -0.005, z), size, "skin", segments=10, rings=6, parent=parent), 0.8, 0.6, 1.2)
    _squash(sphere(name + "Thumb", (-sign * size * 0.6, -size * 0.4, z + size * 0.15), size * 0.38, "skin",
                   segments=8, rings=5, parent=parent), 1.0, 1.0, 1.4)
    box(name + "Fingers", (0, -0.005, z - size * 1.0), (size * 1.4, size * 0.9, size * 0.7), "skin", bevel=0.02,
        parent=parent)


def boot(name, parent, hip_z, colour="ink", sole="ink", toe=None, laces="cream", size=1.0, y=-0.04):
    """Work boot with sole, rounded toe, ankle shaft and a few laces."""
    s = size
    box(name + "Sole", (0, y - 0.015, 0.018 - hip_z), (0.155 * s, 0.27 * s, 0.036), sole, bevel=0.014,
        parent=parent)
    box(name, (0, y + 0.03, 0.09 - hip_z), (0.16 * s, 0.22 * s, 0.12), colour, bevel=0.045, parent=parent)
    _squash(sphere(name + "Toe", (0, y - 0.09 * s, 0.075 - hip_z), 0.08 * s, toe or colour, segments=12, rings=6,
                   parent=parent), 1.0, 1.0, 0.75)
    cylinder(name + "Shaft", (0, y + 0.04, 0.17 - hip_z), 0.075 * s, 0.1, colour, vertices=12, bevel=0.015,
             parent=parent)
    for index in range(3):
        box(f"{name}Lace{index}", (0, y - 0.035 * s, 0.11 + index * 0.035 - hip_z), (0.07 * s, 0.012, 0.012), laces,
            bevel=0.0, parent=parent)


def sneaker(name, parent, hip_z, colour="cream", sole="red", laces="red", y=-0.05):
    box(name + "Sole", (0, y, 0.02 - hip_z), (0.16, 0.3, 0.04), sole, bevel=0.015, parent=parent)
    box(name, (0, y + 0.03, 0.075 - hip_z), (0.14, 0.22, 0.1), colour, bevel=0.04, parent=parent)
    _squash(sphere(name + "Toe", (0, y - 0.09, 0.06 - hip_z), 0.07, colour, segments=12, rings=6, parent=parent),
            1.0, 1.0, 0.7)
    for index in range(3):
        box(f"{name}Lace{index}", (0, y - 0.03, 0.085 + index * 0.025 - hip_z), (0.07, 0.012, 0.01), laces,
            bevel=0.0, parent=parent)


def torso_shape(name, parent, bottom_z, top_z, r_bottom, r_top, colour, depth_scale=0.72):
    """Barrel-shaped upper body (wider shoulders) with rounded shoulders."""
    height = top_z - bottom_z
    body = cylinder(name, (0, 0, (bottom_z + top_z) / 2), r_bottom, height, colour, vertices=18,
                    radius_top=r_top, bevel=0.03, parent=parent)
    _squash(body, 1.0, depth_scale, 1.0)
    _squash(sphere(name + "Shoulders", (0, 0, top_z - 0.02), r_top, colour, segments=18, rings=8, parent=parent),
            1.0, depth_scale, 0.42)
    return body


def neck(parent, z_bottom, length=0.08, radius=0.065, colour="skin"):
    cylinder("Neck", (0, 0, z_bottom + length / 2), radius, length, colour, vertices=12, bevel=0.0, parent=parent)


def face(head, centre_z, radius, eye_gap=0.075, eye_size=0.03, brow="wood_dark", brow_tilt=(8, -8), mouth="smile",
         nose_size=0.045, nose_colour="skin", ears=True, iris="ink"):
    """Eyes with white, pupil and a glint, brows, nose, mouth and ears on a head
    sphere of `radius` centred at (0, 0, centre_z)."""
    front = -radius * 0.93
    for index, (side, x) in enumerate((("L", -eye_gap), ("R", eye_gap))):
        _squash(sphere(f"EyeWhite{side}", (x, front + 0.012, centre_z + radius * 0.18), eye_size, "cream",
                       segments=10, rings=6, parent=head), 1.0, 0.55, 1.15)
        _squash(sphere(f"Pupil{side}", (x, front - 0.002, centre_z + radius * 0.16), eye_size * 0.62, iris,
                       segments=8, rings=5, parent=head), 1.0, 0.5, 1.1)
        sphere(f"Glint{side}", (x + eye_size * 0.25, front - 0.012, centre_z + radius * 0.24), eye_size * 0.2,
               "cream", segments=6, rings=4, parent=head)
        box(f"Brow{side}", (x, front + 0.005, centre_z + radius * 0.42), (eye_size * 2.4, 0.02, 0.018), brow,
            bevel=0.007, rotation=(0, brow_tilt[index], 0), parent=head)
    _squash(sphere("Nose", (0, front - 0.02, centre_z - radius * 0.02), nose_size, nose_colour, segments=10, rings=6,
                   parent=head), 0.9, 1.0, 1.15)
    mouth_z = centre_z - radius * 0.38
    if mouth == "smile":
        for index, (x, dz, angle) in enumerate(((-0.035, 0.008, -25), (0.0, 0.0, 0), (0.035, 0.008, 25))):
            box(f"Mouth{index}", (x, front + 0.015, mouth_z + dz), (0.035, 0.015, 0.014), "ink", bevel=0.005,
                rotation=(0, angle, 0), parent=head)
    elif mouth == "grin":
        box("Mouth", (0.01, front + 0.015, mouth_z), (0.08, 0.015, 0.03), "ink", bevel=0.01, parent=head)
        box("Teeth", (0.01, front + 0.008, mouth_z + 0.006), (0.06, 0.01, 0.01), "cream", bevel=0.003, parent=head)
    else:
        box("Mouth", (0, front + 0.015, mouth_z), (0.06, 0.015, 0.014), "ink", bevel=0.005, parent=head)
    if ears:
        for side, x in (("L", -radius * 0.98), ("R", radius * 0.98)):
            _squash(sphere(f"Ear{side}", (x, 0.01, centre_z), radius * 0.24, "skin", segments=8, rings=5,
                           parent=head), 0.6, 1.0, 1.2)


def straps(parent, bottom_z, top_z, x_gap, colour, back=True):
    """Two straps over the shoulders (overalls, basket harness)."""
    for side, x in (("L", -x_gap), ("R", x_gap)):
        box(f"StrapFront{side}", (x, -0.17, (bottom_z + top_z) / 2), (0.05, 0.02, top_z - bottom_z), colour,
            bevel=0.008, parent=parent)
        if back:
            box(f"StrapBack{side}", (x, 0.17, (bottom_z + top_z) / 2), (0.05, 0.02, top_z - bottom_z), colour,
                bevel=0.008, parent=parent)


def stitches(name, parent, start, end, count, colour="rust_light", size=0.009):
    """A dashed seam between two points (tiny boxes)."""
    for index in range(count):
        t = (index + 0.5) / count
        location = tuple(start[axis] + (end[axis] - start[axis]) * t for axis in range(3))
        box(f"{name}{index}", location, (size * 1.8, size, size * 0.8), colour, bevel=0.0, parent=parent)
