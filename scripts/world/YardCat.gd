class_name YardCat
extends Interactable
## Rost, the yard cat (docs/yard-life.md, Phase 6 T4). Turns up on the third
## day and stays: wanders between a few favourite spots, sits, grooms, sleeps
## in the sun and lets itself be petted (E). Petting gives nothing but a purr
## and a little heart; a cat is not a resource. Pure presentation apart from a
## counter for the statistics.

enum State { WALK, SIT, GROOM, SLEEP, PETTED }

const MODEL := "res://assets/models/yard_cat.glb"
const SPEED := 0.85
const TURN_SPEED := 5.0
## Seconds per state: [min, max].
const SIT_TIME := [6.0, 14.0]
const GROOM_TIME := [4.0, 7.0]
const SLEEP_TIME := [25.0, 45.0]
const PETTED_TIME := 3.5
## Does not stop for the player closer than this while sleeping (nor wakes).
const NOTICE_DISTANCE := 1.8
const PET_COOLDOWN := 20.0
## From this day the cat lives on the yard.
const FIRST_DAY := 3

signal petted

## Favourite spots on the yard (the scene sets them; world positions).
var spots: Array[Vector3] = []
## Who the cat looks at when close (the player).
var watch: Node3D
## The yard's walkable grid (the scene sets it): the cat walks around things.
var navigation: YardNavigation
var state: State = State.SIT
var pets: int = 0
var _target: Vector3
## Waypoints to the target (empty: straight there).
var _path: Array[Vector3] = []
var _timer: float = 3.0
var _phase: float = 0.0
var _cooldown: float = 0.0
var _model: Node3D
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _body_rest: Vector3
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	object_id = "yard_cat"
	name_key = "cat.name"
	action_key = "ui.action.pet"
	description_key = "cat.description"
	highlight_radius = 0.45


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.3
	shape.shape = sphere
	shape.position = Vector3(0, 0.2, 0)
	add_child(shape)
	var scene: PackedScene = load(MODEL) as PackedScene
	if scene != null:
		_model = scene.instantiate() as Node3D
		_model.name = "Model"
		add_child(_model)
		_body = _model.find_child("Body", true, false) as Node3D
		_head = _model.find_child("Head", true, false) as Node3D
		_tail = _model.find_child("Tail", true, false) as Node3D
		for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
			var leg: Node3D = _model.find_child(leg_name, true, false) as Node3D
			if leg != null:
				_legs.append(leg)
		if _body != null:
			_body_rest = _body.position
	_rng.randomize()
	_phase = _rng.randf() * TAU
	super._ready()


func get_selection_priority() -> int:
	return -1


func is_interaction_available() -> bool:
	return visible and _cooldown <= 0.0


func interact(_context: InteractionContext) -> Dictionary:
	if not is_interaction_available():
		return make_result(false, "cat.busy")
	pets += 1
	_cooldown = PET_COOLDOWN
	_enter(State.PETTED)
	petted.emit()
	return make_result(true, "cat.petted", {"count": pets})


func _process(delta: float) -> void:
	if not visible:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_phase += delta
	_timer -= delta
	match state:
		State.WALK:
			_walk(delta)
		_:
			if _timer <= 0.0:
				_next()
	if state != State.SLEEP and state != State.WALK and watch != null \
			and global_position.distance_to(watch.global_position) < NOTICE_DISTANCE:
		_face(watch.global_position, delta)
	_animate(delta)


func _walk(delta: float) -> void:
	var goal: Vector3 = _path[0] if not _path.is_empty() else _target
	var offset: Vector3 = goal - global_position
	offset.y = 0.0
	if offset.length() < 0.1:
		if not _path.is_empty():
			_path.remove_at(0)
			if not _path.is_empty():
				return
		_enter(State.SIT if _rng.randf() < 0.6 else State.GROOM)
		return
	if watch != null and global_position.distance_to(watch.global_position) < 0.9:
		_enter(State.SIT)
		return
	_face(goal, delta)
	global_position += offset.normalized() * minf(SPEED * delta, offset.length())


## Turns the cat towards a point (the model faces +Z).
func _face(point: Vector3, delta: float) -> void:
	var flat: Vector3 = point - global_position
	flat.y = 0.0
	if flat.length() < 0.01:
		return
	rotation.y = rotate_toward(rotation.y, atan2(flat.x, flat.z), TURN_SPEED * delta)


func _next() -> void:
	var roll: float = _rng.randf()
	if state == State.SIT and roll < 0.25:
		_enter(State.SLEEP)
	elif roll < 0.15:
		_enter(State.GROOM)
	elif not spots.is_empty():
		_target = spots[_rng.randi_range(0, spots.size() - 1)]
		_path.clear()
		if navigation != null:
			_path = navigation.find_path(global_position, _target)
			if _path.is_empty():
				# No way there with the yard as it is built: stay a while.
				_enter(State.SIT)
				return
			_target = _path[-1]
		_enter(State.WALK)
	else:
		_enter(State.SIT)


func _enter(new_state: State) -> void:
	state = new_state
	match new_state:
		State.SIT:
			_timer = _rng.randf_range(SIT_TIME[0], SIT_TIME[1])
		State.GROOM:
			_timer = _rng.randf_range(GROOM_TIME[0], GROOM_TIME[1])
		State.SLEEP:
			_timer = _rng.randf_range(SLEEP_TIME[0], SLEEP_TIME[1])
		State.PETTED:
			_timer = PETTED_TIME
		State.WALK:
			_timer = 60.0


## Moves the pivot groups: trot, sit, groom, sleep curled up.
func _animate(delta: float) -> void:
	if _body == null:
		return
	var walking: bool = state == State.WALK
	var low: float = 0.0
	var tilt: float = 0.0
	match state:
		State.SIT, State.PETTED:
			tilt = -0.35
			low = 0.03
		State.GROOM:
			tilt = -0.3
			low = 0.03
		State.SLEEP:
			low = 0.11
	_body.position.y = lerpf(_body.position.y, _body_rest.y - low + (sin(_phase * 10.0) * 0.006 if walking else 0.0),
		delta * 6.0)
	_body.rotation.x = lerpf(_body.rotation.x, tilt, delta * 5.0)
	for index: int in _legs.size():
		var leg: Node3D = _legs[index]
		var swing: float = sin(_phase * 10.0 + (PI if index in [1, 2] else 0.0)) * 0.55 if walking else 0.0
		var fold: float = 0.0
		if state == State.SLEEP:
			fold = 1.3 if index < 2 else -1.3
		elif state in [State.SIT, State.GROOM, State.PETTED] and index >= 2:
			fold = -1.1
		leg.rotation.x = lerpf(leg.rotation.x, swing + fold, delta * 8.0)
		leg.position.y = lerpf(leg.position.y, 0.15 - (0.08 if state == State.SLEEP else 0.0), delta * 6.0)
	if _tail != null:
		var sway: float = sin(_phase * (2.0 if state != State.PETTED else 5.0)) * (0.25 if state != State.SLEEP else 0.05)
		_tail.rotation.z = sway
		_tail.rotation.x = lerpf(_tail.rotation.x, 1.1 if state == State.SLEEP else (-0.2 if state == State.PETTED else 0.0),
			delta * 4.0)
	if _head != null:
		var nod: float = 0.0
		if state == State.GROOM:
			nod = 0.5 + sin(_phase * 9.0) * 0.15
		elif state == State.SLEEP:
			nod = 0.45
		elif state == State.PETTED:
			nod = -0.2 + sin(_phase * 3.0) * 0.08
		_head.rotation.x = lerpf(_head.rotation.x, nod, delta * 6.0)
		_head.rotation.z = lerpf(_head.rotation.z, 0.35 if state == State.PETTED else 0.0, delta * 4.0)


func is_sleeping() -> bool:
	return state == State.SLEEP


func get_save_state() -> Dictionary:
	return {"pets": pets, "x": snappedf(global_position.x, 0.01), "z": snappedf(global_position.z, 0.01)}


func apply_save_state(state_data: Dictionary) -> void:
	pets = maxi(0, int(state_data.get("pets", 0)))
	if state_data.has("x") and state_data.has("z") and is_inside_tree():
		global_position = Vector3(float(state_data["x"]), global_position.y, float(state_data["z"]))
