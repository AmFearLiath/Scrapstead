extends CharacterBody3D
## Scrappy's movement and behaviour (P2, scrappy-companion.md sections 14, 18, 19).
##
## States: dormant (not yet repaired, hidden) · follow · wait · explore ·
## activity (his own little life, docs/scrappy-life.md: watching a worker,
## his bottle-cap tower, a favourite spot, charging).
## Scrappy never picks anything up and never triggers actions; he only moves,
## looks and talks. He has no collision layer, so he can never block the player.

signal state_changed(state: State)
## Arrived at an object he wanted to look at.
signal explored(target: Node3D)
## The model was rebuilt from the fitted parts.
signal outfit_applied
## Follow / work / free time changed (docs/scrappy-work.md).
signal mode_changed(mode: String)
## Finder antenna (docs/scrappy-modules.md): the valuable things he spots now.
signal finds_changed(targets: Array)
## Magnet arm: he pulled a small iron piece into his cargo.
signal magnet_picked(item: ScrapItem)
## Shovel arm (S4): he dug something out of the ground here.
signal dug_up(at: Vector3)
## An own activity started / ended (docs/scrappy-life.md).
signal activity_started(activity: Dictionary)
signal activity_finished(activity: Dictionary)

const MODE_FOLLOW := "follow"
const MODE_WORK := "work"
const MODE_FREE := "free"
const MODES: PackedStringArray = ["follow", "work", "free"]
## Seconds between two looks for a job.
const JOB_SECONDS := 1.2

## Seconds between two looks of the finder antenna / two magnet pulls.
const FINDER_SECONDS := 1.5
const MAGNET_SECONDS := 2.5
## Metres around him in which the magnet arm reaches.
const MAGNET_REACH := 3.0
## At most this many finds are marked at once.
const FINDER_MAX := 3
## Shovel arm: seconds between two finds (half with the radar antenna).
const DIG_SECONDS := 180.0

enum State { DORMANT, FOLLOW, WAIT, EXPLORE, ACTIVITY }

## The player walks this far from where he stood: Scrappy drops his activity.
const ACTIVITY_LEASH := 3.0

## Preferred distance behind the player.
@export var follow_distance: float = 2.0
## Inside this distance Scrappy stops.
@export var stop_distance: float = 1.5
@export var move_speed: float = 3.4
@export var catch_up_speed: float = 6.0
@export var acceleration: float = 10.0
@export var turn_speed: float = 7.0
## Seconds the player has to stand still before Scrappy wanders off to look.
@export var explore_after_idle: float = 12.0
@export var explore_radius: float = 7.0
@export var explore_look_seconds: float = 2.6
## Beyond this distance Scrappy reappears behind the player.
@export var teleport_distance: float = 18.0

@onready var _visual_root: Node3D = $VisualRoot
## Modules, cargo (docs/scrappy-modules.md).
@onready var build: ScrappyBuild = get_node_or_null("Build") as ScrappyBuild
@onready var cargo: ScrappyCargo = get_node_or_null("Cargo") as ScrappyCargo
## Own life: initiative, battery, favourites, project (docs/scrappy-life.md).
@onready var life: ScrappyLife = get_node_or_null("Life") as ScrappyLife
## Memory (docs/scrappy-memory.md).
@onready var memory: ScrappyMemory = get_node_or_null("Memory") as ScrappyMemory
var _activity: Dictionary = {}
var _activity_anchor: Vector3 = Vector3.ZERO
var _activity_timer: float = 0.0
var _activity_arrived: bool = false

## Callable(center: Vector3, radius: float) -> Array of Node3D worth pointing at.
var finds_provider: Callable
## Callable(center: Vector3, radius: float) -> Array of ScrapItem the magnet may take.
var pickup_provider: Callable
## Callable(position: Vector3) -> bool: a gravel path lies there (drives).
var path_provider: Callable
var _dig_timer: float = DIG_SECONDS
var _finder_timer: float = 0.0
var _magnet_timer: float = 0.0
var _finds: Array = []

var _state: State = State.DORMANT
var _follow_enabled: bool = true
## Work mode (docs/scrappy-work.md): "follow" (Begleiten), "work"
## (Mitarbeiten: picks small jobs himself) or "free" (Freizeit: his own life
## around the yard, without the leash to the player).
var mode: String = MODE_FOLLOW
## Callable(scrappy) -> Dictionary: the next job as an activity ({} = none).
var jobs_provider: Callable
## Job choice and experience (set by the scene, docs/scrappy-work.md).
var jobs: ScrappyJobs
## Projects, wishes, routine, moods (docs/scrappy-work.md, Etappe 3); set by the scene.
var days: ScrappyDays
var _job_timer: float = 0.0
var _player: CharacterBody3D
var _candidates: Callable
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _idle_timer: float = 0.0
var _explore_target: Node3D
var _explore_timer: float = 0.0
var _stuck_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


## `candidates` returns an Array of Node3D that may be looked at (never touched).
func setup(player: CharacterBody3D, candidates: Callable) -> void:
	_player = player
	_candidates = candidates


func get_state() -> State:
	return _state


func is_active() -> bool:
	return _state != State.DORMANT


func is_following() -> bool:
	return _follow_enabled


## Wakes Scrappy at a position (after the repair or when loading).
func activate(at: Vector3, facing: float = 0.0) -> void:
	visible = true
	global_position = at
	_visual_root.rotation.y = facing
	reset_physics_interpolation()
	_set_state(State.FOLLOW if _follow_enabled else State.WAIT)


func set_dormant() -> void:
	visible = false
	_set_state(State.DORMANT)


## Toggles between following and waiting; returns the new follow setting.
func toggle_follow() -> bool:
	set_mode(MODE_FREE if _follow_enabled else MODE_FOLLOW)
	return _follow_enabled


## Follow -> work -> free time -> follow (talking to him). Returns the new mode.
func cycle_mode() -> String:
	set_mode(MODES[(MODES.find(mode) + 1) % MODES.size()])
	return mode


func set_mode(new_mode: String) -> void:
	if not MODES.has(new_mode):
		return
	mode = new_mode
	_follow_enabled = mode == MODE_FOLLOW
	if _state == State.ACTIVITY:
		end_activity(false)
	if is_active():
		_set_state(State.FOLLOW if _follow_enabled else State.WAIT)
	_job_timer = 0.0
	mode_changed.emit(mode)


func is_working() -> bool:
	return mode == MODE_WORK


func get_save_state() -> Dictionary:
	var data: Dictionary = {"state": "active" if is_active() else "dormant", "follow": _follow_enabled, "mode": mode}
	if build != null:
		data["build"] = build.get_save_state()
	if jobs != null:
		data["jobs"] = jobs.get_save_state()
	if days != null:
		data["days"] = days.get_save_state()
	if cargo != null:
		data["cargo"] = cargo.get_placed_state()
	if life != null:
		data["life"] = life.get_save_state()
	if memory != null:
		data["memory"] = memory.get_save_state()
	if is_active():
		data["position"] = [snappedf(global_position.x, 0.001), snappedf(global_position.y, 0.001),
			snappedf(global_position.z, 0.001)]
	return data


func apply_save_state(data: Dictionary) -> PackedStringArray:
	var notes: PackedStringArray = []
	_follow_enabled = bool(data.get("follow", true))
	mode = str(data.get("mode", MODE_FOLLOW if _follow_enabled else MODE_FREE))
	if not MODES.has(mode):
		mode = MODE_FOLLOW
	_follow_enabled = mode == MODE_FOLLOW
	if jobs != null:
		var saved_jobs: Variant = data.get("jobs", {})
		jobs.apply_save_state(saved_jobs if typeof(saved_jobs) == TYPE_DICTIONARY else {})
	if days != null:
		var saved_days: Variant = data.get("days", {})
		days.apply_save_state(saved_days if typeof(saved_days) == TYPE_DICTIONARY else {})
	if build != null:
		var saved_build: Variant = data.get("build", {})
		notes.append_array(build.apply_save_state(saved_build if typeof(saved_build) == TYPE_DICTIONARY else {}))
		apply_outfit()
	if cargo != null:
		var saved_cargo: Variant = data.get("cargo", {})
		cargo.apply_placed_state(saved_cargo if typeof(saved_cargo) == TYPE_DICTIONARY else {})
	if life != null:
		var saved_life: Variant = data.get("life", {})
		life.apply_save_state(saved_life if typeof(saved_life) == TYPE_DICTIONARY else {})
	if memory != null:
		var saved_memory: Variant = data.get("memory", {})
		memory.apply_save_state(saved_memory if typeof(saved_memory) == TYPE_DICTIONARY else {})
	if data.get("state", "dormant") == "active":
		var saved: Variant = data.get("position")
		var at: Vector3 = _player.global_position - _player.get_facing_direction() * follow_distance
		if typeof(saved) == TYPE_ARRAY and saved.size() == 3:
			at = Vector3(saved[0], saved[1], saved[2])
		activate(at)
	else:
		set_dormant()
	return notes


## Rebuilds the model and takes over speed and cargo room of the fitted parts.
func apply_outfit() -> void:
	if build == null:
		return
	var model: Node3D = build.assemble()
	var old_model: Node = _visual_root.get_node_or_null("Model")
	if old_model != null and old_model != model:
		old_model.name = "OldModel"
		old_model.queue_free()
	if cargo != null:
		cargo.capacity = maxi(build.get_cargo(), cargo.get_stored_ids().size())
	var anchor: Node3D = get_node_or_null("SpeechAnchor") as Node3D
	if anchor != null:
		anchor.position.y = build.get_top_height()
	var animator: Node = get_node_or_null("Animator")
	if animator != null and model != null and animator.has_method("setup"):
		animator.setup(self, model)
	outfit_applied.emit()


## Parts and ground: wheels like paths, tracks and hover do not care (S4).
func get_speed_factor() -> float:
	if build == null:
		return 1.0
	var on_path: bool = path_provider.is_valid() and bool(path_provider.call(global_position))
	return build.get_speed_factor() * build.get_ground_factor(on_path)


func get_finds() -> Array:
	return _finds


func _ready() -> void:
	_rng.seed = 2026
	visible = false
	if build != null:
		build.model_parent = _visual_root
		apply_outfit()


func _physics_process(delta: float) -> void:
	if _state == State.DORMANT or _player == null:
		return
	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var distance: float = to_player.length()
	var charging_away: bool = _state == State.ACTIVITY and str(_activity.get("kind", "")) == "charge"
	if mode == MODE_FOLLOW and _state != State.WAIT and not charging_away and distance > teleport_distance:
		_reappear_behind_player()
		return
	_update_life(delta)
	_update_modules(delta)
	if jobs != null:
		jobs.tick(delta)
	var target_velocity := Vector3.ZERO
	match _state:
		State.FOLLOW:
			target_velocity = _follow_velocity(to_player, distance)
			_update_idle(delta)
		State.WAIT:
			_update_own_time(delta)
		State.EXPLORE:
			target_velocity = _explore_velocity(delta, distance)
		State.ACTIVITY:
			target_velocity = _activity_velocity(delta)
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(target_velocity, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	_face(delta, horizontal, to_player)
	_check_stuck(delta, target_velocity, distance)


func _follow_velocity(to_player: Vector3, distance: float) -> Vector3:
	if distance <= stop_distance:
		return Vector3.ZERO
	# Aim slightly behind and beside the player so Scrappy trails, not overtakes.
	var behind: Vector3 = _player.global_position - _player.get_facing_direction() * follow_distance
	behind += _player.get_facing_direction().cross(Vector3.UP) * 0.6
	var to_spot: Vector3 = behind - global_position
	to_spot.y = 0.0
	if distance < follow_distance + 0.3 and to_spot.length() < 0.4:
		return Vector3.ZERO
	var speed: float = (catch_up_speed if distance > follow_distance * 3.0 else move_speed) * get_speed_factor()
	return to_spot.normalized() * minf(speed, to_spot.length() * 3.0)


func _update_idle(delta: float) -> void:
	var player_speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
	_idle_timer = _idle_timer + delta if player_speed < 0.1 else 0.0
	var threshold: float = life.get_idle_seconds() if life != null else explore_after_idle
	if _idle_timer >= threshold:
		_idle_timer = 0.0
		var activity: Dictionary = life.choose_activity(global_position) if life != null else {}
		if activity.is_empty() or str(activity.get("kind", "")) == "explore":
			_start_explore()
		else:
			start_activity(activity)


## Work mode: a job now and then; free time: his own activities, no leash.
func _update_own_time(delta: float) -> void:
	if mode == MODE_WORK:
		_job_timer -= delta
		if _job_timer > 0.0:
			return
		_job_timer = JOB_SECONDS
		if life != null:
			var charge: Dictionary = life.charging_activity()
			if not charge.is_empty():
				start_activity(charge)
				return
		var job: Dictionary = jobs_provider.call(self) if jobs_provider.is_valid() else {}
		if not job.is_empty():
			start_activity(job)
		return
	if mode == MODE_FREE:
		_idle_timer += delta
		var threshold: float = life.get_idle_seconds() if life != null else explore_after_idle
		if _idle_timer >= minf(threshold, 20.0):
			_idle_timer = 0.0
			var activity: Dictionary = life.choose_activity(global_position) if life != null else {}
			if not activity.is_empty() and str(activity.get("kind", "")) != "explore":
				start_activity(activity)


func _start_explore() -> void:
	if not _candidates.is_valid():
		return
	var best: Node3D
	var best_distance: float = explore_radius
	for candidate: Node3D in _candidates.call():
		var distance: float = candidate.global_position.distance_to(global_position)
		var to_player: float = candidate.global_position.distance_to(_player.global_position)
		if distance < best_distance and to_player > 1.5 and candidate != _explore_target:
			best = candidate
			best_distance = distance
	if best != null:
		_explore_target = best
		_explore_timer = 0.0
		_set_state(State.EXPLORE)


func _explore_velocity(delta: float, player_distance: float) -> Vector3:
	if not is_instance_valid(_explore_target) or not _explore_target.is_visible_in_tree() or player_distance > 7.0:
		_set_state(State.FOLLOW)
		return Vector3.ZERO
	var to_target: Vector3 = _explore_target.global_position - global_position
	to_target.y = 0.0
	if to_target.length() > 0.9:
		return to_target.normalized() * move_speed * 0.8 * get_speed_factor()
	_explore_timer += delta
	if _explore_timer >= explore_look_seconds:
		explored.emit(_explore_target)
		if life != null:
			life.maybe_find_cap()
		_set_state(State.FOLLOW)
	return Vector3.ZERO


## Explore target while looking at it (for the animator's head tilt).
func get_look_target() -> Node3D:
	if _state == State.ACTIVITY and _activity_arrived and _activity.has("target") \
			and is_instance_valid(_activity["target"]):
		return _activity["target"]
	if _state == State.EXPLORE and is_instance_valid(_explore_target):
		var to_target: Vector3 = _explore_target.global_position - global_position
		to_target.y = 0.0
		if to_target.length() <= 1.0:
			return _explore_target
	return null


func _face(delta: float, horizontal: Vector3, to_player: Vector3) -> void:
	var direction: Vector3 = horizontal
	if direction.length() < 0.2:
		var look: Node3D = get_look_target()
		direction = (look.global_position - global_position) if look != null else to_player
		if look == null and _state == State.ACTIVITY and _activity.has("look"):
			direction = (_activity["look"] as Vector3) - global_position
		direction.y = 0.0
		if direction.length() < 0.01:
			return
	var target_yaw: float = atan2(direction.x, direction.z)
	_visual_root.rotation.y = rotate_toward(_visual_root.rotation.y, target_yaw, turn_speed * delta)


func _check_stuck(delta: float, target_velocity: Vector3, distance: float) -> void:
	var moving: float = Vector2(velocity.x, velocity.z).length()
	if target_velocity.length() > 0.5 and moving < 0.15 and distance > 4.0:
		_stuck_timer += delta
		if _stuck_timer > 2.0:
			_reappear_behind_player()
	else:
		_stuck_timer = 0.0


func _reappear_behind_player() -> void:
	_stuck_timer = 0.0
	var spot: Vector3 = _player.global_position - _player.get_facing_direction() * follow_distance
	global_position = Vector3(spot.x, _player.global_position.y, spot.z)
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	if _state == State.EXPLORE:
		_set_state(State.FOLLOW)
	if _state == State.ACTIVITY:
		end_activity(false)


## Finder antenna and magnet arm (docs/scrappy-modules.md). They only point at
## things and pull small iron scrap into his own cargo; nothing else is touched.
func _update_modules(delta: float) -> void:
	if build == null:
		return
	if life != null and life.is_low():
		if not _finds.is_empty():
			_finds = []
			finds_changed.emit(_finds)
		return
	_finder_timer -= delta
	if _finder_timer <= 0.0:
		_finder_timer = FINDER_SECONDS
		look_for_finds()
	if build.has_dig() and _state == State.FOLLOW:
		_dig_timer -= delta * (2.0 if build.get_finder_radius() >= 12.0 else 1.0)
		if _dig_timer <= 0.0:
			_dig_timer = DIG_SECONDS
			dig_now()
	_magnet_timer -= delta
	if _magnet_timer <= 0.0:
		_magnet_timer = MAGNET_SECONDS
		magnet_pull()


## Digs right where he stands (shovel arm). The scene puts a find there.
func dig_now() -> Vector3:
	var at: Vector3 = global_position + _visual_root.global_basis.z * 0.5
	at.y = global_position.y
	dug_up.emit(at)
	return at


## Updates the marked finds; returns them.
func look_for_finds() -> Array:
	var radius: float = build.get_finder_radius() if build != null else 0.0
	var found: Array = []
	if radius > 0.0 and finds_provider.is_valid():
		var candidates: Array = finds_provider.call(global_position, radius)
		candidates.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
		found = candidates.slice(0, FINDER_MAX)
	if found != _finds:
		_finds = found
		finds_changed.emit(_finds)
	return _finds


## Pulls one small iron piece in reach into the cargo. Returns it or null.
func magnet_pull() -> ScrapItem:
	if build == null or not build.has_magnet() or cargo == null or not pickup_provider.is_valid():
		return null
	if cargo.get_stored_ids().size() >= cargo.capacity:
		return null
	for value: Variant in pickup_provider.call(global_position, MAGNET_REACH):
		var item: ScrapItem = value as ScrapItem
		if item == null:
			continue
		if not cargo.store_items([item]).is_empty():
			magnet_picked.emit(item)
			return item
	return null


# --- Own life (docs/scrappy-life.md) ---------------------------------------------

## Starts an activity: {"kind", "id", "position", "look", "seconds"}.
func start_activity(activity: Dictionary) -> void:
	if activity.is_empty() or not is_active():
		return
	_activity = activity
	_activity_anchor = _player.global_position if _player != null else global_position
	_activity_timer = 0.0
	_activity_arrived = false
	_set_state(State.ACTIVITY)
	activity_started.emit(activity)


func get_activity() -> Dictionary:
	return _activity if _state == State.ACTIVITY else {}


## Ends the activity now (arrived and done, or interrupted).
func end_activity(finished: bool = true) -> void:
	if _state != State.ACTIVITY:
		return
	var done: Dictionary = _activity
	if life != null and str(done.get("kind", "")) == "charge":
		life.stop_charging()
	_activity = {}
	_set_state(State.FOLLOW if _follow_enabled else State.WAIT)
	if finished:
		activity_finished.emit(done)


## Battery, charging trips and favourite spots, every physics frame.
func _update_life(delta: float) -> void:
	if memory != null:
		memory.tick(delta)
	if life == null:
		return
	var modules: float = build.get_energy_load() if build != null else 0.0
	var resting: bool = _player != null and Vector2(_player.velocity.x, _player.velocity.z).length() < 0.1
	life.tick_energy(delta, modules, resting)
	if _state == State.FOLLOW:
		var charge: Dictionary = life.charging_activity()
		if not charge.is_empty():
			start_activity(charge)
	if Vector2(velocity.x, velocity.z).length() < 0.1:
		life.spend_time(life.spot_near(global_position), delta)


## Mood for the animator: "dancing", "sulky", "happy", "working", "napping",
## "reading", "sleepy", "curious", "content" or "".
func get_mood() -> String:
	if days != null and not days.get_mood().is_empty():
		return days.get_mood()
	if _state == State.ACTIVITY and _activity_arrived:
		match str(_activity.get("kind", "")):
			"nap":
				return "napping"
			"newspaper":
				return "reading"
	if life != null and (life.is_charging() or (life.is_low() and _state != State.ACTIVITY)):
		return "sleepy"
	if _state == State.ACTIVITY and _activity_arrived:
		match str(_activity.get("kind", "")):
			"project", "corner", "tinker":
				return "working"
			"visit":
				return "curious"
			"favourite":
				return "content"
			"charge":
				return "sleepy"
		if str(_activity.get("kind", "")).begins_with("job_"):
			return "working"
	return ""


func _activity_velocity(delta: float) -> Vector3:
	var kind: String = str(_activity.get("kind", ""))
	if kind != "charge" and _player != null and mode == MODE_FOLLOW:
		var moved: Vector3 = _player.global_position - _activity_anchor
		moved.y = 0.0
		if moved.length() > ACTIVITY_LEASH:
			end_activity(false)
			return Vector3.ZERO
	var target: Vector3 = _activity.get("position", global_position)
	if (kind == "visit" or kind == "job_help") and _activity.has("target") and is_instance_valid(_activity["target"]):
		var member: Node3D = _activity["target"]
		var side: Vector3 = global_position - member.global_position
		side.y = 0.0
		target = member.global_position + (side.normalized() if side.length() > 0.1 else Vector3.BACK) * 1.4
		_activity["look"] = member.global_position
	var to_target: Vector3 = target - global_position
	to_target.y = 0.0
	# Jobs (docs/scrappy-work.md): a metre is close enough, and when a machine
	# body is in the way he reaches over after a while instead of getting stuck.
	var job: bool = kind.begins_with("job_")
	var reach: float = 1.0 if job else 0.45
	if not _activity_arrived and to_target.length() > reach:
		_activity_timer += delta
		if not (job and _activity_timer > 8.0):
			return to_target.normalized() * move_speed * 0.9 * get_speed_factor()
		_activity_timer = 0.0
	if not _activity_arrived:
		_activity_arrived = true
		_activity_timer = 0.0
		if kind == "charge" and life != null:
			life.start_charging()
	_activity_timer += delta
	if kind == "charge":
		if life == null or not life.is_charging():
			end_activity()
	elif _activity_timer >= float(_activity.get("seconds", 6.0)):
		if kind == "project" and life != null:
			life.work_on_tower()
		if kind == "corner" and life != null:
			life.build_corner_stage()
		if life != null:
			life.spend_time(str(_activity.get("id", "")), _activity_timer)
		end_activity()
	return Vector3.ZERO


func _set_state(state: State) -> void:
	if _state == state:
		return
	_state = state
	state_changed.emit(state)
