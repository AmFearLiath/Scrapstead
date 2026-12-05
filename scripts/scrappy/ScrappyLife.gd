class_name ScrappyLife
extends Node
## Scrappy's own little life (docs/scrappy-life.md, scrappy-companion.md 14, 15,
## 20, 22, 28): what he does when the player stands still for a while, his
## favourite spots, his bottle-cap tower and his battery. Nothing here is a
## chore for the player: an empty battery only pauses his modules, and the
## initiative can be turned down or off.
##
## This node only decides and keeps the state; ScrappyController walks there
## and the scene shows the tower and the charger.

## A new activity was chosen: {"kind", "id", "position", "look", "seconds"}.
signal activity_chosen(activity: Dictionary)
## Something personal happened: "cap_found", "tower_grew", "tower_fell",
## "battery_low", "charged", "favourite".
signal life_event(event: String, data: Dictionary)

const INITIATIVE_OFF := 0
const INITIATIVE_LOW := 1
const INITIATIVE_NORMAL := 2
const INITIATIVE_HIGH := 3
## Seconds the player has to stand still before he does something of his own.
const IDLE_SECONDS: Array[float] = [INF, 30.0, 14.0, 7.0]
## Battery: drain per second at rest and per working module; charging speeds.
const DRAIN_BASE := 0.012
const DRAIN_MODULE := 0.02
const CHARGE_STATION := 4.0
const CHARGE_TRICKLE := 0.04
## Below this his modules pause; he goes charging when a station stands.
const LOW_ENERGY := 20.0
const FULL_ENERGY := 100.0
## Chance to find a bottle cap when he has looked at something.
const CAP_CHANCE := 0.35
## The tower stands this many caps tall before it gets wobbly.
## Bottle caps for each stage of his corner: roof, shelf, string lights,
## radio, hammock, flower boxes, car-seat sofa.
const CORNER_COSTS: Array[int] = [5, 8, 12, 18, 25, 35, 50]
const CORNER_KEYS: PackedStringArray = ["roof", "shelf", "lights", "radio", "hammock", "flowers", "sofa"]
const MAX_GIFTS := 6
const TOWER_MIN_FALL := 8
const TOWER_MAX := 14

var initiative: int = INITIATIVE_NORMAL
var energy: float = FULL_ENERGY
## Bottle caps collected (personal things, never scrap) and the tower height.
var caps: int = 0
## Extra cap chance (the cabinet's toy collection, set by the scene).
var cap_bonus: float = 0.0
## Scrappy's corner (docs/scrappy-work.md, Etappe 2): stages he has built
## around his charger, and the gifts on its shelf (item ids).
var corner_stage: int = 0
var gifts: PackedStringArray = []
var tower: int = 0
var tower_falls: int = 0
## Spot id -> seconds spent there.
var favourites: Dictionary = {}

## Callable() -> Array of {"id", "position", "look"}: places worth a visit.
var spots_provider: Callable
## Callable() -> Array of YardWorker: hired workers he may watch.
var workers_provider: Callable
## Callable() -> Dictionary {"position", "look"} of the project spot ({} = none).
var project_provider: Callable
## Callable() -> Node3D charging pad or null.
var charger_provider: Callable
## More options from his days (ScrappyDays.extra_activities): () -> [[weight, activity], ...].
var extra_provider: Callable

var _rng := RandomNumberGenerator.new()
var _charging: bool = false
var _warned_low: bool = false


func _ready() -> void:
	_rng.seed = 7171


func get_idle_seconds() -> float:
	return IDLE_SECONDS[clampi(initiative, 0, IDLE_SECONDS.size() - 1)]


func set_initiative(value: int) -> void:
	initiative = clampi(value, INITIATIVE_OFF, INITIATIVE_HIGH)


func is_low() -> bool:
	return energy < LOW_ENERGY


func is_charging() -> bool:
	return _charging


# --- Battery -----------------------------------------------------------------------

## Drains while he is about; `modules` = working modules (magnet, finder).
## `resting` = the player stands still (trickle charge without a station).
func tick_energy(delta: float, modules: float, resting: bool) -> void:
	if _charging:
		energy = minf(FULL_ENERGY, energy + CHARGE_STATION * (1.5 if corner_stage >= 1 else 1.0) * delta)
		if energy >= FULL_ENERGY:
			_charging = false
			_warned_low = false
			life_event.emit("charged", {})
		return
	var rested: float = 0.8 if corner_stage >= 5 else 1.0
	energy = maxf(0.0, energy - (DRAIN_BASE + DRAIN_MODULE * modules) * rested * delta)
	if resting and is_low():
		energy = minf(FULL_ENERGY, energy + CHARGE_TRICKLE * delta)
	if is_low() and not _warned_low:
		_warned_low = true
		var has_station: bool = charger_provider.is_valid() and charger_provider.call() != null
		life_event.emit("battery_low", {"station": has_station})


func start_charging() -> void:
	_charging = true


func stop_charging() -> void:
	_charging = false


## Low and a charger stands: the activity to go charging ({} = none).
func charging_activity() -> Dictionary:
	if not is_low() or _charging or not charger_provider.is_valid():
		return {}
	var pad: Node3D = charger_provider.call()
	if pad == null:
		return {}
	return {"kind": "charge", "id": "charger", "position": pad.global_position, "look": pad.global_position
		+ pad.global_basis.z, "seconds": INF}


# --- Activities --------------------------------------------------------------------

## What he does next on his own; {} = nothing (then he looks around as before).
func choose_activity(at: Vector3) -> Dictionary:
	if initiative == INITIATIVE_OFF:
		return {}
	var charge: Dictionary = charging_activity()
	if not charge.is_empty():
		return charge
	var options: Array = []
	var workers: Array = workers_provider.call() if workers_provider.is_valid() else []
	if not workers.is_empty():
		options.append(["visit", 2.0])
	var project: Dictionary = project_provider.call() if project_provider.is_valid() else {}
	if not project.is_empty() and caps > tower:
		options.append(["project", 3.0])
	if can_build_corner():
		options.append(["corner", 6.0])
	if not get_favourite().is_empty():
		options.append(["favourite", 1.5])
	options.append(["explore", 3.0])
	# Tinkering, the newspaper, a nap (docs/scrappy-work.md, Etappe 3).
	if extra_provider.is_valid():
		for extra: Array in extra_provider.call():
			options.append([extra[1], float(extra[0])])
	var total: float = 0.0
	for option: Array in options:
		total += float(option[1])
	var roll: float = _rng.randf() * total
	var kind: Variant = "explore"
	for option: Array in options:
		roll -= float(option[1])
		if roll <= 0.0:
			kind = option[0]
			break
	var activity: Dictionary = kind if typeof(kind) == TYPE_DICTIONARY else make_activity(str(kind), at)
	if not activity.is_empty():
		activity_chosen.emit(activity)
	return activity


## Builds an activity of a kind ({} when there is nowhere to go).
func make_activity(kind: String, at: Vector3) -> Dictionary:
	match kind:
		"visit":
			var workers: Array = workers_provider.call() if workers_provider.is_valid() else []
			if workers.is_empty():
				return {}
			var member: Node3D = workers[_rng.randi_range(0, workers.size() - 1)]
			var side: Vector3 = (at - member.global_position)
			side.y = 0.0
			side = side.normalized() if side.length() > 0.1 else Vector3.BACK
			return {"kind": "visit", "id": str((member as YardWorker).profile.id) if member is YardWorker else "",
				"position": member.global_position + side * 1.4, "look": member.global_position, "seconds": 6.0,
				"target": member}
		"project":
			var project: Dictionary = project_provider.call() if project_provider.is_valid() else {}
			if project.is_empty():
				return {}
			return {"kind": "project", "id": "project", "position": project["position"], "look": project["look"],
				"seconds": 7.0}
		"corner":
			var pad: Node3D = charger_provider.call() if charger_provider.is_valid() else null
			if pad == null or not can_build_corner():
				return {}
			return {"kind": "corner", "id": "charger", "position": pad.global_position + pad.global_basis.z * 0.6,
				"look": pad.global_position, "seconds": 8.0}
		"favourite":
			var spot: Dictionary = get_favourite()
			if spot.is_empty():
				return {}
			return {"kind": "favourite", "id": spot["id"], "position": spot["position"], "look": spot["look"],
				"seconds": 8.0}
	return {}


## The spot he has spent the most time at (with its place), {} = none yet.
func get_favourite() -> Dictionary:
	if not spots_provider.is_valid():
		return {}
	var best: Dictionary = {}
	var best_seconds: float = 30.0
	for spot: Dictionary in spots_provider.call():
		var seconds: float = float(favourites.get(spot["id"], 0.0))
		if seconds > best_seconds:
			best = spot
			best_seconds = seconds
	return best


## Time spent at a spot counts towards his favourites.
func spend_time(spot_id: String, seconds: float) -> void:
	if spot_id.is_empty():
		return
	favourites[spot_id] = float(favourites.get(spot_id, 0.0)) + seconds


## The nearest known spot within `reach` of `at` ("" = none).
func spot_near(at: Vector3, reach: float = 2.5) -> String:
	if not spots_provider.is_valid():
		return ""
	var best: String = ""
	var best_distance: float = reach
	for spot: Dictionary in spots_provider.call():
		var offset: Vector3 = (spot["position"] as Vector3) - at
		offset.y = 0.0
		if offset.length() < best_distance:
			best = str(spot["id"])
			best_distance = offset.length()
	return best


# --- Project: the bottle-cap tower -------------------------------------------------

## After looking at something: sometimes a bottle cap turns up. Returns whether.
func maybe_find_cap(roll: float = -1.0) -> bool:
	var value: float = roll if roll >= 0.0 else _rng.randf()
	if value >= CAP_CHANCE + (0.1 if corner_stage >= 4 else 0.0) + cap_bonus:
		return false
	caps += 1
	life_event.emit("cap_found", {"caps": caps})
	return true


## One working session at the tower: one cap goes on top - or it all falls over.
func work_on_tower() -> String:
	if caps <= tower:
		return ""
	var wobble: int = TOWER_MIN_FALL + (tower_falls * 3) % (TOWER_MAX - TOWER_MIN_FALL + 1)
	if tower >= wobble:
		tower = 0
		tower_falls += 1
		life_event.emit("tower_fell", {"falls": tower_falls})
		return "fell"
	tower += 1
	life_event.emit("tower_grew", {"tower": tower})
	return "grew"


# --- His corner --------------------------------------------------------------------

## Caps for the next stage (-1 = all built).
func next_corner_cost() -> int:
	return CORNER_COSTS[corner_stage] if corner_stage < CORNER_COSTS.size() else -1


func can_build_corner() -> bool:
	var cost: int = next_corner_cost()
	return cost > 0 and caps >= cost and charger_provider.is_valid() and charger_provider.call() != null


## He builds the next stage himself (pays with caps). Returns its key or "".
func build_corner_stage() -> String:
	if not can_build_corner():
		return ""
	caps -= next_corner_cost()
	tower = mini(tower, caps)
	corner_stage += 1
	var key: String = CORNER_KEYS[corner_stage - 1]
	life_event.emit("corner_built", {"stage": corner_stage, "key": key})
	return key


## Caps as pay for his work or as a present.
func add_caps(count: int) -> void:
	if count <= 0:
		return
	caps += count
	life_event.emit("caps_earned", {"caps": caps})


## A present from the player (collectibles). Returns whether he keeps it.
func add_gift(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	gifts.append(item_id)
	while gifts.size() > MAX_GIFTS:
		gifts.remove_at(0)
	life_event.emit("gift", {"item": item_id})
	return true


# --- Save --------------------------------------------------------------------------

func get_save_state() -> Dictionary:
	return {"initiative": initiative, "energy": snappedf(energy, 0.1), "caps": caps, "tower": tower,
		"falls": tower_falls, "favourites": favourites.duplicate(), "corner": corner_stage, "gifts": Array(gifts)}


func apply_save_state(state: Dictionary) -> void:
	set_initiative(int(state.get("initiative", INITIATIVE_NORMAL)))
	energy = clampf(float(state.get("energy", FULL_ENERGY)), 0.0, FULL_ENERGY)
	caps = maxi(int(state.get("caps", 0)), 0)
	tower = clampi(int(state.get("tower", 0)), 0, caps)
	tower_falls = maxi(int(state.get("falls", 0)), 0)
	corner_stage = clampi(int(state.get("corner", 0)), 0, CORNER_COSTS.size())
	gifts = PackedStringArray()
	for item_id: Variant in state.get("gifts", []):
		if gifts.size() < MAX_GIFTS:
			gifts.append(str(item_id))
	favourites = {}
	var saved: Variant = state.get("favourites", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for spot_id: Variant in saved:
			favourites[str(spot_id)] = maxf(float(saved[spot_id]), 0.0)
	_charging = false
	_warned_low = is_low()
