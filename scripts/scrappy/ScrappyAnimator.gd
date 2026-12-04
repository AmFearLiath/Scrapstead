extends Node
## Procedural expression for Scrappy (scrappy-companion.md sections 14 and 25):
## blinking eye shutters, curious head tilt, antenna wobble, rolling wheels,
## a happy hop and a little wobble when starting or stopping. Visual only.

@export var blink_interval: Vector2 = Vector2(2.5, 6.0)

var _body: CharacterBody3D
var _model: Node3D
var _head: Node3D
var _antenna: Node3D
var _lids: Array[Node3D] = []
var _lid_rest: Array[Vector3] = []
var _wheels: Array[Node3D] = []
## Leg drive (docs/scrappy-modules.md): LegL/LegR swing while he walks.
var _legs: Array[Node3D] = []
var _body_part: Node3D
var _time: float = 0.0
var _blink_timer: float = 2.0
var _blink: float = 0.0
var _antenna_swing: Vector2 = Vector2.ZERO
var _antenna_velocity: Vector2 = Vector2.ZERO
var _previous_speed: float = 0.0
var _hop: float = 0.0
var _talk: float = 0.0
var _rng := RandomNumberGenerator.new()
## Moods without words (docs/scrappy-work.md, Etappe 3): a head lamp whose
## colour shows his mood, eyes that squint or droop, a newspaper and Zzz.
var _lamp: MeshInstance3D
var _lamp_light: OmniLight3D
## 0 by day, 1 at night (docs/day-rhythm.md): the head lamp shines brighter.
var night: float = 0.0
var _lamp_material: StandardMaterial3D
var _eyes: Array[Node3D] = []
var _paper: Node3D
var _zzz: Label3D
var _spin: float = 0.0

const MOOD_COLOURS: Dictionary = {
	"": Color(1.0, 0.86, 0.55), "content": Color(1.0, 0.86, 0.55), "curious": Color(0.95, 0.97, 1.0),
	"working": Color(1.0, 0.55, 0.2), "happy": Color(0.55, 1.0, 0.45), "sulky": Color(0.35, 0.5, 1.0),
	"reading": Color(1.0, 0.92, 0.7), "sleepy": Color(0.3, 0.25, 0.2), "napping": Color(0.15, 0.12, 0.1),
}


## Call again after the model was rebuilt (new parts fitted).
func setup(body: CharacterBody3D, model: Node3D) -> void:
	_body = body
	_model = model
	_lids.clear()
	_lid_rest.clear()
	_wheels.clear()
	_legs.clear()
	_head = model.get_node_or_null("Head")
	_antenna = _head.get_node_or_null("Antenna") if _head != null else null
	_body_part = model.get_node_or_null("Body")
	_eyes.clear()
	for side: String in ["EyeL", "EyeR"]:
		var eye: Node3D = _head.get_node_or_null(side) as Node3D if _head != null else null
		if eye != null:
			_eyes.append(eye)
		var lid: Node3D = _head.get_node_or_null("%s/Lid%s" % [side, side.right(1)]) if _head != null else null
		if lid != null:
			_lids.append(lid)
			_lid_rest.append(lid.position)
	var chassis: Node3D = model.get_node_or_null("Chassis")
	if chassis != null:
		for child: Node in chassis.get_children():
			if child.name.begins_with("Wheel"):
				_wheels.append(child)
			elif child.name.begins_with("Leg"):
				_legs.append(child)
	_rng.randomize()
	_build_mood_props()


func _build_mood_props() -> void:
	_lamp = null
	_paper = null
	_zzz = null
	if _head == null:
		return
	# setup() may run again on the same model: no second set of props.
	for old_name: String in ["MoodLamp", "Newspaper", "Zzz"]:
		var old: Node = _head.get_node_or_null(old_name)
		if old != null:
			_head.remove_child(old)
			old.free()
	_lamp = MeshInstance3D.new()
	_lamp.name = "MoodLamp"
	var bulb := SphereMesh.new()
	bulb.radius = 0.028
	bulb.height = 0.05
	_lamp.mesh = bulb
	_lamp_material = StandardMaterial3D.new()
	_lamp_material.emission_enabled = true
	_lamp_material.emission_energy_multiplier = 2.0
	_lamp.material_override = _lamp_material
	_lamp.position = Vector3(0.0, 0.3, 0.1)
	_head.add_child(_lamp)
	_lamp_light = OmniLight3D.new()
	_lamp_light.omni_range = 1.3
	_lamp_light.light_energy = 0.5
	_lamp_light.set_meta("own_energy", true)
	_lamp.add_child(_lamp_light)
	# The newspaper - he holds it upside down, of course.
	_paper = Node3D.new()
	_paper.name = "Newspaper"
	var sheet := MeshInstance3D.new()
	var paper_mesh := BoxMesh.new()
	paper_mesh.size = Vector3(0.34, 0.24, 0.006)
	sheet.mesh = paper_mesh
	var paper_material := StandardMaterial3D.new()
	paper_material.albedo_color = Color(0.93, 0.9, 0.8)
	sheet.material_override = paper_material
	_paper.add_child(sheet)
	for row: int in 4:
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.28 if row > 0 else 0.18, 0.02 if row > 0 else 0.04, 0.002)
		line.mesh = line_mesh
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color(0.2, 0.18, 0.17)
		line.material_override = ink
		# Headline at the bottom: upside down.
		line.position = Vector3(0.0, -0.085 if row == 0 else 0.1 - row * 0.05, 0.004)
		_paper.add_child(line)
	_paper.position = Vector3(0.0, 0.12, 0.3)
	_paper.visible = false
	_head.add_child(_paper)
	_zzz = Label3D.new()
	_zzz.name = "Zzz"
	_zzz.text = "z Z z"
	_zzz.font_size = 48
	_zzz.outline_size = 8
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.modulate = Color(0.85, 0.9, 1.0)
	_zzz.position = Vector3(0.15, 0.55, 0.0)
	_zzz.visible = false
	_head.add_child(_zzz)


## Dances for a moment (record sale, rank up, project done) - see ScrappyDays.
func _update_mood_props(delta: float, mood: String) -> void:
	if _lamp_material != null:
		var colour: Color = MOOD_COLOURS.get(mood, MOOD_COLOURS[""])
		if mood == "dancing":
			colour = Color.from_hsv(fmod(_time * 0.8, 1.0), 0.6, 1.0)
		_lamp_material.albedo_color = colour
		_lamp_material.emission = colour
		_lamp_light.light_color = colour
		_lamp_light.light_energy = 0.0 if mood in ["sleepy", "napping"] else lerpf(0.4, 1.4, night)
	if _paper != null:
		_paper.visible = mood == "reading"
	if _zzz != null:
		_zzz.visible = mood == "napping"
		_zzz.position.y = 0.55 + fmod(_time * 0.3, 0.2)
	var squint: float = 1.0
	match mood:
		"happy", "dancing":
			squint = 0.6
		"sulky":
			squint = 0.75
	for eye: Node3D in _eyes:
		eye.scale = eye.scale.lerp(Vector3(1.0, squint, 1.0), 1.0 - exp(-10.0 * delta))
	if mood == "dancing":
		_spin += delta * 7.0
		_model.rotation.y = _spin
		_model.position.y += absf(sin(_time * 9.0)) * 0.12
	elif _spin != 0.0:
		_spin = 0.0
		_model.rotation.y = 0.0
	if mood == "sulky":
		# Turned away, arms down, a little huff now and then.
		_model.rotation.y = lerpf(_model.rotation.y, PI * 0.8, 1.0 - exp(-3.0 * delta))
	elif mood != "dancing" and absf(_model.rotation.y) > 0.001:
		_model.rotation.y = lerpf(_model.rotation.y, 0.0, 1.0 - exp(-5.0 * delta))


## Small jump of joy (e.g. after the repair or a big sale).
func hop() -> void:
	_hop = 1.0


## Head bobs while a speech bubble is shown.
func set_talking(talking: bool) -> void:
	_talk = 1.0 if talking else 0.0


func _process(delta: float) -> void:
	if _model == null or not _body.visible:
		return
	_time += delta
	var speed: float = Vector2(_body.velocity.x, _body.velocity.z).length()
	_update_blink(delta)
	_update_antenna(delta, speed)
	for wheel: Node3D in _wheels:
		wheel.rotation.x += speed * delta / 0.045
	for index: int in _legs.size():
		var phase: float = PI if index % 2 == 1 else 0.0
		_legs[index].rotation.x = sin(_time * 9.0 + phase) * 0.45 * minf(speed, 1.0)
	_hop = maxf(0.0, _hop - delta * 2.2)
	var hop_height: float = sin(_hop * PI) * 0.18 if _hop > 0.0 else 0.0
	_model.position.y = hop_height + absf(sin(_time * 14.0)) * 0.01 * minf(speed, 1.0)
	# Hover drive (S4): he floats and sways a little; the unicycle wobbles.
	var terrain: String = _body.build.get_terrain() if "build" in _body and _body.build != null else ""
	if terrain == "hover":
		_model.position.y += 0.06 + sin(_time * 2.6) * 0.025
	var drive_id: String = ""
	if "build" in _body and _body.build != null and _body.build.get_equipped("drive") != null:
		drive_id = _body.build.get_equipped("drive").id
	_model.rotation.z = sin(_time * 3.1) * 0.08 if drive_id == "drive_unicycle" else 0.0
	if _body_part != null:
		_body_part.rotation.z = sin(_time * 9.0) * 0.03 * minf(speed, 1.0) + (speed - _previous_speed) * 0.02
	# Moods without words (docs/scrappy-life.md): working, sleepy, content.
	var mood: String = _body.get_mood() if _body.has_method("get_mood") else ""
	if _head != null:
		var look: Node3D = _body.get_look_target() if _body.has_method("get_look_target") else null
		var tilt: float = 0.35 if look != null else sin(_time * 0.7) * 0.06
		var nod: float = sin(_time * 11.0) * 0.06 * _talk + (0.15 if look != null else 0.0)
		var turn: float = sin(_time * 0.45) * 0.25 * (1.0 - minf(speed, 1.0))
		match mood:
			"working":
				nod += 0.35 + sin(_time * 16.0) * 0.12
				tilt = sin(_time * 3.0) * 0.15
				turn = 0.0
			"sleepy":
				nod += 0.45
				tilt = 0.25
				turn = sin(_time * 0.3) * 0.08
			"content":
				tilt = sin(_time * 1.6) * 0.18
				turn = sin(_time * 0.8) * 0.15
			"happy", "dancing":
				tilt = sin(_time * 6.0) * 0.25
				nod += sin(_time * 12.0) * 0.08
			"sulky":
				nod += 0.3
				tilt = 0.0
				turn = 0.0
			"reading":
				nod += 0.25
				tilt = sin(_time * 0.5) * 0.08
				turn = 0.0
			"napping":
				nod += 0.55
				tilt = 0.35
				turn = 0.0
		_head.rotation.z = lerpf(_head.rotation.z, tilt, 1.0 - exp(-4.0 * delta))
		_head.rotation.x = lerpf(_head.rotation.x, nod, 1.0 - exp(-8.0 * delta))
		_head.rotation.y = lerpf(_head.rotation.y, turn, 1.0 - exp(-4.0 * delta))
	if mood == "working" and _body_part != null:
		_body_part.rotation.z = sin(_time * 18.0) * 0.04
	_update_mood_props(delta, mood)
	_previous_speed = speed


func _update_blink(delta: float) -> void:
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink = 1.0
		_blink_timer = _rng.randf_range(blink_interval.x, blink_interval.y)
	_blink = maxf(0.0, _blink - delta * 7.0)
	var closed: float = sin(_blink * PI)
	var mood: String = _body.get_mood() if _body.has_method("get_mood") else ""
	if mood == "sleepy":
		closed = maxf(closed, 0.65)
	elif mood == "napping":
		closed = 1.0
	elif mood == "sulky":
		closed = maxf(closed, 0.4)
	for index: int in _lids.size():
		var rest: Vector3 = _lid_rest[index]
		_lids[index].position = Vector3(rest.x, lerpf(rest.y, 0.0, closed), rest.z)
		_lids[index].scale = Vector3(1.0, lerpf(1.0, 4.2, closed), 1.0)


func _update_antenna(delta: float, speed: float) -> void:
	if _antenna == null:
		return
	# Damped spring: the antenna lags behind accelerations.
	var push: float = (speed - _previous_speed) * 6.0
	_antenna_velocity += Vector2(-push, 0.0) - _antenna_swing * 60.0 * delta * 10.0
	_antenna_velocity *= exp(-6.0 * delta)
	_antenna_swing += _antenna_velocity * delta
	_antenna.rotation.x = clampf(_antenna_swing.x, -0.5, 0.5)
	_antenna.rotation.z = sin(_time * 3.0) * 0.05
