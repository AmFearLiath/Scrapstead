class_name YardAmbience
extends Node3D
## Small life around the yard (docs/graphics.md): smoke from the hall's
## chimney, a fire barrel at the gate that burns from dusk to dawn, two lamps at the
## gate that light the forecourt at night, and fireflies over the meadows and
## the water after dark. Created by the yard scene next to its DayLighting;
## purely visual, nothing to interact with, no collisions. Without a display
## (headless tests) only the nodes are built, no particles are drawn.

const FLOODLIGHT_MODEL := "res://assets/models/floodlight.glb"
const DRUM_MODEL := "res://assets/models/source_rusted_drum.glb"
## Chimney top of the hall model (assets/models/workshop_shed.glb), model space.
const CHIMNEY_TOP := Vector3(2.89, 5.3, -1.2)
const HALL := "LevelGeometry/Walls/WorkshopShed"
const GATE_LAMPS: Array[Vector3] = [Vector3(-1.3, 0.0, 1.2), Vector3(16.7, 0.0, 1.5)]
## Beside the left gate lamp, west of the trader van's spot
## (OldYardTestController.TRADER_VAN_AT): in view from the gate, off every
## walking line, and not hidden behind the lamp post.
const FIRE_BARREL := Vector3(-2.6, 0.0, 1.0)
## Firefly swarms: centre and half size of the box they wander in.
const FIREFLY_AREAS: Array[AABB] = [AABB(Vector3(-13.0, 0.3, -29.0), Vector3(9.0, 1.2, 9.0)),
	AABB(Vector3(-8.0, 0.3, -20.0), Vector3(6.0, 1.0, 18.0)), AABB(Vector3(18.0, 0.3, 3.0), Vector3(28.0, 1.0, 7.0)),
	AABB(Vector3(4.0, 0.2, -46.0), Vector3(30.0, 1.0, 4.0))]

var day_lighting: DayLighting
var _fire_light: OmniLight3D
var _fire: Array[GPUParticles3D] = []
var _fireflies: Array[GPUParticles3D] = []
var _smoke_materials: Array[StandardMaterial3D] = []
var _time: float = 0.0


func _ready() -> void:
	name = "YardAmbience"
	_build_gate_lamps()
	_build_fire_barrel()
	_build_chimney_smoke.call_deferred()
	for area: AABB in FIREFLY_AREAS:
		_fireflies.append(_firefly_swarm(area))


func get_firefly_swarms() -> Array[GPUParticles3D]:
	return _fireflies


func get_fire_light() -> OmniLight3D:
	return _fire_light


func _process(delta: float) -> void:
	_time += delta
	var night: float = day_lighting.get_night() if day_lighting != null else 0.0
	for swarm: GPUParticles3D in _fireflies:
		swarm.emitting = night > 0.6
	# Smoke is hard to see against the night sky; it fades back after dusk.
	for material: StandardMaterial3D in _smoke_materials:
		material.albedo_color.a = lerpf(1.0, 0.55, night)
	# The fire is lit at dusk and goes out in the morning.
	var burning: bool = is_fire_burning()
	for particles: GPUParticles3D in _fire:
		particles.emitting = burning
	if _fire_light != null:
		_fire_light.visible = burning
		# Flickering fire: own energy (DayLighting leaves lights with "own_energy").
		var flicker: float = 0.82 + 0.1 * sin(_time * 7.3) + 0.06 * sin(_time * 17.9 + 1.3) + 0.05 * sin(_time * 31.0)
		_fire_light.light_energy = lerpf(0.9, 2.6, night) * flicker


func is_fire_burning() -> bool:
	return day_lighting != null and day_lighting.get_night() > 0.05


# --- Gate lamps ------------------------------------------------------------------

func _build_gate_lamps() -> void:
	var model: PackedScene = load(FLOODLIGHT_MODEL)
	for index: int in GATE_LAMPS.size():
		var lamp := Node3D.new()
		lamp.name = "GateLamp%d" % (index + 1)
		add_child(lamp)
		lamp.position = GATE_LAMPS[index]
		lamp.rotation.y = 0.35 if index == 0 else -0.35
		lamp.add_child(model.instantiate())
		var light := SpotLight3D.new()
		light.name = "Light"
		light.light_color = Color(1.0, 0.86, 0.62)
		light.light_energy = 6.0
		light.spot_range = 13.0
		light.spot_angle = 48.0
		light.spot_angle_attenuation = 0.8
		light.shadow_enabled = true
		light.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-48.0)).rotated(Vector3.UP, PI), Vector3(0.0, 3.4, 0.25))
		lamp.add_child(light)
		var beam := LightBeam.new()
		beam.length = 5.5
		light.add_child(beam)


# --- Fire barrel -------------------------------------------------------------------

func _build_fire_barrel() -> void:
	var barrel := Node3D.new()
	barrel.name = "FireBarrel"
	add_child(barrel)
	barrel.position = FIRE_BARREL
	barrel.add_child((load(DRUM_MODEL) as PackedScene).instantiate())
	_fire_light = OmniLight3D.new()
	_fire_light.name = "FireLight"
	_fire_light.set_meta("own_energy", true)
	_fire_light.light_color = Color(1.0, 0.56, 0.24)
	_fire_light.omni_range = 7.0
	_fire_light.shadow_enabled = true
	_fire_light.position = Vector3(0.0, 1.6, 0.0)
	barrel.add_child(_fire_light)
	# Flames, sparks and a little smoke.
	var flames := _particles("Flames", 26, 0.8, _additive_material(Color(1.0, 0.62, 0.22), 3.2))
	flames.position = Vector3(0.0, 1.05, 0.0)
	var process := flames.process_material as ParticleProcessMaterial
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.22
	process.direction = Vector3.UP
	process.spread = 8.0
	process.initial_velocity_min = 0.7
	process.initial_velocity_max = 1.2
	process.gravity = Vector3(0.0, 0.4, 0.0)
	process.scale_min = 0.6
	process.scale_max = 1.0
	process.scale_curve = _curve_texture([Vector2(0.0, 0.7), Vector2(0.3, 1.0), Vector2(1.0, 0.1)])
	process.color_ramp = _gradient_texture([Color(1.0, 0.95, 0.7, 0.0), Color(1.0, 0.8, 0.35, 1.0), Color(1.0, 0.4, 0.1, 0.8),
		Color(0.6, 0.15, 0.05, 0.0)], [0.0, 0.15, 0.55, 1.0])
	(flames.draw_pass_1 as QuadMesh).size = Vector2(0.45, 0.6)
	barrel.add_child(flames)
	var sparks := _particles("Sparks", 14, 2.2, _additive_material(Color(1.0, 0.6, 0.2), 6.0))
	sparks.position = Vector3(0.0, 1.15, 0.0)
	process = sparks.process_material as ParticleProcessMaterial
	process.direction = Vector3.UP
	process.spread = 22.0
	process.initial_velocity_min = 1.4
	process.initial_velocity_max = 2.6
	process.gravity = Vector3(0.3, -0.6, -0.2)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 1.6
	process.turbulence_influence_min = 0.05
	process.turbulence_influence_max = 0.15
	process.color_ramp = _gradient_texture([Color(1.0, 0.8, 0.4, 1.0), Color(1.0, 0.45, 0.1, 1.0), Color(0.8, 0.2, 0.05, 0.0)],
		[0.0, 0.6, 1.0])
	(sparks.draw_pass_1 as QuadMesh).size = Vector2(0.05, 0.05)
	barrel.add_child(sparks)
	var smoke := _smoke("Smoke", 10, 4.5, 0.55)
	smoke.position = Vector3(0.0, 1.7, 0.0)
	barrel.add_child(smoke)
	_fire = [flames, sparks, smoke]


# --- Chimney ---------------------------------------------------------------------------

func _build_chimney_smoke() -> void:
	var scene_root: Node = get_parent()
	var hall: Node3D = scene_root.get_node_or_null(HALL) as Node3D if scene_root != null else null
	if hall == null:
		return
	var smoke := _smoke("ChimneySmoke", 16, 7.0, 0.42)
	add_child(smoke)
	smoke.global_position = hall.to_global(CHIMNEY_TOP)


func _smoke(smoke_name: String, amount: int, lifetime: float, opacity: float) -> GPUParticles3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft_dot()
	material.albedo_color = Color(0.78, 0.78, 0.8, 1.0)
	material.roughness = 1.0
	material.disable_receive_shadows = true
	_smoke_materials.append(material)
	var smoke := _particles(smoke_name, amount, lifetime, material)
	var process := smoke.process_material as ParticleProcessMaterial
	process.direction = Vector3.UP
	process.spread = 10.0
	process.initial_velocity_min = 0.35
	process.initial_velocity_max = 0.6
	# Drifts with the wind (grass and trees lean the same way).
	process.gravity = Vector3(0.22, 0.05, 0.1)
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.angular_velocity_min = -12.0
	process.angular_velocity_max = 12.0
	process.scale_min = 0.8
	process.scale_max = 1.2
	process.scale_curve = _curve_texture([Vector2(0.0, 0.35), Vector2(1.0, 1.0)])
	process.color_ramp = _gradient_texture([Color(1, 1, 1, 0.0), Color(1, 1, 1, opacity), Color(1, 1, 1, opacity * 0.6),
		Color(1, 1, 1, 0.0)], [0.0, 0.12, 0.55, 1.0])
	(smoke.draw_pass_1 as QuadMesh).size = Vector2(1.6, 1.6)
	return smoke


# --- Fireflies -----------------------------------------------------------------------

func _firefly_swarm(area: AABB) -> GPUParticles3D:
	var swarm := _particles("Fireflies", int(clampf(area.size.x * area.size.z * 0.18, 12.0, 48.0)), 7.0,
		_additive_material(Color(0.78, 1.0, 0.42), 6.5))
	swarm.emitting = false
	swarm.preprocess = 0.0
	add_child(swarm)
	swarm.position = area.position + area.size * 0.5
	swarm.visibility_aabb = AABB(-area.size * 0.5 - Vector3.ONE * 2.0, area.size + Vector3.ONE * 4.0)
	var process := swarm.process_material as ParticleProcessMaterial
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = area.size * 0.5
	process.direction = Vector3.UP
	process.spread = 180.0
	process.initial_velocity_min = 0.05
	process.initial_velocity_max = 0.25
	process.gravity = Vector3.ZERO
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 2.0
	process.turbulence_noise_scale = 3.0
	process.turbulence_influence_min = 0.04
	process.turbulence_influence_max = 0.1
	# Each one blinks a few times in its life.
	process.color_ramp = _gradient_texture([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.9),
		Color(1, 1, 1, 0.05), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)], [0.0, 0.12, 0.3, 0.45, 0.62, 0.8, 1.0])
	(swarm.draw_pass_1 as QuadMesh).size = Vector2(0.13, 0.13)
	return swarm


# --- Helpers ---------------------------------------------------------------------------

func _particles(particles_name: String, amount: int, lifetime: float, material: Material) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = particles_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.randomness = 0.4
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(8.0, 10.0, 8.0))
	particles.process_material = ParticleProcessMaterial.new()
	var quad := QuadMesh.new()
	quad.material = material
	particles.draw_pass_1 = quad
	return particles


func _additive_material(colour: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft_dot()
	material.albedo_color = Color(colour.r * energy, colour.g * energy, colour.b * energy, 1.0)
	material.disable_receive_shadows = true
	return material


func _soft_dot() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.45, Color(1, 1, 1, 0.55))
	texture.gradient = gradient
	return texture


func _gradient_texture(colours: Array[Color], offsets: Array[float]) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colours)
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture


func _curve_texture(points: Array[Vector2]) -> CurveTexture:
	var curve := Curve.new()
	for point: Vector2 in points:
		curve.add_point(point)
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture
