class_name YardWorker
extends CharacterBody3D
## The first employee (P3a, docs/first-employee.md): carries scrap from the
## drop-off spot to the sell counter and sells it there for a small wage.
##
## One role, one work area, one task. The player hires, pauses or dismisses
## him; he picks the concrete next item himself. He has no collision layer,
## so he can never block the player, and he squeezes past anything that
## holds him up for more than a moment, so he never blocks for long.
##
## Money only moves through the Wallet: the sale is credited, the wage is
## debited from that same sale. Animation never books anything.

signal presence_changed(presence: Presence)
signal status_changed(status: String)
## An item went into his crate (presentation: sound, fly effect).
signal picked_up(item: ScrapItem)
## A trip was sold at the counter.
signal sold(count: int, total: int, wage: int)
## He pried a crate open with the crowbar (presentation).
signal pried_open(crate: ScrapItem)
## He freed a stuck salvageable object with the hoist.
signal salvaged(item: SalvageableScrap)
## He searched a yard stash for scrap.
signal searched_stash(stash_id: String, items: Array)
## He took a device apart at the station (presentation, story).
signal dismantled(input: ScrapItem, outputs: Array)
## He put pieces into a machine of the processing chain.
signal fed_machine(machine: Node3D, count: int)
## A one-liner (localization key) for his speech bubble.
signal remark(line_key: String)
## He reached the pickup and is off on a salvage trip (docs/region.md).
signal trip_boarded

enum Presence { ABSENT, AVAILABLE, HIRED }
enum Task { IDLE, TO_ITEM, PICKING, TO_COUNTER, SELLING, TO_REST, TO_STATION, DISMANTLING, TO_TOOL, TO_TOOL_RETURN,
	PRYING, HOISTING, TO_MACHINE, FEEDING, TO_STASH, SEARCHING, TO_STORAGE, STORING, TAKING, TO_WRECK, STRIPPING,
	TO_DOCK, LOADING, DRIVING, TO_BIN, DUMPING, TO_VEHICLE }

## Tools he can fetch: the handcart (pushed), the crowbar and the hoist (in hand).
const TOOL_CART := "cart"
const TOOL_CROWBAR := "crowbar"
const TOOL_HOIST := "hoist"
const TROLLEY_SCENE: PackedScene = preload("res://assets/models/staff_trolley.glb")

const PRESENCE_NAMES: PackedStringArray = ["absent", "available", "hired"]
const STATUS_WORKING := "working"
const STATUS_WAITING := "waiting"
const STATUS_BLOCKED := "blocked"
const STATUS_PAUSED := "paused"
## Seconds without progress before he counts as blocked.
const BLOCKED_AFTER := 0.9
## Seconds without progress before he squeezes past to his next waypoint.
const SQUEEZE_AFTER := 2.4
## Radius around the drop-off spot within which Juri searches yard stashes.
const STASH_SEARCH_RADIUS := 45.0
const STATUS_COLORS: Dictionary = {"working": Color(0.62, 0.85, 0.5), "waiting": Color(0.949, 0.902, 0.812),
	"blocked": Color(0.95, 0.45, 0.35), "paused": Color(0.88, 0.66, 0.23)}
## Event -> number of authored variants ("<line_prefix>.<event>.<n>").
const LINE_COUNTS: Dictionary = {"appear": 1, "hired": 1, "idle": 4, "first_sale": 1, "paused": 2,
	"resumed": 2, "dismissed": 1, "refuses": 1, "dismantles": 2, "needs_cart": 1, "takes_cart": 2,
	"needs_crowbar": 1, "takes_crowbar": 2, "needs_hoist": 1, "takes_hoist": 2, "strips": 2}
## Lines only the truck driver has (docs/freight-truck.md).
const DRIVER_LINE_COUNTS: Dictionary = {"loads": 2, "back": 2}

@export var profile: EmployeeProfile
## Where he waits to be hired, by the gate.
@export var wait_spot: Marker3D
## Where he waits for work once hired.
@export var rest_spot: Marker3D
## Marker3D children in walking order from the drop-off spot to the counter.
@export var route_root: Node3D
## Where he stands to sell (in front of the counter).
@export var counter_spot: Marker3D
@export_group("Dismantling")
## Station he takes broken devices to; optional.
@export var dismantle_station: DismantleStation
## Marker3D children from the main route towards the station, in order.
@export var station_route_root: Node3D
## Where he stands at the station.
@export var station_spot: Marker3D
@export_group("Cart")
## Marker3D children from the main route towards the cart's parking spot.
@export var cart_route_root: Node3D
## Where he picks up and returns the cart.
@export var cart_spot: Marker3D
## The bought cart standing at its parking spot (hidden while he uses it).
@export var cart_display: Node3D
## Cart model he pushes (instanced in front of him while in use).
@export var cart_scene: PackedScene
@export_group("Crowbar")
## Where he takes and returns the crowbar.
@export var crowbar_spot: Marker3D
## The bought crowbar on its rack (hidden while he uses it).
@export var crowbar_display: Node3D
@export_group("Hoist")
## Where he takes and returns the hoist.
@export var hoist_spot: Marker3D
## The bought hoist on its rack (hidden while he uses it).
@export var hoist_display: Node3D

## Read by the presentation-only PlayerAnimator.
var move_speed: float = 2.4
## Optional: where to wait for work instead of the rest marker, e.g. a bench:
## `func() -> Dictionary` returning {"position": Vector3, "yaw": float} or {}.
var rest_provider: Callable
## Optional: ground speed factor, `func(position: Vector3) -> float`.
var ground_factor: Callable
## Optional: walkable grid of the yard (A*); the fixed route graph is the fallback.
var navigation: YardNavigation
## Optional: processing machines of the chain (docs/processing-chain.md),
## `func() -> Array[Node3D]` (presses and the sorting machine). He feeds them
## what they take instead of selling it, and fetches finished bales.
var machines_provider: Callable
## Optional: machine outputs he may fetch, `func() -> Array[ScrapItem]`
## (bales on press trays, pieces in sorter bins no belt takes away).
var outputs_provider: Callable
## Callable(position: Vector3) -> float: work time factor at that spot (a
## break container nearby makes work quicker, docs/yard-buildings.md).
var work_factor_provider: Callable
## Optional: incoming sorter channel of a machine, `func(machine: Node3D) -> String`.
var machine_channel_provider: Callable
## Optional: placed storages, `func() -> Array` of PlacedStorage
## (docs/storage-supply.md). He buffers pieces there for machines in range and
## fetches pieces for orders.
var storages_provider: Callable
## Machine he is walking to with his load.
var _machine_target: Node3D
## Storage he walks to; `_storage_take` = fetch for an order, else put in.
var _storage_target: PlacedStorage
var _storage_take: bool = false
## Shared with the other workers: who works on which piece, stash and tool.
var claims: WorkClaims

var _presence: Presence = Presence.ABSENT
var _paused: bool = false
## Player's rule: take broken devices to the station before selling them.
var _dismantle_devices: bool = true
## Player's rule: search yard stashes when idle.
var _search_stashes: bool = false
## Takes parts off wrecks on wreck bays when nothing else waits (docs/car-wrecks.md).
var _strip_wrecks: bool = false
## Callable() -> Array of WreckBay; set by the scene.
var bays_provider: Callable
## Loading docks with the company truck (docs/freight-truck.md); the driver
## (focus "freight") loads and drives, everybody else brings bales.
var docks_provider: Callable
var _dock_target: LoadingDock
var _driving: bool = false
var _bay_target: WreckBay
## Salvage trips (docs/region.md): the way to the pickup (first point via the
## yard's paths, the rest walked straight; empty: no trip planned) and whether
## he is out in the region right now.
var _trip_route: Array[Vector3] = []
var _on_trip: bool = false
## Callable() -> Array of CollectionBin; set by the scene (docs/collection-bin.md).
var bins_provider: Callable
var _bin_target: CollectionBin
var stashes: YardStashes
var orders: YardOrders
var _stash_target: YardStash
var _upgrades: UpgradeProgress
## Tool in use ("", TOOL_CART or TOOL_CROWBAR); one at a time.
var _tool: String = ""
## Tool he is on his way to fetch.
var _tool_target: String = ""
var _cart_visual: Node3D
var _trolley_visual: Node3D
var _crowbar_visual: Node3D
var _hoist_visual: Node3D
## A waiting item needs a tool the yard does not own ("" = nothing missing).
var _missing_tool: String = ""
## Waypoint graph: positions and neighbour lists (built on first use).
var _nodes: Array[Vector3] = []
var _edges: Array = []
var _task: Task = Task.IDLE
var _last_task: Task = Task.IDLE
var _wallet: Wallet
var _objects: Dictionary = {}
var _drop_off: Node3D
var _carrying: Array[ScrapItem] = []
var _target: ScrapItem
var _path: Array[Vector3] = []
var _arrive_distance: float = 0.25
var _timer: float = 0.0
var _stuck_timer: float = 0.0
var _blocked: bool = false
var _seen: int = 0
var _stats: Dictionary = {"trips": 0, "items": 0, "revenue": 0, "wages": 0, "dismantled": 0, "opened": 0,
	"fed": 0, "stripped": 0}
var _status: String = ""
var _idle_timer: float = 0.0
var _refused: Dictionary = {}
var _squeezes: int = 0
var _last_position: Vector3 = Vector3.INF
var _rng := RandomNumberGenerator.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _visual_root: Node3D = $VisualRoot


func _ready() -> void:
	_rng.seed = 1912
	if profile != null:
		move_speed = profile.move_speed
		_search_stashes = profile.default_search_stashes
		_strip_wrecks = profile.default_strip_wrecks
	_apply_presence()


## `objects` is the scene's live registry (object ID -> Interactable).
func setup(wallet: Wallet, objects: Dictionary, drop_off: Node3D) -> void:
	_wallet = wallet
	_objects = objects
	_drop_off = drop_off


func get_presence() -> Presence:
	return _presence


## Optional: lets him use bought tools (the cart).
func set_upgrades(upgrades: UpgradeProgress) -> void:
	_upgrades = upgrades
	if _upgrades != null and not _upgrades.upgrade_purchased.is_connected(_on_upgrade_purchased):
		_upgrades.upgrade_purchased.connect(_on_upgrade_purchased)
	_update_cart_load()


func _on_upgrade_purchased(_definition: UpgradeDefinition) -> void:
	_update_cart_load()


## The transport trolley from Walt's catalog (docs/transport-trolley.md): every
## worker pushes one, carries more and needs no handcart for heavy pieces.
func has_trolley() -> bool:
	return _upgrades != null and _upgrades.get_bonus(UpgradeDefinition.STAT_STAFF_CAPACITY) > 0


## Pieces per trip: the profile plus the trolley.
func get_carry_capacity() -> int:
	var bonus: int = _upgrades.get_bonus(UpgradeDefinition.STAT_STAFF_CAPACITY) if _upgrades != null else 0
	return profile.carry_capacity + bonus if profile != null else bonus


func has_cart() -> bool:
	return _tool == TOOL_CART


## Tool in use: "", "cart" or "crowbar".
func get_tool() -> String:
	return _tool


## Tool a waiting item needs but the yard does not own ("" if none).
func get_missing_tool() -> String:
	return _missing_tool if _presence == Presence.HIRED and not _paused else ""


## True while a heavy item waits that he could only move with a cart.
func is_missing_cart() -> bool:
	return get_missing_tool() == TOOL_CART


## Presentation: working pose while pushing, prying, hoisting, searching, picking or dismantling.
func is_holding() -> bool:
	return _tool == TOOL_CART or _trolley_shown() or _task in [Task.PICKING, Task.DISMANTLING, Task.PRYING, Task.HOISTING, Task.SEARCHING,
		Task.STORING, Task.TAKING, Task.STRIPPING, Task.DUMPING]


## Tool an item needs before he can handle it ("" = none).
func tool_needed_for(item: ScrapItem) -> String:
	if item is SalvageableScrap and not (item as SalvageableScrap).is_salvaged():
		return (item as SalvageableScrap).required_tool
	if item != null and item.is_openable():
		return TOOL_CROWBAR
	if is_heavy(item):
		return "" if has_trolley() else TOOL_CART
	return ""


func _owns_tool(tool: String) -> bool:
	if _upgrades == null or _tool_spot(tool) == null:
		return false
	if tool == TOOL_CART:
		return _upgrades.is_owned(profile.cart_upgrade)
	return _upgrades.has_tool(tool)


func _tool_spot(tool: String) -> Marker3D:
	if tool == TOOL_CART:
		return cart_spot
	if tool == TOOL_CROWBAR:
		return crowbar_spot
	if tool == TOOL_HOIST:
		return hoist_spot
	return null


func _tool_display(tool: String) -> Node3D:
	if tool == TOOL_CART:
		return cart_display
	if tool == TOOL_CROWBAR:
		return crowbar_display
	if tool == TOOL_HOIST:
		return hoist_display
	return null


func is_heavy(item: ScrapItem) -> bool:
	return item != null and item.definition != null and item.definition.carry_size >= profile.heavy_carry_size


func is_hired() -> bool:
	return _presence == Presence.HIRED


func is_paused() -> bool:
	return _paused


## "working", "waiting", "blocked" or "paused"; empty unless hired.
func get_status() -> String:
	if _presence != Presence.HIRED:
		return ""
	if _paused:
		return STATUS_PAUSED
	if _blocked:
		return STATUS_BLOCKED
	if _task in [Task.TO_ITEM, Task.PICKING, Task.TO_COUNTER, Task.SELLING, Task.TO_STATION, Task.DISMANTLING,
			Task.TO_TOOL, Task.TO_TOOL_RETURN, Task.PRYING, Task.HOISTING, Task.TO_STASH, Task.SEARCHING,
			Task.TO_MACHINE, Task.FEEDING, Task.TO_STORAGE, Task.STORING, Task.TAKING, Task.TO_WRECK, Task.STRIPPING,
			Task.TO_DOCK, Task.LOADING, Task.DRIVING, Task.TO_BIN, Task.DUMPING]:
		return STATUS_WORKING
	return STATUS_WAITING


## Totals since the first hire: trips, items, revenue, wages (all ints).
func get_stats() -> Dictionary:
	return _stats.duplicate()


## How often he had to squeeze past an obstacle (route quality, tests).
func get_squeeze_count() -> int:
	return _squeezes


func get_carried_items() -> Array[ScrapItem]:
	return _carrying.duplicate()


func is_carrying(object_id: String) -> bool:
	for item: ScrapItem in _carrying:
		if is_instance_valid(item) and item.object_id == object_id:
			return true
	return false


## Whether broken devices are dismantled before they are sold.
func is_dismantling_devices() -> bool:
	return _dismantle_devices


## True when the yard has a station he could take devices to.
func can_dismantle() -> bool:
	return dismantle_station != null and station_spot != null


## Toggles the dismantling rule. Returns a result for the panel.
func toggle_dismantling() -> Dictionary:
	_dismantle_devices = not _dismantle_devices
	return Interactable.make_result(true, "ui.staff.dismantle_on" if _dismantle_devices else "ui.staff.dismantle_off",
		{"name": get_display_name()})


func is_stripping_wrecks() -> bool:
	return _strip_wrecks


func can_strip_wrecks() -> bool:
	return bays_provider.is_valid() and not (bays_provider.call() as Array).is_empty()


func toggle_strip_wrecks() -> Dictionary:
	_strip_wrecks = not _strip_wrecks
	if _strip_wrecks and _task in [Task.IDLE, Task.TO_REST] and not _paused and _presence == Presence.HIRED:
		_next_task()
	return Interactable.make_result(true, "ui.staff.strip_wrecks_on" if _strip_wrecks else "ui.staff.strip_wrecks_off",
		{"name": get_display_name()})


## Whether Juri searches yard stashes when idle.
func is_searching_stashes() -> bool:
	return _search_stashes


func can_search_stashes() -> bool:
	return stashes != null


## Toggles the stash-searching rule. Returns a result for the panel.
func toggle_search_stashes() -> Dictionary:
	_search_stashes = not _search_stashes
	if _search_stashes and _task in [Task.IDLE, Task.TO_REST] and not _paused and _presence == Presence.HIRED:
		_next_task()
	return Interactable.make_result(true, "ui.staff.search_stashes_on" if _search_stashes else "ui.staff.search_stashes_off",
		{"name": get_display_name()})


func get_display_name() -> String:
	return tr(profile.name_key) if profile != null else ""


# --- Player decisions ---------------------------------------------------------

## Hires him for the profile's fee. Fails without change if unaffordable.
func hire() -> Dictionary:
	if _presence != Presence.AVAILABLE or _wallet == null:
		return Interactable.make_result(false, "ui.interaction.unavailable")
	var args: Dictionary = {"name": get_display_name(), "fee": profile.hire_fee}
	if profile.hire_fee > 0:
		if not _wallet.can_afford(profile.hire_fee):
			return Interactable.make_result(false, "ui.staff.cannot_afford", args)
		_wallet.debit(profile.hire_fee, _wallet.next_transaction_id("staff_hire"), "ui.ledger.staff_hire")
	_set_presence(Presence.HIRED)
	_paused = false
	_say("hired")
	_update_cart_load()
	_next_task()
	_refresh_label()
	return Interactable.make_result(true, "ui.staff.hired", args)


## Pauses or resumes the work. He keeps what he carries.
func toggle_pause() -> Dictionary:
	if _presence != Presence.HIRED:
		return Interactable.make_result(false, "ui.interaction.unavailable")
	if is_on_trip():
		return Interactable.make_result(false, "ui.staff.on_trip", {"name": get_display_name()})
	_paused = not _paused
	_path.clear()
	_blocked = false
	_say("paused" if _paused else "resumed")
	if not _paused:
		_next_task()
	else:
		_task = Task.IDLE
	_refresh_label()
	return Interactable.make_result(true, "ui.staff.paused" if _paused else "ui.staff.resumed",
		{"name": get_display_name()})


## Ends the employment. Carried items go back onto the drop-off spot and he
## waits at the gate again, in case the player changes their mind.
func dismiss() -> Dictionary:
	if claims != null:
		claims.release_all(self, "item:")
		claims.release_all(self, "stash:")
		claims.release_all(self, "storage:")
		claims.release_all(self, "wreck:")
	if _presence != Presence.HIRED:
		return Interactable.make_result(false, "ui.interaction.unavailable")
	if is_on_trip():
		return Interactable.make_result(false, "ui.staff.on_trip", {"name": get_display_name()})
	_return_carried_items()
	_set_tool("")
	_paused = false
	_blocked = false
	_set_presence(Presence.AVAILABLE)
	_say("dismissed")
	_next_task()
	return Interactable.make_result(true, "ui.staff.dismissed", {"name": get_display_name()})


## Called by the scene for every new arrival at the drop-off spot.
## Shows up at the gate asking for work (if not there yet).
func arrive() -> void:
	if _presence != Presence.ABSENT:
		return
	global_position = wait_spot.global_position if wait_spot != null else global_position
	_face_marker(wait_spot)
	reset_physics_interpolation()
	_set_presence(Presence.AVAILABLE)
	_say("appear")


## Arrives on conditions checked by the scene (requires_hired / requires_placed).
func arrives_on_conditions() -> bool:
	return profile != null and (not profile.requires_hired.is_empty() or not profile.requires_placed.is_empty()
			or not profile.requires_owned.is_empty())


func on_delivery_arrived() -> void:
	_seen += 1
	if _presence == Presence.ABSENT and profile != null and not arrives_on_conditions() \
			and _seen >= profile.appear_after_deliveries:
		global_position = wait_spot.global_position if wait_spot != null else global_position
		_face_marker(wait_spot)
		reset_physics_interpolation()
		_set_presence(Presence.AVAILABLE)
		_say("appear")


# --- Save -----------------------------------------------------------------------

func get_save_state() -> Dictionary:
	var data: Dictionary = {"presence": PRESENCE_NAMES[_presence], "seen": _seen, "paused": _paused,
		"dismantle": _dismantle_devices, "search_stashes": _search_stashes, "strip_wrecks": _strip_wrecks, "tool": _tool, "stats": _stats.duplicate()}
	if _presence != Presence.ABSENT:
		data["position"] = [snappedf(global_position.x, 0.001), snappedf(global_position.y, 0.001),
			snappedf(global_position.z, 0.001)]
		data["yaw"] = snappedf(_visual_root.rotation.y, 0.0001)
	var ids: Array = []
	for item: ScrapItem in _carrying:
		if is_instance_valid(item):
			ids.append(item.object_id)
	data["carrying"] = ids
	return data


## Call after the world object states were applied (carried items exist and
## are in state "carried") and before the player's basket is checked.
func apply_save_state(data: Dictionary) -> void:
	_seen = int(data.get("seen", 0))
	var saved_stats: Variant = data.get("stats", {})
	if typeof(saved_stats) == TYPE_DICTIONARY:
		for key: String in _stats:
			_stats[key] = int(saved_stats.get(key, 0))
	var presence: int = PRESENCE_NAMES.find(str(data.get("presence", "absent")))
	if presence == -1:
		presence = Presence.ABSENT
	if presence == Presence.ABSENT and profile != null and _seen >= profile.appear_after_deliveries:
		presence = Presence.AVAILABLE
	_presence = presence as Presence
	_paused = bool(data.get("paused", false)) and _presence == Presence.HIRED
	_dismantle_devices = bool(data.get("dismantle", true))
	_search_stashes = bool(data.get("search_stashes", profile.default_search_stashes if profile != null else false))
	_strip_wrecks = bool(data.get("strip_wrecks", profile.default_strip_wrecks if profile != null else false))
	var saved_tool: String = str(data.get("tool", TOOL_CART if bool(data.get("cart", false)) else ""))
	_set_tool(saved_tool if _presence == Presence.HIRED and saved_tool in [TOOL_CART, TOOL_CROWBAR, TOOL_HOIST] else "")
	var saved_position: Variant = data.get("position")
	if typeof(saved_position) == TYPE_ARRAY and saved_position.size() == 3:
		global_position = Vector3(saved_position[0], saved_position[1], saved_position[2])
		_visual_root.rotation.y = float(data.get("yaw", 0.0))
	elif _presence != Presence.ABSENT and wait_spot != null:
		global_position = wait_spot.global_position
	reset_physics_interpolation()
	_carrying.clear()
	for object_id: Variant in data.get("carrying", []):
		var item: ScrapItem = _objects.get(str(object_id)) as ScrapItem
		if item != null and item.get_state() == ScrapItem.State.CARRIED:
			_carrying.append(item)
	if _presence != Presence.HIRED:
		_return_carried_items()
	_apply_presence()
	_next_task()


# --- Work loop ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _presence == Presence.ABSENT:
		return
	if _task != _last_task:
		_last_task = _task
		_refresh_label()
	var target_velocity := Vector3.ZERO
	if _task == Task.TO_REST and _presence == Presence.HIRED and not _paused and (_find_item() != null or _has_drive_job()
			or not _trip_route.is_empty()):
		_next_task()
	match _task:
		Task.TO_ITEM, Task.TO_COUNTER, Task.TO_REST, Task.TO_STATION, Task.TO_TOOL, Task.TO_TOOL_RETURN, Task.TO_MACHINE, 				Task.TO_STASH, Task.TO_STORAGE, Task.TO_WRECK, Task.TO_DOCK, Task.TO_BIN, Task.TO_VEHICLE:
			target_velocity = _follow_path(delta)
			if _path.is_empty():
				_arrived()
		Task.PICKING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_pick()
		Task.SELLING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_sale()
		Task.DISMANTLING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_dismantling()
		Task.PRYING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_prying()
		Task.HOISTING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_hoisting()
		Task.FEEDING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_feeding()
		Task.SEARCHING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_searching()
		Task.STORING, Task.TAKING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_storage()
		Task.STRIPPING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_stripping()
		Task.DUMPING:
			_timer -= delta
			if _timer <= 0.0:
				_finish_dumping()
		Task.LOADING:
			if _dock_target == null or not is_instance_valid(_dock_target) or not _dock_target.is_loading():
				if _dock_target != null and is_instance_valid(_dock_target) and _dock_target.is_truck_away():
					_start_driving(_dock_target)
				else:
					_next_task()
		Task.DRIVING:
			if _on_trip:
				pass
			elif _dock_target == null or not is_instance_valid(_dock_target) or not _dock_target.is_truck_away():
				_stop_driving()
		Task.IDLE:
			_idle(delta)
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(target_velocity, 12.0 * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	_face(delta, horizontal)
	var display: Node3D = _tool_display(_tool)
	if display != null and display.visible:
		# The catalog shows bought wares; this one is with him right now.
		display.visible = false
	_update_status()


## Decides what to do next; only ever called when the last step finished.
func _next_task() -> void:
	_last_position = global_position
	_path.clear()
	_blocked = false
	_stuck_timer = 0.0
	_target = null
	_stash_target = null
	_storage_target = null
	if claims != null:
		claims.release_all(self, "item:")
		claims.release_all(self, "stash:")
		claims.release_all(self, "storage:")
		claims.release_all(self, "wreck:")
	if _driving and (_presence != Presence.HIRED or _dock_target == null or not is_instance_valid(_dock_target)
			or not _dock_target.is_truck_away()):
		# Dismissed or the truck is back: out of the cab first.
		_driving = false
		if _dock_target != null and is_instance_valid(_dock_target):
			global_position = _dock_target.get_driver_spot()
			if _dock_target.driver == self:
				_dock_target.driver = null
		reset_physics_interpolation()
		_apply_presence()
	if _presence == Presence.AVAILABLE:
		_walk_to(_marker_position(wait_spot), Task.TO_REST)
		return
	if _on_trip:
		_task = Task.DRIVING
		return
	if _presence != Presence.HIRED or _paused:
		# Paused on the road: the trip still ends at home.
		_task = Task.DRIVING if _driving else Task.IDLE
		return
	if not _trip_route.is_empty() and _carrying.is_empty() and not _driving:
		# Hands free first, tools back to the shed, then off to the pickup.
		if _tool != "":
			_go_return_tool()
			return
		_set_missing_tool("")
		_arrive_distance = 0.4
		_path = _path_to(_trip_route[0])
		_path.append_array(_trip_route.slice(1))
		_task = Task.TO_VEHICLE
		return
	if profile.focus == "freight" and _go_drive():
		return
	var device: ScrapItem = _carried_device()
	if device != null and _wants_dismantling(device):
		_arrive_distance = 0.2
		_path = _path_to(station_spot.global_position)
		_task = Task.TO_STATION
		return
	# Crowbar and hoist go back to the shed as soon as the next job does not
	# need them (feedback 29.11.: no walking around with the crowbar).
	if (_tool == TOOL_CROWBAR or _tool == TOOL_HOIST) and not _next_job_needs(_tool, device):
		_go_return_tool()
		return
	if _carrying.is_empty() and _go_fetch_for_order():
		return
	if profile.focus == "wrecks" and _carrying.is_empty() and device == null and _go_strip_wreck():
		return
	if device == null and not _carries_heavy() and _carrying.size() < get_carry_capacity():
		var item: ScrapItem = _find_item(not _carrying.is_empty())
		var needed: String = tool_needed_for(item)
		if item != null and needed != _tool and (needed != "" or _tool == TOOL_CART):
			# One tool at a time: park the wrong one, then fetch the right one.
			if _tool != "":
				_go_return_tool()
				return
			_tool_target = needed
			_claim("tool:" + needed)
			_claim("item:" + item.object_id)
			_arrive_distance = 0.25
			_path = _path_to(_tool_spot(needed).global_position)
			_task = Task.TO_TOOL
			_say("takes_" + needed)
			return
		if item != null:
			_claim("item:" + item.object_id)
			_target = item
			_arrive_distance = 0.9 if _tool == TOOL_CART else 0.55
			_path = _path_to(item.global_position)
			_task = Task.TO_ITEM
			return
	if not _carrying.is_empty():
		# Active neighbor orders have priority over feeding machines or regular sales.
		if not _carries_order_item():
			# Processing pays more than selling: feed a machine that takes some of it.
			var machine: Node3D = _feed_target()
			if machine != null:
				_machine_target = machine
				_arrive_distance = 0.3
				_path = _path_to(_feed_point(machine))
				_task = Task.TO_MACHINE
				return
			# No machine takes it right now: buffer it next to one that will.
			var storage: PlacedStorage = _deposit_target()
			if storage != null:
				_go_to_storage(storage, false)
				return
		# A collection bin closer than the counter takes loose pieces (docs/collection-bin.md).
		if not _carries_order_item():
			var bin: CollectionBin = _find_bin()
			if bin != null:
				_bin_target = bin
				_arrive_distance = 0.6
				_path = _path_to(bin.global_position)
				_task = Task.TO_BIN
				return
		_arrive_distance = 0.2
		_path = _path_to(_marker_position(counter_spot))
		_task = Task.TO_COUNTER
		return
	if _go_strip_wreck():
		return
	var stash: YardStash = _find_stash()
	if stash != null:
		var stash_tool: String = stash.definition.required_tool
		if stash_tool != _tool:
			if _tool != "":
				_go_return_tool()
				return
			_tool_target = stash_tool
			_claim("tool:" + stash_tool)
			_claim("stash:" + stash.definition.id)
			_arrive_distance = 0.25
			_path = _path_to(_tool_spot(stash_tool).global_position)
			_task = Task.TO_TOOL
			_say("takes_" + stash_tool)
			return
		_claim("stash:" + stash.definition.id)
		_stash_target = stash
		_arrive_distance = 1.1
		_path = _path_to(stash.get_interaction_point_near(global_position))
		_task = Task.TO_STASH
		return
	if _tool != "":
		_go_return_tool()
		return
	_walk_to(_rest_point(), Task.TO_REST)


func _work_factor() -> float:
	if work_factor_provider.is_valid():
		return float(work_factor_provider.call(global_position))
	return 1.0


## Whether the job the worker would do next needs this tool: the next item
## to pick (if he can pick any) or, with empty hands and nothing to pick, the
## next stash.
func _next_job_needs(tool: String, device: ScrapItem) -> bool:
	if device == null and not _carries_heavy() and _carrying.size() < get_carry_capacity():
		var item: ScrapItem = _find_item(not _carrying.is_empty())
		if item != null:
			return tool_needed_for(item) == tool
	if not _carrying.is_empty() or _find_wreck() != null:
		return false
	var stash: YardStash = _find_stash()
	return stash != null and stash.definition.required_tool == tool


func _rest_point() -> Vector3:
	if rest_provider.is_valid():
		var spot: Dictionary = rest_provider.call()
		if not spot.is_empty():
			return spot["position"]
	return _marker_position(rest_spot)


func _go_return_tool() -> void:
	_arrive_distance = 0.25
	_path = _path_to(_tool_spot(_tool).global_position)
	_task = Task.TO_TOOL_RETURN


func _walk_to(point: Vector3, task: Task) -> void:
	_arrive_distance = 0.2
	_path = _path_to(point)
	_task = task


func _arrived() -> void:
	match _task:
		Task.TO_ITEM:
			if _is_workable(_target) and _target is SalvageableScrap and not (_target as SalvageableScrap).is_salvaged() \
					and _tool == (_target as SalvageableScrap).required_tool:
				_task = Task.HOISTING
				_timer = (_target as SalvageableScrap).salvage_seconds * profile.tool_time_factor * _work_factor()
				(_target as SalvageableScrap).on_hold_started()
			elif _target != null and is_instance_valid(_target) and _is_takeable(_target) and not _is_workable(_target) \
					and not _target.is_openable():
				_task = Task.PICKING
				_timer = profile.pick_seconds * _work_factor()
			elif _is_workable(_target) and _target.is_openable():
				_task = Task.PRYING
				_timer = _target.definition.open_seconds * profile.tool_time_factor * _work_factor()
			elif _is_workable(_target):
				_task = Task.PICKING
				_timer = profile.pick_seconds * _work_factor()
			else:
				_next_task()
		Task.TO_COUNTER:
			_task = Task.SELLING
			_timer = profile.sell_seconds * _work_factor()
		Task.TO_MACHINE:
			_task = Task.FEEDING
			_timer = profile.pick_seconds * _work_factor()
		Task.TO_STORAGE:
			_task = Task.TAKING if _storage_take else Task.STORING
			_timer = profile.pick_seconds * _work_factor()
		Task.TO_STASH:
			if _stash_target != null and is_instance_valid(_stash_target) and _stash_target.definition != null \
					and stashes != null and stashes.get_charges(_stash_target.definition.id) > 0:
				_task = Task.SEARCHING
				_timer = _stash_target.definition.search_seconds * profile.tool_time_factor * _work_factor()
			else:
				_next_task()
		Task.TO_BIN:
			if _bin_target != null and is_instance_valid(_bin_target):
				_task = Task.DUMPING
				_timer = profile.pick_seconds * _work_factor()
			else:
				_next_task()
		Task.TO_WRECK:
			if _bay_target != null and is_instance_valid(_bay_target) and _can_strip(_bay_target):
				_task = Task.STRIPPING
				_timer = _bay_target.table.part_seconds * profile.tool_time_factor * _work_factor()
				_say("strips")
			else:
				_next_task()
		Task.TO_DOCK:
			if _dock_target != null and is_instance_valid(_dock_target) and _dock_target.start_loading(self):
				_task = Task.LOADING
				_face_point(_dock_target.global_position)
				_say("loads")
			else:
				_next_task()
		Task.TO_VEHICLE:
			if not _trip_route.is_empty():
				start_trip()
				trip_boarded.emit()
			else:
				_next_task()
		Task.TO_TOOL:
			_set_tool(_tool_target)
			_next_task()
		Task.TO_TOOL_RETURN:
			_set_tool("")
			_next_task()
		Task.TO_STATION:
			_task = Task.DISMANTLING
			var device: ScrapItem = _carried_device()
			_timer = dismantle_station.get_seconds_for(device) * profile.tool_time_factor * _work_factor()
			_say("dismantles")
		Task.TO_REST:
			_task = Task.IDLE
			_idle_timer = 0.0
			_face_marker(wait_spot if _presence == Presence.AVAILABLE else rest_spot)
			if _presence == Presence.HIRED and rest_provider.is_valid():
				var spot: Dictionary = rest_provider.call()
				if not spot.is_empty():
					_visual_root.rotation.y = spot["yaw"]


func _finish_pick() -> void:
	if (_is_workable(_target) or _is_takeable(_target)) and _carrying.size() < get_carry_capacity():
		_target.set_state(ScrapItem.State.CARRIED)
		_carrying.append(_target)
		picked_up.emit(_target)
		_update_cart_load()
	_next_task()


## Swaps the carried device for the station's outputs.
func _finish_dismantling() -> void:
	var device: ScrapItem = _carried_device()
	if device != null and dismantle_station != null:
		var outputs: Array[ScrapItem] = dismantle_station.dismantle_for_staff(device)
		if not outputs.is_empty():
			_carrying.erase(device)
			_carrying.append_array(outputs)
			_stats["dismantled"] += 1
			dismantled.emit(device, outputs)
	_next_task()


## Puts everything the machine takes into its hopper.
func _finish_feeding() -> void:
	var machine: Node3D = _machine_target
	_machine_target = null
	if machine != null and is_instance_valid(machine) and machine.has_method("accept_item"):
		var fed: int = 0
		for item: ScrapItem in _carrying.duplicate():
			if _may_feed(machine, item) and machine.accept_item(item):
				_carrying.erase(item)
				fed += 1
		_update_cart_load()
		if fed > 0:
			_stats["fed"] = int(_stats.get("fed", 0)) + fed
			fed_machine.emit(machine, fed)
	_next_task()


# --- Storages as machine buffers (docs/storage-supply.md) ------------------------

func _storages() -> Array:
	return storages_provider.call() if storages_provider.is_valid() else []


## A storage with room next to a machine that will take one of his pieces.
func _deposit_target() -> PlacedStorage:
	var best: PlacedStorage
	var best_distance: float = INF
	for value: Variant in _storages():
		var storage: PlacedStorage = value as PlacedStorage
		if storage == null or storage.get_free_space() <= 0 or _storable(storage).is_empty():
			continue
		var distance: float = storage.global_position.distance_to(global_position)
		if distance < best_distance:
			best = storage
			best_distance = distance
	return best


## His pieces that a machine supplied by this storage will take later.
func _storable(storage: PlacedStorage) -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	var machines: Array[Node3D] = storage.get_supplied_machines()
	for item: ScrapItem in _carrying:
		if not is_instance_valid(item) or (orders != null and orders.needs_item(item.get_item_id())):
			continue
		for machine: Node3D in machines:
			if PlacedStorage.machine_wants(machine, item):
				items.append(item)
				break
	return items


## Empty-handed with an open order whose pieces lie in a storage: fetch them.
func _go_fetch_for_order() -> bool:
	if orders == null:
		return false
	var wanted: Callable = func(item_id: String) -> bool: return orders.needs_item(item_id)
	var best: PlacedStorage
	var best_distance: float = INF
	for value: Variant in _storages():
		var storage: PlacedStorage = value as PlacedStorage
		if storage == null or not storage.holds_item(wanted) or _taken_by_colleague("storage:" + storage.object_id):
			continue
		var distance: float = storage.global_position.distance_to(global_position)
		if distance < best_distance:
			best = storage
			best_distance = distance
	if best == null:
		return false
	_claim("storage:" + best.object_id)
	_go_to_storage(best, true)
	return true


func _go_to_storage(storage: PlacedStorage, take: bool) -> void:
	_storage_target = storage
	_storage_take = take
	_arrive_distance = 0.4
	var away: Vector3 = global_position - storage.global_position
	away.y = 0.0
	var side: Vector3 = away.normalized() if away.length() > 0.01 else Vector3.BACK
	_path = _path_to(storage.global_position + side * 1.2)
	_task = Task.TO_STORAGE


func _finish_storage() -> void:
	var storage: PlacedStorage = _storage_target
	_storage_target = null
	if storage != null and is_instance_valid(storage):
		if _storage_take:
			var wanted: Callable = func(item_id: String) -> bool: return orders != null and orders.needs_item(item_id)
			var taken: Array[ScrapItem] = storage.take_items(wanted, get_carry_capacity() - _carrying.size())
			for item: ScrapItem in taken:
				_carrying.append(item)
				picked_up.emit(item)
		else:
			for item: ScrapItem in storage.store_items(_storable(storage)):
				_carrying.erase(item)
			_stats["stored"] = int(_stats.get("stored", 0)) + 1
		_update_cart_load()
	if claims != null:
		claims.release_all(self, "storage:")
	_next_task()


## Whether he may put this piece into this machine. Pieces that already came
## out of a sorting machine never go back into one (no loops).
func _may_feed(machine: Node3D, item: ScrapItem) -> bool:
	if not is_instance_valid(item) or not machine.can_accept(item.get_item_id()):
		return false
	if machine is SortingMachine and item.object_id.begins_with(SortingMachine.OBJECT_PREFIX):
		return false
	# The cable stripper gets cables from him; pipes and electronics go to a
	# press (docs/cable-stripper.md).
	if machine is CableStripper and not (machine as CableStripper).strips(item.get_item_id()):
		return false
	if machine is ScrapPress and machine_channel_provider.is_valid():
		var channel: String = str(machine_channel_provider.call(machine))
		if not channel.is_empty():
			var group: MaterialGroup = (machine as ScrapPress).profile.group_for(item.get_item_id())
			if group != null and group.id != channel and _press_count() > 1:
				return false
	return true


func _press_count() -> int:
	if not machines_provider.is_valid():
		return 0
	var count: int = 0
	for machine: Node3D in machines_provider.call():
		if is_instance_valid(machine) and machine is ScrapPress:
			count += 1
	return count


func _carries_group(press: ScrapPress, group_id: String) -> bool:
	if press == null or press.profile == null:
		return false
	for item: ScrapItem in _carrying:
		if is_instance_valid(item):
			var group: MaterialGroup = press.profile.group_for(item.get_item_id())
			if group != null and group.id == group_id:
				return true
	return false


## The best machine for what he carries: the sorting machine if it is part of
## a chain, otherwise a press (preferring one dedicated to a carried material).
## Null if none takes anything.
func _feed_target() -> Node3D:
	if not machines_provider.is_valid():
		return null
	var best: Node3D
	var best_rank: int = 99
	var best_distance: float = INF
	for machine: Node3D in machines_provider.call():
		if not is_instance_valid(machine) or not machine.has_method("can_accept"):
			continue
		var takes: bool = false
		for item: ScrapItem in _carrying:
			if _may_feed(machine, item):
				takes = true
				break
		if not takes:
			continue
		# A sorting machine is only offered when its bins feed belts (the
		# provider decides); then the chain starts there.
		var rank: int = 2
		if machine is SortingMachine:
			rank = 0
		elif machine is CableStripper:
			rank = 1
		elif machine is ScrapPress and machine_channel_provider.is_valid():
			var channel: String = str(machine_channel_provider.call(machine))
			if not channel.is_empty():
				rank = 1 if _carries_group(machine as ScrapPress, channel) else 3
		var distance: float = machine.global_position.distance_to(global_position)
		if rank < best_rank or rank == best_rank and distance < best_distance:
			best = machine
			best_rank = rank
			best_distance = distance
	return best


## Where he stands to feed a machine: in front of its hopper.
func _feed_point(machine: Node3D) -> Vector3:
	var hopper: Node = machine.find_child("Hopper", true, false)
	if hopper is Interactable:
		return (hopper as Interactable).get_interaction_point()
	return machine.global_position


## Finished bales waiting on press trays: he fetches and sells them.
func _machine_outputs() -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	if outputs_provider.is_valid():
		items.assign(outputs_provider.call())
		return items
	if not machines_provider.is_valid():
		return items
	for machine: Node3D in machines_provider.call():
		if is_instance_valid(machine) and machine is ScrapPress:
			items.append_array((machine as ScrapPress).get_output_items())
	return items


## Opens the crate he stands at; its contents land on the pallet.
func _finish_prying() -> void:
	if _is_workable(_target) and _target.is_openable() and _tool == TOOL_CROWBAR:
		_target.pry_open()
		_stats["opened"] += 1
		pried_open.emit(_target)
	_next_task()


## Frees a stuck salvageable object; he then fetches the cart if it is heavy.
func _finish_hoisting() -> void:
	if _is_workable(_target) and _target is SalvageableScrap and not (_target as SalvageableScrap).is_salvaged() \
			and _tool == (_target as SalvageableScrap).required_tool:
		var salvage: SalvageableScrap = _target as SalvageableScrap
		salvage.salvage_in_place()
		_stats["opened"] += 1
		salvaged.emit(salvage)
	_next_task()


func _set_missing_tool(missing: String) -> void:
	if missing == _missing_tool:
		return
	_missing_tool = missing
	if not missing.is_empty():
		_say("needs_" + missing)
	status_changed.emit(_status)


func _carries_heavy() -> bool:
	for item: ScrapItem in _carrying:
		if is_instance_valid(item) and is_heavy(item):
			return true
	return false


func _trolley_shown() -> bool:
	return _trolley_visual != null and _trolley_visual.visible


## Shows the trolley while he has no tool in his hands, with what he carries on it.
func _update_trolley() -> void:
	var shown: bool = has_trolley() and _presence == Presence.HIRED and _tool.is_empty()
	if shown and _trolley_visual == null and _visual_root != null:
		_trolley_visual = TROLLEY_SCENE.instantiate()
		_trolley_visual.name = "Trolley"
		_visual_root.add_child(_trolley_visual)
		_trolley_visual.position = Vector3(0, 0, 0.95)
	if _trolley_visual == null:
		return
	_trolley_visual.visible = shown
	var load_root: Node3D = _trolley_visual.get_node_or_null("Load") as Node3D
	if load_root == null:
		load_root = Node3D.new()
		load_root.name = "Load"
		_trolley_visual.add_child(load_root)
		load_root.position = Vector3(0, 0.42, 0)
	for child: Node in load_root.get_children():
		child.queue_free()
	var index: int = 0
	for item: ScrapItem in _carrying:
		if not is_instance_valid(item) or item.definition == null or item.definition.model == null:
			continue
		var piece: Node3D = item.definition.model.instantiate()
		load_root.add_child(piece)
		piece.position = Vector3((index % 2) * 0.3 - 0.15, int(index / 2) * 0.12, 0.0)
		index += 1


## Takes or parks a tool (state and the visible models).
func _set_tool(tool: String) -> void:
	if claims != null:
		if not _tool.is_empty() and _tool != tool:
			claims.release("tool:" + _tool, self)
		if not tool.is_empty():
			claims.claim("tool:" + tool, self)
	_tool = tool
	for other: String in [TOOL_CART, TOOL_CROWBAR, TOOL_HOIST]:
		var display: Node3D = _tool_display(other)
		if display != null:
			var in_use: bool = other == tool if claims == null else claims.holder("tool:" + other) != null
			display.visible = not in_use and _owns_tool(other)
	if tool == TOOL_CART and _cart_visual == null and cart_scene != null:
		_cart_visual = cart_scene.instantiate()
		_cart_visual.name = "PushedCart"
		_visual_root.add_child(_cart_visual)
		# The handle sits 1.1 m behind the cart's centre: put it in his hands.
		_cart_visual.position = Vector3(0, 0, 1.45)
		_cart_visual.rotation.y = PI
	if _cart_visual != null:
		_cart_visual.visible = tool == TOOL_CART
	if tool == TOOL_CROWBAR and _crowbar_visual == null:
		_crowbar_visual = _make_crowbar_visual()
	if _crowbar_visual != null:
		_crowbar_visual.visible = tool == TOOL_CROWBAR
	if tool == TOOL_HOIST and _hoist_visual == null:
		_hoist_visual = _make_hoist_visual()
	if _hoist_visual != null:
		_hoist_visual.visible = tool == TOOL_HOIST
	_update_cart_load()


## A compact pulley block in his right glove (presentation only).
func _make_hoist_visual() -> Node3D:
	var hand: Node3D = get_node_or_null("VisualRoot/PlaceholderModel/Torso/ArmR") as Node3D
	var parent: Node3D = hand if hand != null else _visual_root
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.56, 0.16)
	var pulley := MeshInstance3D.new()
	pulley.name = "HeldHoist"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.24, 0.12)
	mesh.material = material
	pulley.mesh = mesh
	parent.add_child(pulley)
	pulley.position = Vector3(0, -0.52, 0.12) if hand != null else Vector3(0.3, 0.9, 0.2)
	return pulley


## A red crowbar in his right glove (presentation only).
func _make_crowbar_visual() -> Node3D:
	var hand: Node3D = get_node_or_null("VisualRoot/PlaceholderModel/Torso/ArmR") as Node3D
	var parent: Node3D = hand if hand != null else _visual_root
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.25, 0.18)
	var bar := MeshInstance3D.new()
	bar.name = "HeldCrowbar"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.75, 0.05)
	mesh.material = material
	bar.mesh = mesh
	parent.add_child(bar)
	bar.position = Vector3(0, -0.55, 0.12) if hand != null else Vector3(0.3, 0.9, 0.2)
	bar.rotation = Vector3(1.2, 0, 0)
	var claw := MeshInstance3D.new()
	var claw_mesh := BoxMesh.new()
	claw_mesh.size = Vector3(0.05, 0.05, 0.16)
	claw_mesh.material = material
	claw.mesh = claw_mesh
	bar.add_child(claw)
	claw.position = Vector3(0, 0.37, 0.06)
	return bar


## Heavy load lies visibly on the cart (presentation only).
func _update_cart_load() -> void:
	_update_trolley()
	if _cart_visual == null:
		return
	var load_root: Node3D = _cart_visual.get_node_or_null("Load") as Node3D
	if load_root == null:
		load_root = Node3D.new()
		load_root.name = "Load"
		_cart_visual.add_child(load_root)
		load_root.position = Vector3(0, 0.55, 0)
	for child: Node in load_root.get_children():
		child.queue_free()
	for item: ScrapItem in _carrying:
		if is_instance_valid(item) and is_heavy(item) and item.definition.model != null:
			load_root.add_child(item.definition.model.instantiate())


func _carried_device() -> ScrapItem:
	for item: ScrapItem in _carrying:
		if is_instance_valid(item) and item.definition.category == profile.device_category:
			return item
	return null


func _wants_dismantling(device: ScrapItem) -> bool:
	if orders != null and is_instance_valid(device) and orders.needs_item(device.get_item_id()):
		return false
	return _dismantle_devices and can_dismantle() and dismantle_station.accepts(device)


func _carries_order_item() -> bool:
	if orders == null:
		return false
	for item: ScrapItem in _carrying:
		if is_instance_valid(item) and orders.needs_item(item.get_item_id()):
			return true
	return false


func _finish_sale() -> void:
	var count: int = 0
	var items: Array[ScrapItem] = []
	for item: ScrapItem in _carrying:
		if is_instance_valid(item) and item.get_state() == ScrapItem.State.CARRIED:
			items.append(item)
			count += 1
	_carrying.clear()
	_update_cart_load()
	if count > 0 and _wallet != null:
		var order_credits: int = 0
		var regular_items: Array[ScrapItem] = items
		if orders != null:
			var order_res: Dictionary = orders.deliver_items(items, _wallet)
			order_credits = int(order_res["order_credits"])
			for delivered_item: ScrapItem in order_res["consumed_items"]:
				delivered_item.set_state(ScrapItem.State.SOLD)
			regular_items = []
			regular_items.assign(order_res["remaining_items"])
		var regular_total: int = 0
		for item: ScrapItem in regular_items:
			regular_total += MarketPrices.price_of(item.definition)
		var wage: int = mini(profile.wage_per_item * regular_items.size(), regular_total)
		if regular_total > 0:
			_wallet.credit(regular_total, _wallet.next_transaction_id("staff_sale"), "ui.ledger.staff_sale")
		if wage > 0:
			_wallet.debit(wage, _wallet.next_transaction_id("staff_wage"), "ui.ledger.staff_wage")
		for item: ScrapItem in regular_items:
			item.set_state(ScrapItem.State.SOLD)
		var revenue: int = regular_total + order_credits
		_stats["trips"] += 1
		_stats["items"] += count
		_stats["revenue"] += revenue
		_stats["wages"] += wage
		if _stats["trips"] == 1:
			_say("first_sale")
		sold.emit(count, revenue, wage)
	_next_task()


func _idle(delta: float) -> void:
	if _presence != Presence.HIRED:
		return
	if not _paused:
		if _find_item() != null or _find_stash() != null or _has_drive_job() or not _trip_route.is_empty():
			_next_task()
			return
	_idle_timer += delta
	if profile != null and _idle_timer >= profile.idle_line_seconds:
		_idle_timer = 0.0
		if not _paused:
			_say("idle")


## Nearest allowed item lying in the work area, or null. Devices travel
## alone, so they are skipped while he already carries something.
func _find_item(skip_devices: bool = false) -> ScrapItem:
	if _drop_off == null or profile == null:
		return null
	var best: ScrapItem
	var best_distance: float = INF
	var best_priority: int = -1
	var missing_tool: String = ""
	var bales: Array[ScrapItem] = _machine_outputs()
	var candidates: Array = _objects.values()
	for bale: ScrapItem in bales:
		if not candidates.has(bale):
			candidates.append(bale)
	for target: Variant in candidates:
		var item: ScrapItem = target as ScrapItem
		if not _is_workable(item) and not (bales.has(item) and _is_takeable(item)):
			continue
		if not profile.allowed_categories.has(item.definition.category):
			if not _refused.has(item.object_id):
				_refused[item.object_id] = true
				_say("refuses")
			continue
		var needed: String = tool_needed_for(item)
		if not needed.is_empty() and not _owns_tool(needed):
			missing_tool = needed
			continue
		if _taken_by_colleague("item:" + item.object_id):
			continue
		if not needed.is_empty() and needed != _tool and _taken_by_colleague("tool:" + needed):
			continue
		if skip_devices and (item.definition.category == profile.device_category or not needed.is_empty()):
			continue
		var is_output: bool = bales.has(item)
		var priority: int = _priority_for(is_output, item)
		var distance: float = item.global_position.distance_to(global_position)
		if priority > best_priority or (priority == best_priority and distance < best_distance):
			best = item
			best_priority = priority
			best_distance = distance
	_set_missing_tool(missing_tool)
	return best


func _claim(key: String) -> void:
	if claims != null:
		claims.claim(key, self)


func _taken_by_colleague(key: String) -> bool:
	return claims != null and not claims.is_free(key, self)


## Work preferences once two workers are hired (docs/second-employee.md): the
## pallet person takes loose scrap first, the machine person bales and machine
## outputs. Alone, finished bales come first (they block the presses).
func _priority_for(is_output: bool, item: ScrapItem = null) -> int:
	if claims == null or claims.hired_count() < 2 or profile.focus.is_empty():
		return 1 if is_output else 0
	if profile.focus == "machines":
		return 1 if is_output else 0
	if profile.focus == "wrecks":
		# Parts on a wreck bay's mat first: they block the next part.
		var owner_node: Node = item.get_parent() if item != null else null
		if owner_node is WreckBay:
			return 2
		return 1 if is_output else 0
	return 0 if is_output else 1


## Lying in the world, whereever it is (press trays are outside his area).
func _is_takeable(item: ScrapItem) -> bool:
	return is_instance_valid(item) and item.definition != null and item.get_state() == ScrapItem.State.IN_WORLD


func _is_workable(target: Variant) -> bool:
	# The target may have been freed meanwhile (sold, opened, dismantled).
	if target == null or not is_instance_valid(target) or not target is ScrapItem:
		return false
	var item: ScrapItem = target
	if item.definition == null:
		return false
	# Machine outputs near the pallet are not loose scrap; the ones he may
	# fetch come from `outputs_provider`.
	var owner_machine: Node = item.get_parent()
	if owner_machine != null and owner_machine.has_method("holds_output") and owner_machine.holds_output(item):
		return false
	if item.get_state() != ScrapItem.State.IN_WORLD or _drop_off == null:
		return false
	if item is SalvageableScrap:
		return true
	# Parts on a wreck bay's mat (docs/car-wrecks.md).
	if owner_machine != null and owner_machine.has_method("offers_pickup") and owner_machine.offers_pickup(item):
		return true
	var offset: Vector3 = item.global_position - _drop_off.global_position
	offset.y = 0.0
	if _search_stashes and item.object_id.begins_with(YardStashes.OBJECT_PREFIX):
		return offset.length() <= STASH_SEARCH_RADIUS
	return offset.length() <= profile.work_radius


func _find_stash() -> YardStash:
	if not _search_stashes or stashes == null or stashes.table == null or _drop_off == null:
		return null
	var best: YardStash
	var best_distance: float = INF
	for definition: StashDefinition in stashes.table.stashes:
		if definition == null or stashes.get_charges(definition.id) <= 0:
			continue
		if not definition.required_tool.is_empty() and not _owns_tool(definition.required_tool):
			continue
		if _taken_by_colleague("stash:" + definition.id):
			continue
		if not definition.required_tool.is_empty() and definition.required_tool != _tool \
				and _taken_by_colleague("tool:" + definition.required_tool):
			continue
		var body: YardStash = stashes.get_body(definition.id)
		if body == null or not is_instance_valid(body):
			continue
		var point: Vector3 = body.get_interaction_point_near(global_position)
		var offset: Vector3 = point - _drop_off.global_position
		offset.y = 0.0
		if offset.length() > STASH_SEARCH_RADIUS:
			continue
		var distance: float = point.distance_to(global_position)
		if distance < best_distance:
			best = body
			best_distance = distance
	return best


## The nearest collection bin that takes everything he carries and lies
## closer than the counter; null = go to the counter.
func _find_bin() -> CollectionBin:
	if not bins_provider.is_valid() or _carrying.is_empty():
		return null
	var counter_distance: float = global_position.distance_to(_marker_position(counter_spot)) 		if counter_spot != null else INF
	var best: CollectionBin
	var best_distance: float = counter_distance
	for value: Variant in bins_provider.call():
		var bin: CollectionBin = value as CollectionBin
		if bin == null or bin.get_free_space() < _carrying.size():
			continue
		var all_fit: bool = true
		for item: ScrapItem in _carrying:
			all_fit = all_fit and bin.accepts(item)
		if not all_fit:
			continue
		var distance: float = global_position.distance_to(bin.global_position)
		if distance < best_distance:
			best = bin
			best_distance = distance
	return best


func _finish_dumping() -> void:
	if _bin_target != null and is_instance_valid(_bin_target):
		var items: Array = []
		for item: ScrapItem in _carrying:
			if is_instance_valid(item) and item.get_state() == ScrapItem.State.CARRIED:
				items.append(item)
		var count: int = _bin_target.deposit(items, profile.wage_per_item)
		if count > 0:
			var kept: Array[ScrapItem] = []
			for item: ScrapItem in _carrying:
				if is_instance_valid(item) and item.get_state() == ScrapItem.State.CARRIED:
					kept.append(item)
			_carrying = kept
			_stats["trips"] += 1
			_stats["items"] += count
			_update_cart_load()
	_bin_target = null
	_next_task()


## Walks to the nearest wreck he may strip. Returns whether he goes.
# --- Driver (docs/freight-truck.md) ----------------------------------------------

func _docks() -> Array:
	return docks_provider.call() if docks_provider.is_valid() else []


func is_driving() -> bool:
	return _driving


## The driver's own job: back on the road if his truck is out (after loading
## a save), otherwise load and go once a dock wants to leave. Hands must be
## free; whatever he carries goes where it belongs first.
func _go_drive() -> bool:
	for value: Variant in _docks():
		var dock: LoadingDock = value as LoadingDock
		if dock == null or not is_instance_valid(dock):
			continue
		if dock.is_truck_away() and (dock.driver == null or dock.driver == self):
			dock.driver = self
			_start_driving(dock)
			return true
	if not _carrying.is_empty() or _tool != "":
		return false
	for value: Variant in _docks():
		var dock: LoadingDock = value as LoadingDock
		if dock != null and is_instance_valid(dock) and dock.wants_departure():
			_dock_target = dock
			_arrive_distance = 0.3
			_path = _path_to(dock.get_driver_spot())
			_task = Task.TO_DOCK
			return true
	return false


## Whether the driver has a reason to stop resting: a truck that wants to
## leave or one that is out without him (after loading a save).
func _has_drive_job() -> bool:
	if profile == null or profile.focus != "freight" or _driving:
		return false
	for value: Variant in _docks():
		var dock: LoadingDock = value as LoadingDock
		if dock != null and is_instance_valid(dock) and (dock.wants_departure() or dock.is_truck_away() and dock.driver == null):
			return true
	return false


func _start_driving(dock: LoadingDock) -> void:
	_dock_target = dock
	_driving = true
	_task = Task.DRIVING
	_path.clear()
	velocity = Vector3.ZERO
	global_position = dock.get_driver_spot()
	reset_physics_interpolation()
	_apply_presence()


func _stop_driving() -> void:
	var dock: LoadingDock = _dock_target
	_driving = false
	if dock != null and is_instance_valid(dock):
		global_position = dock.get_driver_spot()
		if dock.driver == self:
			dock.driver = null
	elif wait_spot != null:
		global_position = wait_spot.global_position
	_dock_target = null
	reset_physics_interpolation()
	_apply_presence()
	_say("back")
	_next_task()


# --- Salvage trips (docs/region.md) -----------------------------------------------

## Can he be sent on a salvage trip right now?
func can_go_on_trip() -> bool:
	return _presence == Presence.HIRED and not _paused and not _driving and not is_on_trip()


func is_on_trip() -> bool:
	return _on_trip or not _trip_route.is_empty()


## Whether he is out in the region (not only on his way to the pickup).
func is_away_on_trip() -> bool:
	return _on_trip


## Plans a trip: he finishes what is in his hands and walks along `route`
## (the first point through the yard, then straight on) to the pickup.
func go_on_trip(route: Array[Vector3]) -> void:
	if route.is_empty():
		return
	_trip_route = route.duplicate()
	if _task in [Task.IDLE, Task.TO_REST]:
		_next_task()


## The trip is called off before he left.
func cancel_trip() -> void:
	if _on_trip or _trip_route.is_empty():
		return
	_trip_route.clear()
	if _task == Task.TO_VEHICLE:
		_next_task()


## In the pickup and off (also after loading a save with the trip under way).
func start_trip() -> void:
	_trip_route.clear()
	_on_trip = true
	_task = Task.DRIVING
	_path.clear()
	velocity = Vector3.ZERO
	if claims != null:
		claims.release_all(self, "item:")
		claims.release_all(self, "stash:")
		claims.release_all(self, "storage:")
		claims.release_all(self, "wreck:")
	_apply_presence()


## Back from the trip at `at`; work goes on.
func end_trip(at: Vector3) -> void:
	_trip_route.clear()
	if not _on_trip:
		return
	_on_trip = false
	global_position = at
	reset_physics_interpolation()
	_apply_presence()
	_next_task()


func _face_point(point: Vector3) -> void:
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length() > 0.05:
		_visual_root.rotation.y = atan2(flat.x, flat.z)


func _go_strip_wreck() -> bool:
	var bay: WreckBay = _find_wreck()
	if bay == null:
		return false
	_claim("wreck:" + str(bay.name))
	_bay_target = bay
	_arrive_distance = 0.35
	_path = _path_to(_wreck_spot(bay))
	_task = Task.TO_WRECK
	return true


## A wreck with parts left and room on its mat that no colleague works on.
func _find_wreck() -> WreckBay:
	if not _strip_wrecks or not bays_provider.is_valid():
		return null
	var best: WreckBay
	var best_distance: float = INF
	for value: Variant in bays_provider.call():
		var bay: WreckBay = value as WreckBay
		if bay == null or not _can_strip(bay) or _taken_by_colleague("wreck:" + str(bay.name)):
			continue
		var distance: float = _wreck_spot(bay).distance_to(global_position)
		if distance < best_distance:
			best = bay
			best_distance = distance
	return best


func _can_strip(bay: WreckBay) -> bool:
	return bay.is_installed() and bay.has_wreck() and not bay.get_parts_left().is_empty() 		and bay.get_free_mat_slots() > 0


## Where he stands to work: in front of the bay, by the parts mat.
func _wreck_spot(bay: WreckBay) -> Vector3:
	var front: Vector3 = bay.parts_mat.global_position if bay.parts_mat != null else bay.global_position
	return front + bay.global_basis.z * 0.9


func _finish_stripping() -> void:
	if _bay_target != null and is_instance_valid(_bay_target) and _can_strip(_bay_target):
		if _bay_target.take_part() != null:
			_stats["stripped"] = int(_stats.get("stripped", 0)) + 1
	_bay_target = null
	if claims != null:
		claims.release_all(self, "wreck:")
	_next_task()


func _finish_searching() -> void:
	if _stash_target != null and is_instance_valid(_stash_target) and _stash_target.definition != null \
			and stashes != null and stashes.get_charges(_stash_target.definition.id) > 0:
		var found: Array[ScrapItem] = stashes.search(_stash_target.definition.id,
			_stash_target.get_interaction_point_near(global_position))
		searched_stash.emit(_stash_target.definition.id, found)
	_next_task()


func _return_carried_items() -> void:
	var index: int = 0
	for item: ScrapItem in _carrying:
		if not is_instance_valid(item):
			continue
		var centre: Vector3 = _drop_off.global_position if _drop_off != null else global_position
		var angle: float = TAU * float(index) / 5.0 + 0.4
		item.drop_at(centre + Vector3(cos(angle), 0.0, sin(angle)) * 0.45 + Vector3(0, 0.13, 0), angle)
		index += 1
	_carrying.clear()


# --- Movement -------------------------------------------------------------------

func _follow_path(delta: float) -> Vector3:
	if _path.is_empty():
		return Vector3.ZERO
	var to_point: Vector3 = _path[0] - global_position
	to_point.y = 0.0
	var tolerance: float = _arrive_distance if _path.size() == 1 else 0.35
	if to_point.length() <= tolerance:
		_path.remove_at(0)
		_stuck_timer = 0.0
		_blocked = false
		return Vector3.ZERO
	var moved: Vector3 = global_position - _last_position
	moved.y = 0.0
	_last_position = global_position
	if moved.length() < move_speed * delta * 0.25:
		_stuck_timer += delta
	else:
		_stuck_timer = maxf(0.0, _stuck_timer - delta * 2.0)
	_blocked = _stuck_timer >= BLOCKED_AFTER
	if _stuck_timer >= SQUEEZE_AFTER:
		# Never stuck for good: squeeze past to the next waypoint.
		_squeezes += 1
		global_position = Vector3(_path[0].x, global_position.y, _path[0].z)
		reset_physics_interpolation()
		_stuck_timer = 0.0
		_blocked = false
		_path.remove_at(0)
		return Vector3.ZERO
	var speed: float = move_speed * (ground_factor.call(global_position) if ground_factor.is_valid() else 1.0)
	return to_point.normalized() * minf(speed, to_point.length() * 4.0 + 0.6)


## Waypoint graph: the main route (drop-off -> counter) as a chain, the
## station route as a branch joined at the nearest main waypoint.
func _build_graph() -> void:
	_nodes.clear()
	_edges.clear()
	var main: Array[Vector3] = _marker_points(route_root)
	main.append(_marker_position(counter_spot))
	_add_chain(main, -1)
	if station_route_root != null and station_spot != null:
		var branch: Array[Vector3] = _marker_points(station_route_root)
		branch.append(station_spot.global_position)
		var join: int = _nearest_node(branch[0], 0, main.size())
		_add_chain(branch, join)
	if cart_route_root != null and cart_spot != null:
		var cart_branch: Array[Vector3] = _marker_points(cart_route_root)
		cart_branch.append(cart_spot.global_position)
		_add_chain(cart_branch, _nearest_node(cart_branch[0], 0, main.size()))
	if crowbar_spot != null:
		var rack: Array[Vector3] = [crowbar_spot.global_position]
		_add_chain(rack, _nearest_node(rack[0]))


func _add_chain(points: Array[Vector3], join: int) -> void:
	var previous: int = join
	for point: Vector3 in points:
		_nodes.append(point)
		_edges.append([])
		var index: int = _nodes.size() - 1
		if previous >= 0:
			_edges[index].append(previous)
			_edges[previous].append(index)
		previous = index


func _marker_points(root: Node3D) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if root != null:
		for child: Node in root.get_children():
			if child is Marker3D:
				points.append((child as Marker3D).global_position)
	return points


func _nearest_node(point: Vector3, from: int = 0, to: int = -1) -> int:
	var best: int = from
	var best_distance: float = INF
	for index: int in range(from, _nodes.size() if to < 0 else to):
		var distance: float = _nodes[index].distance_to(point)
		if distance < best_distance:
			best = index
			best_distance = distance
	return best


## Waypoints from the node nearest to him to the node nearest to the target,
## then the target itself. Short hops skip the graph.
func _path_to(target: Vector3) -> Array[Vector3]:
	if navigation != null and navigation.is_ready():
		var found: Array[Vector3] = navigation.find_path(global_position, target)
		if not found.is_empty():
			return found
	if _nodes.is_empty():
		_build_graph()
	var path: Array[Vector3] = []
	if _nodes.is_empty() or global_position.distance_to(target) < 2.5:
		path.append(target)
		return path
	var start: int = _nearest_node(global_position)
	var goal: int = _nearest_node(target)
	var parents: Dictionary = {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		if current == goal:
			break
		for next: int in _edges[current]:
			if not parents.has(next):
				parents[next] = current
				queue.append(next)
	var chain: Array[Vector3] = []
	var node: int = goal
	while node != -1 and parents.has(node):
		chain.push_front(_nodes[node])
		node = parents[node]
	path.append_array(chain)
	path.append(target)
	return path


func _marker_position(marker: Node3D) -> Vector3:
	return marker.global_position if marker != null else global_position


func _face(delta: float, horizontal: Vector3) -> void:
	var target_yaw: float = _visual_root.rotation.y
	if horizontal.length() > 0.3:
		target_yaw = atan2(horizontal.x, horizontal.z)
	elif _task in [Task.PICKING, Task.PRYING] and is_instance_valid(_target):
		var to_target: Vector3 = _target.global_position - global_position
		target_yaw = atan2(to_target.x, to_target.z)
	elif _task == Task.SELLING and counter_spot != null:
		target_yaw = counter_spot.global_rotation.y
	elif _task == Task.DISMANTLING and station_spot != null:
		target_yaw = station_spot.global_rotation.y
	else:
		return
	_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_yaw, 1.0 - exp(-9.0 * delta))


func _face_marker(marker: Node3D) -> void:
	if marker != null:
		_visual_root.rotation.y = marker.global_rotation.y


# --- State helpers --------------------------------------------------------------

func _set_presence(presence: Presence) -> void:
	_presence = presence
	_apply_presence()
	presence_changed.emit(_presence)


func _apply_presence() -> void:
	visible = _presence != Presence.ABSENT and not _driving and not _on_trip
	var talk: CollisionObject3D = get_node_or_null("Talk") as CollisionObject3D
	if talk != null:
		talk.collision_layer = 0 if _presence == Presence.ABSENT or _driving or _on_trip else 4
		(talk as Interactable).interaction_state_changed.emit(talk)
	_update_status()
	_refresh_label()


func _update_status() -> void:
	var status: String = get_status()
	if status != _status:
		_status = status
		_refresh_label()
		status_changed.emit(status)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_label()


func _tool_name_key(tool: String) -> String:
	if tool == TOOL_CART:
		return "upgrade.upgrade_handcart.name"
	return UpgradeProgress.tool_name_key(tool)


func _get_activity_description() -> String:
	if _paused:
		return tr("ui.staff.status.paused")
	if _blocked:
		return tr("ui.staff.status.blocked")
	if not _missing_tool.is_empty():
		return tr("ui.staff.missing_tool").format({"tool": tr(_tool_name_key(_missing_tool))})
	match _task:
		Task.IDLE:
			return tr("ui.staff.activity.waiting")
		Task.TO_REST:
			return tr("ui.staff.activity.to_rest")
		Task.TO_ITEM:
			if _target != null and is_instance_valid(_target) and _target is SalvageableScrap:
				return tr("ui.staff.activity.to_salvage")
			return tr("ui.staff.activity.to_item")
		Task.PICKING:
			return tr("ui.staff.activity.picking")
		Task.PRYING:
			return tr("ui.staff.activity.prying")
		Task.HOISTING:
			return tr("ui.staff.activity.hoisting")
		Task.TO_COUNTER:
			return tr("ui.staff.activity.to_counter")
		Task.SELLING:
			return tr("ui.staff.activity.selling")
		Task.TO_STATION:
			return tr("ui.staff.activity.to_station")
		Task.DISMANTLING:
			return tr("ui.staff.activity.dismantling")
		Task.TO_TOOL:
			return tr("ui.staff.activity.to_tool")
		Task.TO_TOOL_RETURN:
			return tr("ui.staff.activity.to_tool_return")
		Task.TO_MACHINE:
			return tr("ui.staff.activity.to_machine")
		Task.FEEDING:
			return tr("ui.staff.activity.feeding")
		Task.TO_STASH:
			return tr("ui.staff.activity.to_stash")
		Task.SEARCHING:
			return tr("ui.staff.activity.searching")
		Task.TO_STORAGE:
			return tr("ui.staff.activity.to_storage_take" if _storage_take else "ui.staff.activity.to_storage")
		Task.STORING:
			return tr("ui.staff.activity.storing")
		Task.TAKING:
			return tr("ui.staff.activity.taking")
		Task.TO_WRECK:
			return tr("ui.staff.activity.to_wreck")
		Task.STRIPPING:
			return tr("ui.staff.activity.stripping")
		Task.TO_BIN:
			return tr("ui.staff.activity.to_bin")
		Task.DUMPING:
			return tr("ui.staff.activity.dumping")
		Task.TO_DOCK:
			return tr("ui.staff.activity.to_dock")
		Task.LOADING:
			return tr("ui.staff.activity.loading")
		Task.DRIVING:
			return tr("ui.staff.activity.on_trip" if _on_trip else "ui.staff.activity.driving")
		Task.TO_VEHICLE:
			return tr("ui.staff.activity.to_vehicle")
		_:
			return tr("ui.staff.status." + _status)


## Small status sign above his head (presentation only).
func _refresh_label() -> void:
	var label: Label3D = get_node_or_null("StatusLabel") as Label3D
	if label == null:
		return
	var name_str: String = get_display_name()
	match _presence:
		Presence.AVAILABLE:
			label.text = "%s\n%s" % [name_str, tr("ui.staff.label_available")]
			label.modulate = Color(0.949, 0.902, 0.812)
		Presence.HIRED:
			label.text = "%s\n%s" % [name_str, _get_activity_description()]
			label.modulate = STATUS_COLORS.get(_status, Color.WHITE)
		_:
			label.text = ""


func _say(event: String) -> void:
	if profile == null or profile.line_prefix.is_empty():
		return
	var count: int = int(LINE_COUNTS.get(event, DRIVER_LINE_COUNTS.get(event, 0) if profile.focus == "freight" else 0))
	if count <= 0:
		return
	remark.emit("%s.%s.%d" % [profile.line_prefix, event, _rng.randi_range(1, count)])
