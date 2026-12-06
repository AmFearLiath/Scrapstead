"""Weather props (Phase 6, T3, docs/weather.md): the staff's rain jacket.

One jacket fits everybody: three pieces the game hangs onto the existing pivot
groups and scales to each person's torso and arms (YardWeather/WeatherDresser):
- Shell: from just below the waist (z = -0.1) to the shoulders (z = 0.52), a
  touch wider than any torso (r 0.235 / 0.275), with collar, hood and toggles.
- SleeveL / SleeveR: from the shoulder (z = 0) down to the wrist (z = -0.36).
Models face -Y (Godot +Z), like the people.
"""
import kit
from kit import box, cylinder, group, sphere, torus
from people import _squash, cuff, limb, smooth

JACKET = "mustard"
TRIM = "teal"


def build_rain_jacket():
    root = kit.root("RainJacket")
    shell = group("Shell", parent=root)
    body = cylinder("Coat", (0, 0, 0.21), 0.275, 0.62, JACKET, vertices=20, radius_top=0.245, bevel=0.03,
                    parent=shell)
    _squash(body, 1.0, 0.76, 1.0)
    smooth(body)
    smooth(_squash(sphere("CoatShoulders", (0, 0, 0.5), 0.26, JACKET, segments=20, rings=8, parent=shell),
                   1.0, 0.76, 0.42))
    # Hem band and collar.
    _squash(cylinder("Hem", (0, 0, -0.08), 0.283, 0.05, TRIM, vertices=20, bevel=0.012, parent=shell),
            1.0, 0.77, 1.0)
    _squash(torus("Collar", (0, 0, 0.56), 0.13, 0.04, JACKET, parent=shell), 1.0, 0.85, 1.0)
    # The hood, folded down at the back of the neck.
    smooth(_squash(sphere("Hood", (0, 0.13, 0.55), 0.14, JACKET, segments=14, rings=8, parent=shell),
                   1.25, 0.6, 0.62))
    # Front: a placket with toggles, two flap pockets.
    box("Placket", (0, -0.2, 0.22), (0.05, 0.02, 0.6), TRIM, parent=shell, bevel=0.008)
    for index in range(4):
        box(f"Toggle{index}", (0, -0.214, 0.42 - index * 0.14), (0.07, 0.02, 0.025), "cream", parent=shell,
            bevel=0.008)
    for side, x in (("L", -0.13), ("R", 0.13)):
        box(f"Pocket{side}", (x, -0.19, 0.03), (0.13, 0.02, 0.1), JACKET, parent=shell, bevel=0.01,
            rotation=(0, 0, 4 if x < 0 else -4))
        box(f"Flap{side}", (x, -0.2, 0.085), (0.135, 0.022, 0.03), TRIM, parent=shell, bevel=0.008)
    # Reflective stripe at the back.
    box("BackStripe", (0, 0.2, 0.25), (0.34, 0.012, 0.035), "cream", parent=shell, bevel=0.006)
    for side in ("L", "R"):
        sleeve = group(f"Sleeve{side}", parent=root)
        limb(f"Arm{side}", sleeve, (0, 0, 0.0), (0, 0, -0.33), 0.085, 0.074, JACKET)
        cuff(f"Cuff{side}", sleeve, (0, 0, -0.34), 0.078, TRIM, height=0.05)
    return root


ASSETS = {
    "rain_jacket": (build_rain_jacket, {"focus": (0, 0, 0.2), "ortho_scale": 1.4}),
}
