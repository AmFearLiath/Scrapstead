class_name WeatherFx
extends RefCounted
## What the weather looks like on the yard (docs/weather.md, Phase 6 T3):
## falling snow, autumn leaves and spring blossom around the player, and the
## rain jacket people put on (assets/models/rain_jacket.glb, built by
## tools/blender/props_weather.py). Rain itself is the storm's rain
## (OldYardTestController._make_rain). Pure presentation, no game state.

const JACKET_SCENE := "res://assets/models/rain_jacket.glb"
const JACKET_SHELL := "RainJacketShell"
const JACKET_SLEEVE := "RainJacketSleeve"
## Nominal sizes of the jacket pieces (see props_weather.py).
const SHELL_WIDTH := 0.5
const SHELL_TOP := 0.585
const SLEEVE_LENGTH := 0.42
## Share of an arm the sleeve covers (the hand stays free).
const SLEEVE_SHARE := 0.74

## Season -> drifting bits around the player: [colours, amount, size, fall speed].
const DRIFT: Dictionary = {
	"spring": [[Color(1.0, 0.86, 0.9), Color(1.0, 0.95, 0.97)], 40, 0.07, 0.6],
	"autumn": [[Color(0.86, 0.45, 0.16), Color(0.75, 0.3, 0.12), Color(0.9, 0.66, 0.2)], 60, 0.12, 0.9],
}

## Height band of the roof snow decal (metres): above the people.
const ROOF_FROM := 1.95
const ROOF_TO := 9.0

static var _jacket: PackedScene


## How a season looks on the land (Landscape.set_season), `progress` 0..1
## through its week: {meadow, leaves (colour, a = amount), snow 0..1 on the
## ground, fallen (leaves on the ground, 0..1), roofs (snow on the roofs,
## 0..1)}. Summer is the land as it is.
static func season_look(season: String, progress: float) -> Dictionary:
	var t: float = clampf(progress, 0.0, 1.0)
	var look: Dictionary = {"meadow": Color(0.0, 0.0, 0.0, 0.0), "leaves": Color(0.0, 0.0, 0.0, 0.0), "snow": 0.0,
		"fallen": 0.0, "roofs": 0.0}
	match season:
		"spring":
			look["meadow"] = Color(0.5, 0.8, 0.32, 0.14)
			look["leaves"] = Color(0.62, 0.88, 0.38, 0.14)
		"summer":
			look["meadow"] = Color(0.76, 0.66, 0.34, 0.06 + 0.16 * t)
		"autumn":
			look["meadow"] = Color(0.74, 0.58, 0.28, 0.36 + 0.24 * t)
			look["leaves"] = Color(0.92, 0.46, 0.12, 0.35 + 0.45 * t)
			look["fallen"] = 0.3 + 0.55 * t
		"winter":
			look["meadow"] = Color(0.78, 0.76, 0.68, 0.4)
			look["leaves"] = Color(0.9, 0.93, 0.98, 0.3 + 0.25 * t)
			look["snow"] = 0.45 + 0.4 * t
			look["roofs"] = 0.35 + 0.55 * t
	return look


## The model of a person (player or staff), or null.
static func model_of(person: Node) -> Node3D:
	return person.get_node_or_null("VisualRoot/PlaceholderModel") as Node3D if person != null else null


static func is_dressed(person: Node) -> bool:
	var model: Node3D = model_of(person)
	return model != null and model.get_node_or_null("Torso/" + JACKET_SHELL) != null


## Puts the rain jacket on or takes it off. Returns true if something changed.
static func dress(person: Node, on: bool) -> bool:
	var model: Node3D = model_of(person)
	var torso: Node3D = model.get_node_or_null("Torso") as Node3D if model != null else null
	if torso == null or is_dressed(person) == on:
		return false
	if not on:
		for node: Node in [torso.get_node_or_null(JACKET_SHELL), torso.get_node_or_null("ArmL/%sL" % JACKET_SLEEVE),
				torso.get_node_or_null("ArmR/%sR" % JACKET_SLEEVE)]:
			if node != null:
				node.get_parent().remove_child(node)
				node.queue_free()
		return true
	if _jacket == null:
		_jacket = load(JACKET_SCENE) as PackedScene
	if _jacket == null:
		return false
	var jacket: Node = _jacket.instantiate()
	var shell: Node3D = jacket.find_child("Shell", true, false) as Node3D
	if shell != null:
		var box: AABB = _own_mesh_box(torso)
		var across: float = clampf(box.size.x / SHELL_WIDTH, 0.85, 1.3) if box.size.x > 0.0 else 1.0
		var high: float = clampf(box.end.y / SHELL_TOP, 0.8, 1.3) if box.end.y > 0.0 else 1.0
		_move(shell, torso, JACKET_SHELL, Vector3(across, high, across))
	for side: String in ["L", "R"]:
		var arm: Node3D = torso.get_node_or_null("Arm" + side) as Node3D
		var sleeve: Node3D = jacket.find_child("Sleeve" + side, true, false) as Node3D
		if arm == null or sleeve == null:
			continue
		var box: AABB = _own_mesh_box(arm)
		var length: float = clampf(box.size.y * SLEEVE_SHARE / SLEEVE_LENGTH, 0.6, 1.4) if box.size.y > 0.0 else 1.0
		var thick: float = clampf(box.size.x / 0.15, 0.85, 1.25) if box.size.x > 0.0 else 1.0
		_move(sleeve, arm, JACKET_SLEEVE + side, Vector3(thick, length, thick))
	jacket.free()
	return true


static func _move(piece: Node3D, onto: Node3D, new_name: String, scale_value: Vector3) -> void:
	piece.get_parent().remove_child(piece)
	# The piece leaves the jacket scene: it no longer belongs to its root.
	piece.owner = null
	for child: Node in piece.find_children("*", "", true, false):
		child.owner = null
	piece.name = new_name
	piece.transform = Transform3D(Basis.from_scale(scale_value), Vector3.ZERO)
	onto.add_child(piece)


## Bounding box of the meshes directly below a pivot group (its own clothes),
## in the group's space.
static func _own_mesh_box(group: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for child: Node in group.get_children():
		var mesh: MeshInstance3D = child as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var part: AABB = mesh.transform * mesh.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


## Snowflakes falling around the player.
static func make_snow() -> GPUParticles3D:
	var snow := _drifting("Snow", 700, 4.5, Vector3(0.2, -1, 0.1), 1.4, 1.9)
	(snow.process_material as ParticleProcessMaterial).turbulence_enabled = true
	(snow.process_material as ParticleProcessMaterial).turbulence_noise_strength = 0.6
	snow.draw_pass_1 = _flake(Color(0.97, 0.98, 1.0, 0.92), 0.06, true)
	return snow


## Raindrops hitting the ground around the player: small rings that widen and
## fade (a child of the rain, placed at ground level by the caller).
static func make_rain_splashes() -> GPUParticles3D:
	var splashes := GPUParticles3D.new()
	splashes.name = "Splashes"
	splashes.amount = 320
	splashes.lifetime = 0.35
	splashes.visibility_aabb = AABB(Vector3(-15, -1, -15), Vector3(30, 2, 30))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(13, 0.0, 13)
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 0.0
	process.initial_velocity_max = 0.0
	process.scale_min = 0.6
	process.scale_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_texture := CurveTexture.new()
	grow_texture.curve = grow
	process.scale_curve = grow_texture
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.0)])
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	process.color_ramp = fade_texture
	splashes.process_material = process
	var ring := Gradient.new()
	ring.offsets = PackedFloat32Array([0.0, 0.55, 0.72, 0.86, 1.0])
	ring.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0),
		Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)])
	var ring_texture := GradientTexture2D.new()
	ring_texture.gradient = ring
	ring_texture.fill = GradientTexture2D.FILL_RADIAL
	ring_texture.fill_from = Vector2(0.5, 0.5)
	ring_texture.fill_to = Vector2(1.0, 0.5)
	ring_texture.width = 64
	ring_texture.height = 64
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.24, 0.24)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.8, 0.85, 0.92, 0.55)
	material.albedo_texture = ring_texture
	material.vertex_color_use_as_albedo = true
	plane.material = material
	splashes.draw_pass_1 = plane
	return splashes


## Leaves (autumn) or blossom petals (spring); null for other seasons.
static func make_drift(season: String) -> GPUParticles3D:
	if not DRIFT.has(season):
		return null
	var data: Array = DRIFT[season]
	var drift := _drifting("Drift_" + season, int(data[1]), 6.0, Vector3(0.6, -1, 0.3), float(data[3]),
		float(data[3]) * 1.5)
	var process: ParticleProcessMaterial = drift.process_material
	process.angular_velocity_min = -180.0
	process.angular_velocity_max = 180.0
	process.angle_min = 0.0
	process.angle_max = 360.0
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 1.2
	var ramp := Gradient.new()
	var colours: Array = data[0]
	ramp.offsets = PackedFloat32Array()
	ramp.colors = PackedColorArray()
	for index: int in colours.size():
		ramp.add_point(float(index) / maxf(colours.size() - 1, 1.0), colours[index])
	var texture := GradientTexture1D.new()
	texture.gradient = ramp
	process.color_initial_ramp = texture
	drift.draw_pass_1 = _flake(Color.WHITE, float(data[2]), false)
	return drift


static func _drifting(node_name: String, amount: int, lifetime: float, direction: Vector3, speed_min: float,
		speed_max: float) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.position = Vector3(0, 7, 0)
	particles.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 16, 32))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(14, 0.5, 14)
	process.direction = direction
	process.spread = 12.0
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.gravity = Vector3(0, -0.4, 0)
	process.damping_min = 0.0
	process.damping_max = 0.2
	particles.process_material = process
	return particles


static func _flake(colour: Color, size_value: float, billboard: bool) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size_value, size_value * (1.0 if billboard else 0.7))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = colour
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	quad.material = material
	return quad


## Snow on the roofs (winter): one big decal over the yard with patchy noise,
## on everything that faces up and stands higher than a person (ROOF_FROM), so
## roofs and container tops whiten but people, machines and the ground do not
## (the ground has its own snow in the terrain). `amount` 0..1 thins it out.
static func make_roof_snow(amount: float, centre: Vector2, extent: Vector2) -> Decal:
	if amount <= 0.0:
		return null
	var decal := Decal.new()
	decal.name = "RoofSnow"
	decal.position = Vector3(centre.x, (ROOF_FROM + ROOF_TO) * 0.5, centre.y)
	decal.size = Vector3(extent.x, ROOF_TO - ROOF_FROM, extent.y)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.014
	noise.fractal_octaves = 3
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
	var edge: float = lerpf(0.55, 0.05, clampf(amount, 0.0, 1.0))
	ramp.offsets = PackedFloat32Array([0.0, edge, minf(edge + 0.22, 1.0), 1.0])
	ramp.colors = PackedColorArray([Color(0.86, 0.89, 0.95, 0.0), Color(0.86, 0.89, 0.95, 0.0),
		Color(0.88, 0.9, 0.95, 0.9), Color(0.9, 0.92, 0.96, 0.95)])
	var texture := NoiseTexture2D.new()
	texture.width = 1024
	texture.height = 1024
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	decal.texture_albedo = texture
	decal.normal_fade = 0.6
	decal.upper_fade = 0.05
	decal.lower_fade = 0.05
	return decal
