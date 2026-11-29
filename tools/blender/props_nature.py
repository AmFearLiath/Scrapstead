"""Dead trees and rocks for the dry yard surroundings, made from CC0 models
(Quaternius Stylized Nature MegaKit, tools/blender/sources/quaternius/
LICENSE.md). The models are scaled to the yard, get palette materials (weathered
grey-brown wood, sun-bleached sandstone) and are baked like everything else in
art style 2 (docs/art-style-2.md).
"""
import math

import bpy

import kit
from props_scrapcars import _import


def _restyle_all(meshes, colour):
    import style2
    for obj in meshes:
        for index in range(len(obj.data.materials)):
            obj.data.materials[index] = style2.material_for(colour)


def build_nature(source, colour, scale, seed, tilt=0.0):
    kit.seed(seed)
    root = kit.root("Nature")
    meshes = _import(source)
    _restyle_all(meshes, colour)
    for obj in meshes:
        obj.scale = obj.scale * scale
        obj.rotation_euler.z += math.radians(kit._rng.uniform(0, 360))
        obj.rotation_euler.x += math.radians(tilt)
        obj.parent = root
    bpy.context.view_layer.update()
    # Stand on the ground: lowest point at z = 0.
    lowest = min(min((obj.matrix_world @ v.co).z for v in obj.data.vertices) for obj in meshes)
    for obj in meshes:
        obj.location.z -= lowest + 0.02
    return root


ASSETS = {
    "nature_dead_tree_a": (lambda: build_nature("dead_tree_a.glb", "dead_wood", 0.32, 1601, 3.0),
                           {"focus": (0, 0, 2.0), "ortho_scale": 5.5}),
    "nature_dead_tree_b": (lambda: build_nature("dead_tree_b.glb", "dead_wood", 0.27, 1611, -4.0),
                           {"focus": (0, 0, 2.2), "ortho_scale": 5.5}),
    "nature_dead_tree_c": (lambda: build_nature("dead_tree_c.glb", "dead_wood", 0.33, 1621, 2.0),
                           {"focus": (0, 0, 2.0), "ortho_scale": 5.5}),
    "nature_rock_a": (lambda: build_nature("rock_a.glb", "sandstone", 0.55, 1631),
                      {"focus": (0, 0, 0.4), "ortho_scale": 2.6}),
    "nature_rock_b": (lambda: build_nature("rock_b.glb", "sandstone", 0.45, 1641),
                      {"focus": (0, 0, 0.4), "ortho_scale": 2.6}),
}

