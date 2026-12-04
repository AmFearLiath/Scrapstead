class_name ScrappyDays
extends RefCounted
## Scrappy's days (docs/scrappy-work.md, Etappe 3): his projects, his small
## wishes, his routine and his moods without words. Nothing here ever punishes
## the player - it is all optional and only ever gives something back.
##
## Projects grow in phases. Each phase needs a few scrap pieces: they are his
## wish of the moment. Lay them down next to him (or he finds them himself in
## his cargo) and he tinkers the phase together at his project spot.
## Small wishes now and then: come by his corner, take him along for a walk, a
## new paint job. Fulfilled: bottle caps and a happy Scrappy; ignored: they
## quietly expire.
## Routine: a greeting when the game is continued, the newspaper (upside down)
## on his stool, a nap in the hammock with dreams of Walt.
## Moods: dancing (project done, rank up, level up, a record sale), happy (a
## wish fulfilled), sulking for a moment when he has been ignored for long.

## Event for the scene: "parts_taken", "parts_complete", "phase_built",
## "project_done", "wish", "wish_done", "wish_expired", "greeting",
## "newspaper", "nap", "dream", "sulk", "sulk_over", "record".
signal days_event(event: String, data: Dictionary)

## One night's sleep; he lies down again while it is still night.
const SLEEP_SECONDS := 30.0
const PROJECTS: Array[Dictionary] = [
	{"id": "birdhouse", "phases": [{"scrap_wood_offcut": 2}, {"scrap_rusted_bolt": 2}, {"scrap_empty_can": 1}]},
	{"id": "soapbox", "phases": [{"scrap_wood_offcut": 3}, {"scrap_alu_rim": 2}, {"scrap_copper_pipe": 1},
		{"scrap_wire_coil": 1}]},
	{"id": "bolt", "phases": [{"scrap_empty_can": 2}, {"scrap_rusted_bolt": 3}, {"scrap_wire_coil": 1},
		{"device_broken_toaster": 1}, {"mat_electronic_parts": 1}]},
]
const WISH_KINDS: PackedStringArray = ["corner_visit", "walk", "paint"]
## Pieces lying this close to him are "laid down for him".
const TAKE_REACH := 2.0
const TAKE_EVERY := 0.5
const WISH_FIRST := 240.0
const WISH_EVERY: Vector2 = Vector2(420.0, 720.0)
const WISH_EXPIRES := 600.0
const WISH_REWARD := 3
const WALK_SECONDS := 120.0
const CORNER_REACH := 2.5
const IGNORED_SECONDS := 900.0
const SULK_SECONDS := 40.0
const DANCE_SECONDS := 4.0
const HAPPY_SECONDS := 4.0
const NAP_CHARGE := 20.0
const DREAM_CHANCE := 0.6

## The yard scene (OldYardTestController); null in unit tests.
var scene: Node
## Index into PROJECTS; PROJECTS.size() = all done.
var project: int = 0
var phase: int = 0
## Item ID -> pieces he already has for the current phase.
var given: Dictionary = {}
var finished: PackedStringArray = []
## {"kind", "age", "progress", "paint"}; {} = no small wish right now.
var wish: Dictionary = {}
## Biggest single sale at the counter so far (record sales make him dance).
var record_sale: int = 0
## Set by the scene when a saved game is continued: he says good morning.
var greet_pending: bool = false
## Night on the yard's clock (docs/day-rhythm.md): he sleeps at his charger.
var night: bool = false
var _wish_timer: float = WISH_FIRST
var _take_timer: float = 0.0
var _ignored: float = 0.0
var _sulk: float = 0.0
var _dance: float = 0.0
var _happy: float = 0.0
var _greet_timer: float = 2.5
var _rng := RandomNumberGenerator.new()


func _init(yard: Node = null) -> void:
	scene = yard
	_rng.randomize()


# --- Projects ----------------------------------------------------------------------

func get_project_id() -> String:
	return str(PROJECTS[project]["id"]) if project < PROJECTS.size() else ""


func get_phase_count(index: int = -1) -> int:
	var at: int = project if index < 0 else index
	return (PROJECTS[at]["phases"] as Array).size() if at < PROJECTS.size() else 0


## Pieces still missing for the current phase: item ID -> count ({} = ready or all done).
func wanted() -> Dictionary:
	if project >= PROJECTS.size():
		return {}
	var missing: Dictionary = {}
	var needs: Dictionary = PROJECTS[project]["phases"][phase]
	for item_id: String in needs:
		var left: int = int(needs[item_id]) - int(given.get(item_id, 0))
		if left > 0:
			missing[item_id] = left
	return missing


func is_phase_ready() -> bool:
	return project < PROJECTS.size() and wanted().is_empty()


func wants_item(item_id: String) -> bool:
	return int(wanted().get(item_id, 0)) > 0


## He takes a piece for his project; false when it is not wanted.
func take(item_id: String) -> bool:
	if not wants_item(item_id):
		return false
	given[item_id] = int(given.get(item_id, 0)) + 1
	days_event.emit("parts_taken", {"item": item_id, "project": get_project_id()})
	if is_phase_ready():
		days_event.emit("parts_complete", {"project": get_project_id()})
	return true


## The tinkering is done: the next phase stands. Returns the project ID when
## the whole project is finished, else "".
func build_phase() -> String:
	if not is_phase_ready():
		return ""
	var id: String = get_project_id()
	var built: int = phase + 1
	given = {}
	if built < get_phase_count():
		phase = built
		days_event.emit("phase_built", {"project": id, "phase": built})
		return ""
	finished.append(id)
	project += 1
	phase = 0
	dance()
	days_event.emit("phase_built", {"project": id, "phase": built})
	days_event.emit("project_done", {"project": id})
	return id


## Phases standing of a project (for the models): all when finished.
func phases_built(project_id: String) -> int:
	for index: int in PROJECTS.size():
		if str(PROJECTS[index]["id"]) == project_id:
			if finished.has(project_id):
				return get_phase_count(index)
			return phase if index == project else 0
	return 0


func has_bolt() -> bool:
	return finished.has("bolt")


# --- Routine: what he chooses in his own time ----------------------------------------

## Extra options for ScrappyLife.choose_activity: [[weight, activity], ...].
func extra_activities(life: ScrappyLife, spot: Dictionary, pad: Node3D) -> Array:
	var options: Array = []
	# At night he goes to sleep on his charger (docs/day-rhythm.md).
	if night and pad != null:
		options.append([60.0, {"kind": "nap", "id": "charger", "sleep": true,
			"position": pad.global_position - pad.global_basis.z * 0.3,
			"look": pad.global_position + pad.global_basis.z, "seconds": SLEEP_SECONDS}])
		return options
	if is_phase_ready() and not spot.is_empty():
		options.append([8.0, {"kind": "tinker", "id": "project", "position": spot["position"],
			"look": spot["look"], "seconds": 10.0}])
	if pad != null and life != null:
		if life.corner_stage >= 4:
			options.append([2.0, {"kind": "newspaper", "id": "charger",
				"position": pad.global_position - pad.global_basis.x * 0.35 + pad.global_basis.z * 0.25,
				"look": pad.global_position + pad.global_basis.z * 2.0, "seconds": 14.0}])
		if life.corner_stage >= 5 and life.energy < 70.0:
			options.append([4.0, {"kind": "nap", "id": "charger",
				"position": pad.global_position - pad.global_basis.z * 0.3,
				"look": pad.global_position + pad.global_basis.z, "seconds": 18.0}])
	return options


func on_activity_started(activity: Dictionary) -> void:
	match str(activity.get("kind", "")):
		"newspaper":
			days_event.emit("newspaper", {})
		"nap":
			days_event.emit("sleep" if bool(activity.get("sleep", false)) else "nap", {})


## An activity of his own ended (finished, not interrupted).
func on_activity_finished(activity: Dictionary, life: ScrappyLife) -> void:
	match str(activity.get("kind", "")):
		"tinker":
			build_phase()
		"nap":
			if life != null:
				life.energy = minf(life.energy + NAP_CHARGE, ScrappyLife.FULL_ENERGY)
			if _rng.randf() < DREAM_CHANCE:
				days_event.emit("dream", {})


# --- Moods ---------------------------------------------------------------------------

## Says good morning in a moment (a new day on the clock, or a continued game).
func greet_later(seconds: float = 2.5) -> void:
	greet_pending = true
	_greet_timer = seconds


func dance() -> void:
	_dance = DANCE_SECONDS


## A counter sale: a new record (beyond the first sale) makes him dance.
func note_sale(total: int) -> void:
	if total > record_sale:
		if record_sale > 0:
			dance()
			days_event.emit("record", {"total": total})
		record_sale = total


## The player turned to him (talked, gave something): no reason to sulk.
func notice() -> void:
	_ignored = 0.0
	if _sulk > 0.0:
		_sulk = 0.0
		_happy = HAPPY_SECONDS
		days_event.emit("sulk_over", {})


func is_sulking() -> bool:
	return _sulk > 0.0


## Mood override for the animator: "dancing", "sulky", "happy" or "".
func get_mood() -> String:
	if _dance > 0.0:
		return "dancing"
	if _sulk > 0.0:
		return "sulky"
	if _happy > 0.0:
		return "happy"
	return ""


# --- Every frame -----------------------------------------------------------------------

func tick(delta: float, scrappy: Node3D) -> void:
	_dance = maxf(0.0, _dance - delta)
	_happy = maxf(0.0, _happy - delta)
	if scrappy == null or not scrappy.is_active():
		return
	if greet_pending:
		_greet_timer -= delta
		if _greet_timer <= 0.0:
			greet_pending = false
			if scrappy.has_node("Animator"):
				scrappy.get_node("Animator").hop()
			days_event.emit("greeting", {})
	_tick_sulk(delta, scrappy)
	_tick_wish(delta, scrappy)
	_take_timer -= delta
	if _take_timer <= 0.0:
		_take_timer = TAKE_EVERY
		_take_nearby(scrappy)


func _tick_sulk(delta: float, scrappy: Node3D) -> void:
	if _sulk > 0.0:
		_sulk = maxf(0.0, _sulk - delta)
		return
	var kind: String = str(scrappy.get_activity().get("kind", "")) if scrappy.has_method("get_activity") else ""
	if kind == "nap" or kind == "charge":
		return
	_ignored += delta
	if _ignored >= IGNORED_SECONDS:
		_ignored = 0.0
		_sulk = SULK_SECONDS
		days_event.emit("sulk", {})


func _tick_wish(delta: float, scrappy: Node3D) -> void:
	if wish.is_empty():
		_wish_timer -= delta
		if _wish_timer <= 0.0:
			_wish_timer = _rng.randf_range(WISH_EVERY.x, WISH_EVERY.y)
			start_wish(_pick_wish(scrappy), scrappy)
		return
	wish["age"] = float(wish.get("age", 0.0)) + delta
	if _wish_fulfilled(delta, scrappy):
		var kind: String = str(wish["kind"])
		wish = {}
		_happy = HAPPY_SECONDS
		if scrappy.get("life") != null:
			scrappy.life.add_caps(WISH_REWARD)
		days_event.emit("wish_done", {"kind": kind, "caps": WISH_REWARD})
	elif float(wish["age"]) >= WISH_EXPIRES:
		var kind: String = str(wish["kind"])
		wish = {}
		days_event.emit("wish_expired", {"kind": kind})


func _pick_wish(scrappy: Node3D) -> String:
	var kinds: PackedStringArray = []
	if _pad() != null:
		kinds.append("corner_visit")
	kinds.append("walk")
	var build: ScrappyBuild = scrappy.get("build") as ScrappyBuild
	if build != null:
		var paints: int = 0
		for part_id: String in build.get_owned():
			if part_id.begins_with("paint_"):
				paints += 1
		if paints >= 2:
			kinds.append("paint")
	return kinds[_rng.randi_range(0, kinds.size() - 1)]


## Starts a small wish of a kind (also for tests); "" = none.
func start_wish(kind: String, scrappy: Node3D) -> void:
	if not WISH_KINDS.has(kind):
		return
	wish = {"kind": kind, "age": 0.0, "progress": 0.0}
	var build: ScrappyBuild = scrappy.get("build") as ScrappyBuild if scrappy != null else null
	if kind == "paint" and build != null and build.get_equipped("paint") != null:
		wish["paint"] = build.get_equipped("paint").id
	days_event.emit("wish", {"kind": kind})


func _wish_fulfilled(delta: float, scrappy: Node3D) -> bool:
	match str(wish.get("kind", "")):
		"corner_visit":
			var pad: Node3D = _pad()
			var player: Node3D = scene.player if scene != null else null
			return pad != null and player != null and player.global_position.distance_to(pad.global_position) < CORNER_REACH
		"walk":
			if str(scrappy.get("mode")) == "follow":
				wish["progress"] = float(wish.get("progress", 0.0)) + delta
			return float(wish["progress"]) >= WALK_SECONDS
		"paint":
			var build: ScrappyBuild = scrappy.get("build") as ScrappyBuild
			var paint: ScrappyPart = build.get_equipped("paint") if build != null else null
			return paint != null and paint.id != str(wish.get("paint", ""))
	return false


func _pad() -> Node3D:
	if scene == null or scene.placed == null:
		return null
	var chargers: Array[Node3D] = scene.placed.get_nodes_of("scrappy_charger")
	return chargers[0] if not chargers.is_empty() else null


## Wanted pieces in his cargo or laid down right next to him go to his project.
func _take_nearby(scrappy: Node3D) -> void:
	if wanted().is_empty() or scene == null:
		return
	var cargo: ScrappyCargo = scrappy.get("cargo") as ScrappyCargo
	if cargo != null:
		for item_id: String in wanted().keys():
			var taken: Array[ScrapItem] = cargo.take_items(func(id: String) -> bool: return id == item_id,
				int(wanted().get(item_id, 0)))
			for piece: ScrapItem in taken:
				piece.set_state(ScrapItem.State.SOLD)
				take(item_id)
	for target: Variant in scene._objects.values():
		var item: ScrapItem = target as ScrapItem
		if item == null or not is_instance_valid(item) or item.get_state() != ScrapItem.State.IN_WORLD:
			continue
		if not wants_item(item.get_item_id()) or item.global_position.distance_to(scrappy.global_position) > TAKE_REACH:
			continue
		var owner_node: Node = item.get_parent()
		if owner_node != null and (owner_node.has_method("holds_output") or owner_node.has_method("offers_pickup")):
			continue
		if scene.deliveries != null and item.global_position.distance_to(scene.deliveries.global_position) < 2.5:
			continue
		if scene._work_claims != null and scene._work_claims.holder("item:" + item.object_id) != null:
			continue
		item.set_state(ScrapItem.State.SOLD)
		take(item.get_item_id())


# --- Notes and save ------------------------------------------------------------------

## Localized lines for the pinned note: his project wish and a small wish.
func get_note_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	var missing: Dictionary = wanted()
	if not missing.is_empty():
		var parts: PackedStringArray = []
		for item_id: String in missing:
			parts.append("%d× %s" % [int(missing[item_id]), TranslationServer.translate("item.%s.name" % item_id)])
		lines.append(TranslationServer.translate("scrappy.wish.parts").format({"parts": ", ".join(parts),
			"project": TranslationServer.translate("scrappy.project." + get_project_id())}))
	if not wish.is_empty():
		lines.append(TranslationServer.translate("scrappy.wish." + str(wish["kind"])))
	return lines


func get_save_state() -> Dictionary:
	return {"project": project, "phase": phase, "given": given.duplicate(), "finished": Array(finished),
		"wish": wish.duplicate(), "wish_timer": snappedf(_wish_timer, 0.1), "record": record_sale}


func apply_save_state(state: Dictionary) -> void:
	project = clampi(int(state.get("project", 0)), 0, PROJECTS.size())
	phase = clampi(int(state.get("phase", 0)), 0, maxi(get_phase_count() - 1, 0))
	given = {}
	var saved_given: Variant = state.get("given", {})
	if typeof(saved_given) == TYPE_DICTIONARY and project < PROJECTS.size():
		var needs: Dictionary = PROJECTS[project]["phases"][phase]
		for item_id: Variant in saved_given:
			if needs.has(str(item_id)):
				given[str(item_id)] = clampi(int(saved_given[item_id]), 0, int(needs[str(item_id)]))
	finished = PackedStringArray()
	for index: int in mini(project, PROJECTS.size()):
		finished.append(str(PROJECTS[index]["id"]))
	wish = {}
	var saved_wish: Variant = state.get("wish", {})
	if typeof(saved_wish) == TYPE_DICTIONARY and WISH_KINDS.has(str(saved_wish.get("kind", ""))):
		wish = {"kind": str(saved_wish["kind"]), "age": maxf(float(saved_wish.get("age", 0.0)), 0.0),
			"progress": maxf(float(saved_wish.get("progress", 0.0)), 0.0)}
		if saved_wish.has("paint"):
			wish["paint"] = str(saved_wish["paint"])
	_wish_timer = clampf(float(state.get("wish_timer", WISH_FIRST)), 0.0, WISH_EVERY.y)
	record_sale = maxi(int(state.get("record", 0)), 0)
	_ignored = 0.0
	_sulk = 0.0
