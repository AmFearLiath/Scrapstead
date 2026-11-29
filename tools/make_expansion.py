"""Generates scenes/world/ExpansionEast.tscn: Krull's wasteland east of the
yard (docs/yard-expansion.md). Fixtures with collision live under Content (they
become movable and searchable once the land is bought); grass, trees and rocks
without gameplay live under Decor.

    python tools/make_expansion.py
"""
import math
import random

OUT = "scenes/world/ExpansionEast.tscn"
rng = random.Random(7212)

# name, model, x, z, yaw degrees, collision size (x, y, z) or None
FIXTURES = [
    ("KrullsWreck", "scrap_car_c", 56.5, -7.5, 28, (2.2, 1.7, 4.5)),
    ("KrullsHeap", "scrap_mountain", 63.5, -24.0, -12, (4.4, 2.0, 3.4)),
    ("TyreTower", "tyre_tower", 68.0, -11.0, 0, (1.5, 1.6, 1.5)),
    ("DeadTree1", "nature_dead_tree_a", 52.0, -30.5, 0, (0.7, 3.0, 0.7)),
    ("DeadTree2", "nature_dead_tree_b", 69.0, -31.0, 0, (0.7, 3.0, 0.7)),
    ("DeadTree3", "nature_dead_tree_c", 66.5, -3.5, 0, (0.7, 3.0, 0.7)),
    ("Rock1", "nature_rock_a", 58.5, -15.5, 40, (1.5, 0.9, 1.3)),
    ("Rock2", "nature_rock_b", 50.5, -20.0, 160, (1.3, 0.9, 1.2)),
    ("Rock3", "nature_rock_a", 70.0, -21.5, 250, (1.5, 0.9, 1.3)),
]
# Decoration: model, count, x range, z range, scale range
DECOR = [
    ("dry_grass_a", 34, (48.6, 71.4), (-35.4, -0.6), (0.7, 1.2)),
    ("dry_grass_b", 30, (48.6, 71.4), (-35.4, -0.6), (0.7, 1.2)),
]

models = {}


def model(name):
    if name not in models:
        models[name] = f"{len(models) + 10}_{name}"
    return models[name]


def basis(yaw_deg, scale=1.0):
    yaw = math.radians(yaw_deg)
    c, s = math.cos(yaw) * scale, math.sin(yaw) * scale
    return f"{c:.4f}, 0, {-s:.4f}, 0, {scale:.4f}, 0, {s:.4f}, 0, {c:.4f}"


nodes = []
for name, mdl, x, z, yaw, size in FIXTURES:
    nodes.append(f'[node name="{name}" type="Node3D" parent="Content"]\ntransform = Transform3D({basis(yaw)}, {x}, 0, {z})\n')
    nodes.append(f'[node name="Model" parent="Content/{name}" instance=ExtResource("{model(mdl)}")]\n')
    nodes.append(f'[node name="Collision" type="StaticBody3D" parent="Content/{name}"]\n'
                 f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {size[1] / 2:.2f}, 0)\ncollision_mask = 0\n')
    nodes.append(f'[node name="CollisionShape3D" type="CollisionShape3D" parent="Content/{name}/Collision"]\n'
                 f'shape = SubResource("shape_{name}")\n')
counts = {}
for mdl, count, (x0, x1), (z0, z1), (s0, s1) in DECOR:
    placed = 0
    while placed < count:
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
        # Keep a little room around the fixtures.
        if any((x - fx) ** 2 + (z - fz) ** 2 < 6.0 for _, _, fx, fz, _, _ in FIXTURES):
            continue
        counts[mdl] = counts.get(mdl, 0) + 1
        nodes.append(f'[node name="{mdl}_{counts[mdl]}" parent="Decor" instance=ExtResource("{model(mdl)}")]\n'
                     f'transform = Transform3D({basis(rng.uniform(0, 360), rng.uniform(s0, s1))}, {x:.3f}, 0, {z:.3f})\n')
        placed += 1

subs = "".join(f'[sub_resource type="BoxShape3D" id="shape_{name}"]\nsize = Vector3{size}\n\n'
               for name, _, _, _, _, size in FIXTURES)
ext = "".join(f'[ext_resource type="PackedScene" path="res://assets/models/{name}.glb" id="{ident}"]\n'
              for name, ident in models.items())
text = f"""[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/world/YardExpansion.gd" id="1_script"]
[ext_resource type="Material" path="res://assets/materials/ground_outer.tres" id="2_wild"]
[ext_resource type="Material" path="res://assets/materials/ground_sand.tres" id="3_yard"]
{ext}
{subs}[node name="ExpansionEast" type="Node3D" node_paths=PackedStringArray("content")]
script = ExtResource("1_script")
wild_ground = ExtResource("2_wild")
yard_ground = ExtResource("3_yard")
content = NodePath("Content")

[node name="Content" type="Node3D" parent="."]

[node name="Decor" type="Node3D" parent="."]

""" + "\n".join(nodes)
open(OUT, "w", encoding="utf-8", newline="\n").write(text)
print(OUT, len(nodes), "nodes")
