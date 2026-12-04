class_name NeighborVisitor
extends CharacterBody3D
## A neighbour on a visit (docs/neighbors.md): comes in through the gate,
## walks up to whom they came for, stays a while chatting and leaves again.
## Built in code; the scene decides what is said (signals).

signal arrived(visitor: NeighborVisitor)
## Time for another line while staying.
signal chatter(visitor: NeighborVisitor)
## The player pressed E on them.
signal talk_requested(visitor: NeighborVisitor)
## On their way out.
signal leaving(visitor: NeighborVisitor)
signal left(visitor: NeighborVisitor)

enum State { ARRIVING, STAYING, LEAVING, GONE }

const STAY_SECONDS := 55.0
const CHATTER_SECONDS := Vector2(9.0, 15.0)

var id: String = ""
var move_speed: float = 1.6
var navigation: YardNavigation
var state: State = State.ARRIVING
## Whom they came for (may be gone by now) and where they stand.
var goal: Node3D
var goal_point: Vector3
var exit_point: Vector3
var chatter_count: int = 0
var _greeted: bool = false
## People walk off; they follow after this many metres.
const FOLLOW_DISTANCE := 3.5
var _path: Array[Vector3] = []
var _stay: float = STAY_SECONDS
var _chatter_timer: float = 6.0
var _stuck: float = 0.0
var _last_position: Vector3
var _visual: Node3D
var _animator: Node


## Builds the body: model, animator, speech anchor and the talk target.
func build(neighbor_id: String) -> void:
	id = neighbor_id
	name = "Neighbor_" + id
	var person: Dictionary = Neighbors.PEOPLE.get(id, {})
	move_speed = float(person.get("speed", 1.6))
	# They walk planned paths (and through the gate, which the yard's edge
	# barrier would block), so they collide with nothing.
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 1.5 if id == "lotte" else 1.7
	shape.shape = capsule
	shape.position = Vector3(0, capsule.height * 0.5, 0)
	add_child(shape)
	_visual = Node3D.new()
	_visual.name = "VisualRoot"
	add_child(_visual)
	var scene: PackedScene = load(str(person.get("model", ""))) as PackedScene
	var model: Node3D = scene.instantiate() if scene != null else Node3D.new()
	model.name = "Model"
	_visual.add_child(model)
	var anchor := Marker3D.new()
	anchor.name = "SpeechAnchor"
	anchor.position = Vector3(0, 1.45 if id == "lotte" else 2.0, 0)
	add_child(anchor)
	var talk := NeighborTalk.new()
	talk.name = "Talk"
	talk.visitor = self
	talk.object_id = "neighbor_" + id
	talk.name_key = Neighbors.get_name_key(id)
	talk.action_key = "ui.action.chat"
	talk.description_key = "neighbor.%s.description" % id
	talk.collision_layer = 4
	talk.collision_mask = 0
	var reach := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	reach.shape = sphere
	reach.position = Vector3(0, 0.9, 0)
	talk.add_child(reach)
	add_child(talk)
	_animator = load("res://scripts/player/PlayerAnimator.gd").new()
	_animator.name = "Animator"
	add_child(_animator)
	_animator.setup(self, null, model)


## Sends them from `from` (outside the gate) via `through` to `point`.
func start(from: Vector3, through: Vector3, point: Vector3, target: Node3D) -> void:
	global_position = from
	exit_point = from
	goal = target
	goal_point = point
	_last_position = from
	_path = [through]
	_path.append_array(_path_between(through, point))
	state = State.ARRIVING


func is_staying() -> bool:
	return state == State.STAYING


func is_gone() -> bool:
	return state == State.GONE


## Talking keeps them a little longer.
func extend_stay(seconds: float) -> void:
	if state == State.STAYING:
		_stay = maxf(_stay, seconds)


func leave() -> void:
	if state == State.LEAVING or state == State.GONE:
		return
	var gate: Vector3 = Vector3(exit_point.x, 0, exit_point.z - 5.5)
	_path = _path_between(global_position, gate)
	_path.append(exit_point)
	state = State.LEAVING
	leaving.emit(self)


## Puts them at their spot right away (tests, screenshots).
func skip_to_goal() -> void:
	global_position = goal_point
	_path.clear()
	_arrive()


func _path_between(from: Vector3, to: Vector3) -> Array[Vector3]:
	if navigation != null and navigation.is_ready():
		var found: Array[Vector3] = navigation.find_path(from, to)
		if not found.is_empty():
			return found
	return [to]


func _physics_process(delta: float) -> void:
	var target := Vector3.ZERO
	match state:
		State.ARRIVING, State.LEAVING:
			target = _follow(delta)
			if _path.is_empty():
				if state == State.ARRIVING:
					_arrive()
				else:
					state = State.GONE
					left.emit(self)
					return
		State.STAYING:
			_stay -= delta
			_chatter_timer -= delta
			if is_instance_valid(goal):
				_face_towards(goal.global_position, delta)
				if not goal is Interactable and _flat_distance(goal.global_position) > FOLLOW_DISTANCE:
					var back: Vector3 = (global_position - goal.global_position)
					back.y = 0.0
					goal_point = goal.global_position + back.normalized() * 1.3
					goal_point.y = 0.0
					_path = _path_between(global_position, goal_point)
					state = State.ARRIVING
			if _chatter_timer <= 0.0:
				_chatter_timer = randf_range(CHATTER_SECONDS.x, CHATTER_SECONDS.y)
				chatter_count += 1
				chatter.emit(self)
			if _stay <= 0.0:
				leave()
		State.GONE:
			return
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(target, 10.0 * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	# They walk on the yard's ground (and the road outside, which has no floor).
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0
	if horizontal.length() > 0.3:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(horizontal.x, horizontal.z), 1.0 - exp(-9.0 * delta))


func _arrive() -> void:
	state = State.STAYING
	if not _greeted:
		_stay = STAY_SECONDS
		_chatter_timer = 5.0
	velocity = Vector3.ZERO
	if is_instance_valid(goal):
		var to_goal: Vector3 = goal.global_position - global_position
		_visual.rotation.y = atan2(to_goal.x, to_goal.z)
	if not _greeted:
		_greeted = true
		arrived.emit(self)


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _follow(delta: float) -> Vector3:
	if _path.is_empty():
		return Vector3.ZERO
	var to_point: Vector3 = _path[0] - global_position
	to_point.y = 0.0
	if to_point.length() <= (0.3 if _path.size() == 1 else 0.45):
		_path.remove_at(0)
		_stuck = 0.0
		return Vector3.ZERO
	var moved: Vector3 = global_position - _last_position
	moved.y = 0.0
	_last_position = global_position
	_stuck = _stuck + delta if moved.length() < move_speed * delta * 0.25 else maxf(0.0, _stuck - delta)
	if _stuck > 2.5:
		# Never stuck for good: step past to the next waypoint.
		global_position = Vector3(_path[0].x, global_position.y, _path[0].z)
		_stuck = 0.0
	return to_point.normalized() * move_speed


func _face_towards(point: Vector3, delta: float) -> void:
	var flat := Vector3(point.x - global_position.x, 0, point.z - global_position.z)
	if flat.length() > 0.1:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-6.0 * delta))
