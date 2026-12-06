class_name Landscape
extends Node3D
## The valley around the yard (docs/graphics.md). The generated scene
## (tools/make_scenery.py) holds the terrain, the water, trees, bushes,
## rocks and the scrap dressing; this script grows the small things at
## runtime from the same terrain masks: grass clumps, wild flowers, reeds,
## ferns, clover and pebbles, as MultiMesh chunks (cheap to draw, culled per
## chunk). Without a display (headless tests) nothing is grown.
##
## Krull's land east of the yard (docs/yard-expansion.md) is meadow until it
## is bought; then its grass goes and grass grows along the new fence instead.
## Weather and seasons (docs/weather.md) reach the plants through set_wind(),
## set_season() and set_wetness().

## Group of the landscape node; GraphicsQuality finds it there.
const GROUP := "landscape"
const WORLD := Rect2(-30.0, -66.0, 140.0, 96.0)
const HEIGHT_MIN := -1.0
const HEIGHT_RANGE := 6.0
const TERRAIN_Y := -0.02
const CHUNK := 16.0
const ACCENT_CHUNK := 32.0
const PLOT := Rect2(0.0, -36.0, 48.0, 36.0)
const KRULL := Rect2(48.0, -36.0, 24.0, 36.0)
## Gate gap in the south fence of the plot (x range): no fence grass there.
const GATE_X := Vector2(1.2, 15.2)
const MASK_PATH := "res://assets/environment/terrain_mask.png"
const EXTRA_PATH := "res://assets/environment/terrain_extra.png"
const GRASS_MATERIAL := "res://assets/materials/grass.tres"
const WATER_MATERIAL := "res://assets/materials/water.tres"
## Leaf materials of the nature kit that change colour with the season.
const LEAF_MATERIALS: PackedStringArray = ["leaves_tree", "leaves_twisted", "leaves_copper", "leaves_pine",
	"leaves_plants"]
## Puddles of the terrain shader on a dry day (its `wetness`).
const DRY_WETNESS := 0.35
const NATURE := "res://assets/nature/meshes/"
const FLOWER_COLOURS: Array[Color] = [Color(0.96, 0.94, 0.88), Color(0.98, 0.82, 0.24), Color(0.67, 0.5, 0.92),
	Color(0.96, 0.56, 0.64), Color(0.56, 0.7, 0.98), Color(0.98, 0.62, 0.3)]

## Plant density (1 = the designed look). Taken from the graphics quality
## on start; GraphicsQuality changes it through set_density().
var density: float = 1.0

var _mask: PackedByteArray
var _extra: PackedByteArray
var _width: int = 0
var _height: int = 0
var _expansion: Node
var _krull_owned: bool = false
## Groups of grown nodes: "valley", "krull_wild" (gone once bought), "krull_owned".
var _groups: Dictionary = {}
var _built: bool = false
var _grass_material: Material
var _instances: int = 0
var _grow_msec: int = 0
## Nature kit materials by name (null if the kit is missing).
var _nature: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	# The session by path, not by its autoload name: tools started with -s
	# compile this script before the autoloads exist.
	var session: Node = get_node_or_null("/root/GameSession")
	if session != null:
		density = GraphicsQuality.plant_density(str(session.get_setting(session.SETTING_GRAPHICS_QUALITY)))
	for node: Node in get_parent().get_children():
		if node is YardExpansion:
			_expansion = node
			(node as YardExpansion).opened.connect(_on_expansion_opened)
			_krull_owned = (node as YardExpansion).is_owned()
	if DisplayServer.get_name() == "headless":
		return
	grow()


## Number of grown plant instances (0 before grow(), e.g. headless).
func get_instance_count() -> int:
	return _instances


func is_krull_owned() -> bool:
	return _krull_owned


## Milliseconds the last grow() took (tools/measure_performance.gd prints it).
func get_grow_msec() -> int:
	return _grow_msec


## Grows all plants (again). Called on start and when the density changes.
func grow() -> void:
	var started: int = Time.get_ticks_msec()
	for group: String in _groups:
		for node: Node in _groups[group]:
			node.queue_free()
	_groups = {"valley": [], "krull_wild": [], "krull_owned": []}
	_instances = 0
	var mask_image: Image = (load(MASK_PATH) as Texture2D).get_image()
	var extra_image: Image = (load(EXTRA_PATH) as Texture2D).get_image()
	mask_image.convert(Image.FORMAT_RGBA8)
	extra_image.convert(Image.FORMAT_RGBA8)
	_width = mask_image.get_width()
	_height = mask_image.get_height()
	_mask = mask_image.get_data()
	_extra = extra_image.get_data()
	_grass_material = load(GRASS_MATERIAL)
	_grow_grass()
	_grow_fence_grass()
	_grow_accents()
	_built = true
	_apply_krull()
	_grow_msec = Time.get_ticks_msec() - started


## Thins out or fills in the plants; grows them again if they are grown.
func set_density(value: float) -> void:
	if is_equal_approx(value, density):
		return
	density = value
	if _built:
		grow()


## Wind strength (0 calm .. 2 storm) for grass, flowers, bushes and trees.
func set_wind(strength: float) -> void:
	for material: Material in _plant_materials():
		(material as ShaderMaterial).set_shader_parameter("wind_strength", strength)


## The season's look (docs/weather.md): `meadow` shifts the colour of grass
## and meadows, `leaves` that of the leaves (a = amount; pines only take it
## together with snow), `snow` (0..1) covers the ground and weighs the grass
## down, `fallen` (0..1) strews fallen leaves on the ground.
func set_season(meadow: Color, leaves: Color, snow: float, fallen: float = 0.0) -> void:
	var grass := load(GRASS_MATERIAL) as ShaderMaterial
	if grass != null:
		grass.set_shader_parameter("season", meadow)
		grass.set_shader_parameter("snow", snow)
	var strips: ShaderMaterial = _nature_material("grass_strips")
	if strips != null:
		strips.set_shader_parameter("season", meadow)
	for leaf_name: String in LEAF_MATERIALS:
		var material: ShaderMaterial = _nature_material(leaf_name)
		if material != null:
			var amount: float = leaves.a if leaf_name != "leaves_pine" or snow > 0.0 else 0.0
			material.set_shader_parameter("season", Color(leaves.r, leaves.g, leaves.b, amount))
	for path: String in GraphicsQuality.GROUND_MATERIALS:
		var ground := load(path) as ShaderMaterial
		if ground != null:
			ground.set_shader_parameter("season", meadow)
			ground.set_shader_parameter("snow", snow)
			ground.set_shader_parameter("leaves", fallen)


## Wet ground after rain (0 dry .. 1 soaked: darker ground, more and bigger
## puddles) and, while it rains, rings on the puddles, the creek and the pond.
func set_wetness(wetness: float, raining: bool) -> void:
	for path: String in GraphicsQuality.GROUND_MATERIALS:
		var ground := load(path) as ShaderMaterial
		if ground != null:
			ground.set_shader_parameter("wetness", lerpf(DRY_WETNESS, 1.0, clampf(wetness, 0.0, 1.0)))
			ground.set_shader_parameter("raining", 1.0 if raining else 0.0)
	var water := load(WATER_MATERIAL) as ShaderMaterial
	if water != null:
		water.set_shader_parameter("rain", 1.0 if raining else 0.0)


## Back to the look without weather: the materials are shared and outlive the
## scene (the main menu shows the same valley).
func reset_weather() -> void:
	set_wind(1.0)
	set_season(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0.0, 0.0)
	set_wetness(0.0, false)


func _exit_tree() -> void:
	reset_weather()


func _nature_material(material_name: String) -> ShaderMaterial:
	if not _nature.has(material_name):
		var path: String = "res://assets/nature/materials/%s.tres" % material_name
		_nature[material_name] = load(path) as ShaderMaterial if ResourceLoader.exists(path) else null
	return _nature[material_name]


func _plant_materials() -> Array[Material]:
	var materials: Array[Material] = [load(GRASS_MATERIAL)]
	for material_name: String in ["leaves_tree", "leaves_twisted", "leaves_copper", "leaves_pine", "leaves_plants",
			"flowers", "grass_strips", "bark_tree", "bark_twisted", "bark_dead"]:
		var material: ShaderMaterial = _nature_material(material_name)
		if material != null:
			materials.append(material)
	return materials


func _on_expansion_opened() -> void:
	_krull_owned = true
	_apply_krull()


func _apply_krull() -> void:
	if not _built:
		return
	for node: Node3D in _groups["krull_wild"]:
		node.visible = not _krull_owned
	for node: Node3D in _groups["krull_owned"]:
		node.visible = _krull_owned


# --- Sampling the masks -------------------------------------------------------

func _texel(x: float, z: float) -> int:
	var i: int = clampi(int((x - WORLD.position.x) / WORLD.size.x * _width), 0, _width - 1)
	var j: int = clampi(int((z - WORLD.position.y) / WORLD.size.y * _height), 0, _height - 1)
	return (j * _width + i) * 4


func _ground_y(x: float, z: float) -> float:
	# Bilinear, like the terrain mesh between its vertices.
	var fx: float = (x - WORLD.position.x) / WORLD.size.x * _width - 0.5
	var fz: float = (z - WORLD.position.y) / WORLD.size.y * _height - 0.5
	var i: int = clampi(int(floor(fx)), 0, _width - 2)
	var j: int = clampi(int(floor(fz)), 0, _height - 2)
	var tx: float = clampf(fx - i, 0.0, 1.0)
	var tz: float = clampf(fz - j, 0.0, 1.0)
	var a: float = _extra[(j * _width + i) * 4]
	var b: float = _extra[(j * _width + i + 1) * 4]
	var c: float = _extra[((j + 1) * _width + i) * 4]
	var d: float = _extra[((j + 1) * _width + i + 1) * 4]
	var value: float = lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz) / 255.0
	return TERRAIN_Y + value * HEIGHT_RANGE + HEIGHT_MIN


## The old railway bed north of the yard (terrain_extra alpha < 1): nothing
## grows there that the rail siding's track would have to cut through.
func _on_rail_bed(texel: int) -> bool:
	return _extra[texel + 3] < 236


func _group_for(x: float, z: float) -> String:
	return "krull_wild" if KRULL.has_point(Vector2(x, z)) else "valley"


# --- Grass and flowers ----------------------------------------------------------

func _grow_grass() -> void:
	var clump: ArrayMesh = _grass_clump_mesh()
	var flower: ArrayMesh = _flower_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var spacing: float = 0.34 / sqrt(maxf(density, 0.05))
	var columns: int = int(WORLD.size.x / CHUNK)
	var rows: int = int(WORLD.size.y / CHUNK)
	for row: int in rows:
		for column: int in columns:
			var origin := Vector2(WORLD.position.x + column * CHUNK, WORLD.position.y + row * CHUNK)
			var grass_buffers: Dictionary = {}
			var flower_buffers: Dictionary = {}
			var z: float = origin.y + spacing * 0.5
			while z < origin.y + CHUNK:
				var x: float = origin.x + spacing * 0.5
				while x < origin.x + CHUNK:
					var px: float = x + rng.randf_range(-0.45, 0.45) * spacing
					var pz: float = z + rng.randf_range(-0.45, 0.45) * spacing
					x += spacing
					if PLOT.has_point(Vector2(px, pz)):
						continue
					var texel: int = _texel(px, pz)
					if _on_rail_bed(texel):
						continue
					var grass: float = _mask[texel + 1] / 255.0
					var flowers: float = _mask[texel + 3] / 255.0
					var group: String = _group_for(px, pz)
					if flowers > 0.15 and rng.randf() < flowers * 0.09:
						var colour: Color = FLOWER_COLOURS[rng.randi() % FLOWER_COLOURS.size()]
						_append(flower_buffers, group, px, pz, rng.randf() * TAU, rng.randf_range(0.8, 1.25),
							Color(colour.r, colour.g, colour.b, rng.randf()))
						continue
					if grass < 0.08 or rng.randf() > grass * 1.15:
						continue
					var scale: float = lerpf(0.45, 1.0, grass) * rng.randf_range(0.75, 1.2)
					_append(grass_buffers, group, px, pz, rng.randf() * TAU, scale, Color(0, 0, 0, rng.randf()))
				z += spacing
			for group: String in grass_buffers:
				_add_multimesh(group, clump, _grass_material, grass_buffers[group], true, "Grass")
			for group: String in flower_buffers:
				_add_multimesh(group, flower, _grass_material, flower_buffers[group], true, "Flowers")


## Grass along the inside of the fences, where nobody builds or walks.
func _grow_fence_grass() -> void:
	var clump: ArrayMesh = _grass_clump_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var buffers: Dictionary = {}
	var step: float = 0.32 / sqrt(maxf(density, 0.05))
	# Plot: north and west always, south except the gate, east (old fence) while Krull's land is wild.
	_fence_line(buffers, "valley", Vector2(0.2, -35.75), Vector2(47.8, -35.75), Vector2(0, 1), step, rng)
	_fence_line(buffers, "valley", Vector2(0.25, -35.6), Vector2(0.25, -0.4), Vector2(1, 0), step, rng)
	_fence_line(buffers, "valley", Vector2(0.4, -0.25), Vector2(GATE_X.x, -0.25), Vector2(0, -1), step, rng)
	_fence_line(buffers, "valley", Vector2(GATE_X.y, -0.25), Vector2(47.8, -0.25), Vector2(0, -1), step, rng)
	_fence_line(buffers, "krull_wild", Vector2(47.75, -35.6), Vector2(47.75, -0.4), Vector2(-1, 0), step, rng)
	# The bigger yard once Krull's land is bought.
	_fence_line(buffers, "krull_owned", Vector2(48.0, -35.75), Vector2(71.8, -35.75), Vector2(0, 1), step, rng)
	_fence_line(buffers, "krull_owned", Vector2(71.75, -35.6), Vector2(71.75, -0.4), Vector2(-1, 0), step, rng)
	_fence_line(buffers, "krull_owned", Vector2(48.0, -0.25), Vector2(71.8, -0.25), Vector2(0, -1), step, rng)
	for group: String in buffers:
		_add_multimesh(group, clump, _grass_material, buffers[group], true, "FenceGrass")


func _fence_line(buffers: Dictionary, group: String, from: Vector2, to: Vector2, inward: Vector2, step: float,
		rng: RandomNumberGenerator) -> void:
	var length: float = from.distance_to(to)
	var direction: Vector2 = (to - from) / length
	var travelled: float = 0.0
	while travelled < length:
		var point: Vector2 = from + direction * travelled + inward * rng.randf_range(0.0, 0.2)
		travelled += step * rng.randf_range(0.6, 1.4)
		if rng.randf() < 0.25:
			continue
		_append(buffers, group, point.x, point.y, rng.randf() * TAU, rng.randf_range(0.5, 0.95),
			Color(0, 0, 0, rng.randf()), 0.0)


## Larger plants from the nature kit: reeds at the water, ferns and
## mushrooms under trees, clover and flower bunches in the meadow, pebbles.
func _grow_accents() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var kinds: Dictionary = {
		"grass_tall": [0.3, 0.42], "grass_wispy_a": [0.26, 0.36], "grass_wispy_b": [0.3, 0.42],
		"fern": [0.16, 0.24], "mushroom": [0.3, 0.45], "clover_a": [0.3, 0.42], "clover_b": [0.3, 0.42],
		"flowers_a": [0.2, 0.28], "flowers_b": [0.18, 0.25], "flower_a": [0.22, 0.3], "flower_b": [0.2, 0.28],
		"plant_a": [0.3, 0.45], "plant_big_a": [0.35, 0.5], "pebble_a": [0.6, 1.0], "pebble_b": [0.6, 1.0],
		"pebble_d": [0.6, 1.0], "pebble_e": [0.6, 1.0],
	}
	var buffers: Dictionary = {}  # kind -> {chunk key -> {group -> buffer}}
	var step: float = 0.9 / sqrt(maxf(density, 0.05))
	var z: float = WORLD.position.y + step * 0.5
	while z < WORLD.end.y:
		var x: float = WORLD.position.x + step * 0.5
		while x < WORLD.end.x:
			var px: float = x + rng.randf_range(-0.45, 0.45) * step
			var pz: float = z + rng.randf_range(-0.45, 0.45) * step
			x += step
			if PLOT.has_point(Vector2(px, pz)):
				continue
			var texel: int = _texel(px, pz)
			if _on_rail_bed(texel):
				continue
			var dirt: float = _mask[texel] / 255.0
			var grass: float = _mask[texel + 1] / 255.0
			var wet: float = _mask[texel + 2] / 255.0
			var flowers: float = _mask[texel + 3] / 255.0
			var forest: float = _extra[texel + 2] / 255.0
			var kind: String = ""
			var roll: float = rng.randf()
			if wet > 0.3 and wet < 0.78 and dirt < 0.4:
				if roll < 0.55:
					kind = ["grass_tall", "grass_wispy_a", "grass_wispy_b", "grass_tall"][rng.randi() % 4]
				elif roll < 0.68:
					kind = ["pebble_a", "pebble_b", "pebble_d", "pebble_e"][rng.randi() % 4]
			elif forest > 0.45:
				if roll < 0.16:
					kind = "fern"
				elif roll < 0.2:
					kind = "mushroom"
				elif roll < 0.26:
					kind = "plant_big_a"
			elif flowers > 0.45 and grass > 0.3:
				if roll < 0.1:
					kind = ["flowers_a", "flowers_b", "flower_a", "flower_b"][rng.randi() % 4]
				elif roll < 0.14:
					kind = ["clover_a", "clover_b"][rng.randi() % 2]
			elif grass > 0.4:
				if roll < 0.025:
					kind = ["clover_a", "clover_b", "plant_a", "grass_wispy_b"][rng.randi() % 4]
			elif dirt > 0.6 and dirt < 0.95 and roll < 0.05:
				kind = ["pebble_a", "pebble_b", "pebble_d", "pebble_e"][rng.randi() % 4]
			if kind.is_empty():
				continue
			var key := Vector2i(floori(px / ACCENT_CHUNK), floori(pz / ACCENT_CHUNK))
			if not buffers.has(kind):
				buffers[kind] = {}
			if not buffers[kind].has(key):
				buffers[kind][key] = {}
			var range_values: Array = kinds[kind]
			_append(buffers[kind][key], _group_for(px, pz), px, pz, rng.randf() * TAU,
				rng.randf_range(range_values[0], range_values[1]), Color(1, 1, 1, 1))
		z += step
	for kind: String in buffers:
		var mesh: Mesh = load(NATURE + kind + ".res")
		for key: Vector2i in buffers[kind]:
			for group: String in buffers[kind][key]:
				_add_multimesh(group, mesh, null, buffers[kind][key][group], false, kind)


# --- MultiMesh helpers -------------------------------------------------------------

## Adds one instance to buffers[group] (an Array, filled in place): 12
## transform floats and 4 custom floats.
func _append(buffers: Dictionary, group: String, x: float, z: float, yaw: float, scale: float, custom: Color,
		y_override: float = NAN) -> void:
	if not buffers.has(group):
		buffers[group] = []
	var y: float = _ground_y(x, z) if is_nan(y_override) else y_override
	var c: float = cos(yaw) * scale
	var s: float = sin(yaw) * scale
	# Row-major 3x4: basis rows with the origin in the fourth column.
	(buffers[group] as Array).append_array([c, 0.0, s, x, 0.0, scale, 0.0, y, -s, 0.0, c, z,
		custom.r, custom.g, custom.b, custom.a])


func _add_multimesh(group: String, mesh: Mesh, material: Material, values: Array, custom: bool,
		label: String) -> void:
	var stride: int = 16
	var count: int = values.size() / stride
	if count == 0:
		return
	var buffer := PackedFloat32Array()
	if custom:
		buffer = PackedFloat32Array(values)
	else:
		buffer.resize(count * 12)
		for index: int in count:
			for k: int in 12:
				buffer[index * 12 + k] = values[index * stride + k]
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = custom
	multimesh.mesh = mesh
	multimesh.instance_count = count
	multimesh.buffer = buffer
	var node := MultiMeshInstance3D.new()
	node.name = "%s_%d" % [label, _groups[group].size()]
	node.multimesh = multimesh
	if material != null:
		node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if label in ["Grass", "Flowers", "FenceGrass"] \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	_groups[group].append(node)
	_instances += count


static func _grass_clump_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var heights: Array[float] = [0.0, 0.4, 0.75, 1.0]
	for blade: int in 9:
		var angle: float = rng.randf() * TAU
		var base := Vector2(rng.randf_range(-0.19, 0.19), rng.randf_range(-0.19, 0.19))
		var tall: float = rng.randf_range(0.18, 0.46)
		var width: float = rng.randf_range(0.022, 0.034)
		var lean := Vector2(cos(angle + 1.3), sin(angle + 1.3)) * rng.randf_range(0.05, 0.2)
		var side := Vector3(cos(angle), 0.0, sin(angle)) * width
		var facing := Vector3(-sin(angle), 0.0, cos(angle))
		var random: float = rng.randf()
		var ring: Array[Vector3] = []
		for t: float in heights:
			var centre := Vector3(base.x + lean.x * t * t, tall * t, base.y + lean.y * t * t)
			var taper: float = 1.0 - t * 0.85
			ring.append(centre - side * taper)
			ring.append(centre + side * taper)
		for segment: int in 3:
			var t0: float = heights[segment]
			var t1: float = heights[segment + 1]
			var a: Vector3 = ring[segment * 2]
			var b: Vector3 = ring[segment * 2 + 1]
			var c: Vector3 = ring[segment * 2 + 2]
			var d: Vector3 = ring[segment * 2 + 3]
			if segment == 2:
				c = (c + d) * 0.5
				_vertex(tool, a, t0, random, facing)
				_vertex(tool, b, t0, random, facing)
				_vertex(tool, c, t1, random, facing)
			else:
				_vertex(tool, a, t0, random, facing)
				_vertex(tool, b, t0, random, facing)
				_vertex(tool, d, t1, random, facing)
				_vertex(tool, a, t0, random, facing)
				_vertex(tool, d, t1, random, facing)
				_vertex(tool, c, t1, random, facing)
	tool.index()
	return tool.commit()


static func _flower_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem_height: float = 0.32
	var width: float = 0.012
	var facing := Vector3(0, 0, 1)
	# Stem: one thin quad.
	_vertex(tool, Vector3(-width, 0, 0), 0.0, 0.3, facing)
	_vertex(tool, Vector3(width, 0, 0), 0.0, 0.3, facing)
	_vertex(tool, Vector3(width * 0.5, stem_height, 0), 0.9, 0.3, facing)
	_vertex(tool, Vector3(-width, 0, 0), 0.0, 0.3, facing)
	_vertex(tool, Vector3(width * 0.5, stem_height, 0), 0.9, 0.3, facing)
	_vertex(tool, Vector3(-width * 0.5, stem_height, 0), 0.9, 0.3, facing)
	# Head: five petals around a centre, slightly cupped.
	var centre := Vector3(0, stem_height + 0.01, 0)
	for petal: int in 5:
		var a: float = TAU * petal / 5.0
		var b: float = TAU * (petal + 0.5) / 5.0
		var c: float = TAU * (petal + 1.0) / 5.0
		var p1 := centre + Vector3(cos(a) * 0.035, 0.012, sin(a) * 0.035)
		var p2 := centre + Vector3(cos(b) * 0.075, 0.028, sin(b) * 0.075)
		var p3 := centre + Vector3(cos(c) * 0.035, 0.012, sin(c) * 0.035)
		_vertex(tool, centre, 1.0, 0.5, Vector3.UP, 1.0)
		_vertex(tool, p1, 1.0, 0.5, Vector3.UP, 1.0)
		_vertex(tool, p2, 1.0, 0.5, Vector3.UP, 1.0)
		_vertex(tool, centre, 1.0, 0.5, Vector3.UP, 1.0)
		_vertex(tool, p2, 1.0, 0.5, Vector3.UP, 1.0)
		_vertex(tool, p3, 1.0, 0.5, Vector3.UP, 1.0)
	tool.index()
	return tool.commit()


static func _vertex(tool: SurfaceTool, position: Vector3, t: float, random: float, normal: Vector3,
		flower: float = 0.0) -> void:
	tool.set_color(Color(random, flower, 0.0, 1.0))
	tool.set_uv(Vector2(0.5, t))
	tool.set_normal(normal)
	tool.add_vertex(position)
