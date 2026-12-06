class_name YardBirds
extends Node3D
## Sparrows (docs/yard-life.md, Phase 6 T4): now and then a small flock flies
## in, lands on a perch (fence, roof edge, the ground), hops and pecks, and
## flies off again: after a while, when somebody comes close, in the rain and
## at night they stay away. Pure presentation.

const MODEL := "res://assets/models/sparrow.glb"
const FLOCK_MIN := 3
const FLOCK_MAX := 6
## Seconds between flocks.
const PAUSE := [35.0, 80.0]
const STAY := [14.0, 30.0]
const FLY_SPEED := 7.0
## Game scale: true to size a sparrow is a pebble in the yard view.
const SIZE := [1.6, 1.9]
## The model's centre is its belly: lifted by this (times the scale) to stand.
const LIFT := 0.045
const SCARE_DISTANCE := 2.6
## Where flocks come from and go to (relative to the landing spot).
const FAR := 26.0

## Landing spots (world positions); set by the scene.
var perches: Array[Vector3] = []
## Somebody who scares them (the player).
var watch: Node3D
## Set by the scene: false at night and in the rain.
var allowed: bool = true
var _scene: PackedScene
var _birds: Array[Dictionary] = []
var _timer: float = 8.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_scene = load(MODEL) as PackedScene


func has_flock() -> bool:
	return not _birds.is_empty()


## Sends a flock in right now (tests, captures). Returns the number of birds.
func call_flock(perch: Vector3 = Vector3.INF) -> int:
	if _scene == null or perches.is_empty() and perch == Vector3.INF:
		return 0
	var spot: Vector3 = perch if perch != Vector3.INF else perches[_rng.randi_range(0, perches.size() - 1)]
	var from: Vector3 = spot + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized() \
		* FAR + Vector3(0, 9, 0)
	var count: int = _rng.randi_range(FLOCK_MIN, FLOCK_MAX)
	for index: int in count:
		var bird: Node3D = _scene.instantiate() as Node3D
		add_child(bird)
		var start: Vector3 = from + Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.5, 1.5))
		var size: float = _rng.randf_range(SIZE[0], SIZE[1])
		var land: Vector3 = spot + Vector3(_rng.randf_range(-0.7, 0.7), LIFT * size, _rng.randf_range(-0.35, 0.35))
		bird.global_position = start
		bird.scale = Vector3.ONE * size
		_birds.append({"node": bird, "state": "in", "land": land, "stay": _rng.randf_range(STAY[0], STAY[1]),
			"hop": _rng.randf_range(0.5, 2.0), "phase": _rng.randf() * TAU,
			"wings": [bird.find_child("WingL", true, false), bird.find_child("WingR", true, false)]})
	return count


## All birds fly off.
func scare() -> void:
	for bird: Dictionary in _birds:
		if bird["state"] != "out":
			_fly_off(bird)


func _fly_off(bird: Dictionary) -> void:
	bird["state"] = "out"
	var node: Node3D = bird["node"]
	var away: Vector3 = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
	bird["land"] = node.global_position + away * FAR + Vector3(0, 10, 0)


func _process(delta: float) -> void:
	_timer -= delta
	if _birds.is_empty() and _timer <= 0.0:
		_timer = _rng.randf_range(PAUSE[0], PAUSE[1])
		if allowed:
			call_flock()
	if not allowed:
		scare()
	var close: bool = false
	for bird: Dictionary in _birds:
		var node: Node3D = bird["node"]
		if watch != null and bird["state"] == "sit" and node.global_position.distance_to(watch.global_position) < SCARE_DISTANCE:
			close = true
	if close:
		scare()
	for index: int in range(_birds.size() - 1, -1, -1):
		if _update_bird(_birds[index], delta):
			(_birds[index]["node"] as Node3D).queue_free()
			_birds.remove_at(index)


## Returns true when the bird has left.
func _update_bird(bird: Dictionary, delta: float) -> bool:
	var node: Node3D = bird["node"]
	bird["phase"] = float(bird["phase"]) + delta
	var flying: bool = bird["state"] != "sit"
	var flap: float = sin(float(bird["phase"]) * 26.0) * 1.0 if flying else -1.25
	for wing: Variant in bird["wings"]:
		if wing is Node3D:
			var sign_value: float = -1.0 if str((wing as Node3D).name).ends_with("L") else 1.0
			(wing as Node3D).rotation.z = flap * sign_value * (0.9 if flying else 1.0)
	if flying:
		var target: Vector3 = bird["land"]
		var offset: Vector3 = target - node.global_position
		var step: float = FLY_SPEED * delta
		_face(node, offset)
		if offset.length() <= step:
			node.global_position = target
			if bird["state"] == "out":
				return true
			bird["state"] = "sit"
		else:
			node.global_position += offset.normalized() * step
		return false
	# Sitting: hop now and then, peck, look around.
	bird["stay"] = float(bird["stay"]) - delta
	bird["hop"] = float(bird["hop"]) - delta
	if float(bird["stay"]) <= 0.0:
		_fly_off(bird)
		return false
	if float(bird["hop"]) <= 0.0:
		bird["hop"] = _rng.randf_range(0.8, 2.6)
		var hop: Vector3 = Vector3(_rng.randf_range(-0.15, 0.15), 0.0, _rng.randf_range(-0.15, 0.15))
		var land: Vector3 = bird["land"]
		bird["land"] = land + hop
		_face(node, hop)
		var tween: Tween = node.create_tween()
		tween.tween_property(node, "global_position", land + hop + Vector3(0, 0.06, 0), 0.08)
		tween.tween_property(node, "global_position", land + hop, 0.08)
	node.rotation.x = 0.35 if fmod(float(bird["phase"]), 1.7) < 0.25 else 0.0
	return false


static func _face(node: Node3D, direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() > 0.001:
		node.rotation.y = atan2(flat.x, flat.z)


func bird_count() -> int:
	return _birds.size()


## Distance from a point to the nearest bird (INF without birds).
func distance_to_nearest(from: Vector3) -> float:
	var best: float = INF
	for bird: Dictionary in _birds:
		best = minf(best, (bird["node"] as Node3D).global_position.distance_to(from))
	return best
