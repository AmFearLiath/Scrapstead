class_name ScrappyJobs
extends RefCounted
## Scrappy at work (docs/scrappy-work.md). In work mode he looks for a small job
## every second or so; each job is an activity for ScrappyController
## ({"kind": "job_<x>", "position", "look", "seconds", ...}) and takes effect
## when he has done it (finish()). What he can do depends on his parts - the
## player changes what he can do, never who he is:
##   job_warden  machine with a full tray or a stuck belt: he goes there and
##               points it out; with cargo room he takes the finished pieces.
##   job_deliver pieces in his cargo go to a machine that takes them, a bale
##               pallet, the collection skip or a storage.
##   job_strip   spanner arm or toolbox: one part off a wreck (slower than Ole).
##   job_collect cargo body: picks up a small loose piece lying in the yard.
##   job_help    he holds parts for a colleague at work (they work faster).
## Protection rules as everywhere: never from the drop-off pallet, never what a
## worker is going for, never order pieces in the player's basket.

const JOB_KINDS: PackedStringArray = ["warden", "deliver", "strip", "collect", "help"]
## Experience per kind for the titles: apprentice, journeyman, master.
const RANKS: Array[int] = [0, 10, 40, 120]
const RANK_KEYS: PackedStringArray = ["scrappy.rank.0", "scrappy.rank.1", "scrappy.rank.2", "scrappy.rank.3"]
const REACH := 18.0
## Seconds between two reports of the same machine.
const WARDEN_COOLDOWN := 60.0

## The yard scene (OldYardTestController).
var scene: Node
## Kind -> jobs done (saved in ScrappyLife).
var experience: Dictionary = {}
var _reported: Dictionary = {}
var _time: float = 0.0
var _paid: int = 0


func _init(yard: Node = null) -> void:
	scene = yard


func tick(delta: float) -> void:
	_time += delta


func get_rank(kind: String) -> int:
	var done: int = int(experience.get(kind, 0))
	var rank: int = 0
	for index: int in RANKS.size():
		if done >= RANKS[index]:
			rank = index
	return rank


## "Master stripper" etc. for the inspection text.
func get_title(kind: String) -> String:
	return TranslationServer.translate("scrappy.title").format({
		"rank": TranslationServer.translate(RANK_KEYS[get_rank(kind)]),
		"job": TranslationServer.translate("scrappy.job." + kind)})


## Experience makes him quicker: -10 % per rank.
func speed(kind: String) -> float:
	return 1.0 - 0.1 * float(get_rank(kind))


# --- Choosing ------------------------------------------------------------------------

func next_job(scrappy: Node3D) -> Dictionary:
	if scene == null or scene.placed == null:
		return {}
	var job: Dictionary = _warden_job(scrappy)
	if job.is_empty():
		job = _deliver_job(scrappy)
	if job.is_empty():
		job = _strip_job(scrappy)
	if job.is_empty():
		job = _collect_job(scrappy)
	if job.is_empty():
		job = _help_job(scrappy)
	return job


func _cargo_room(scrappy: Node3D) -> int:
	var cargo: ScrappyCargo = scrappy.cargo
	return cargo.capacity - cargo.get_stored_ids().size() if cargo != null else 0


func _warden_job(scrappy: Node3D) -> Dictionary:
	for entry: Dictionary in scene.placed.get_entries():
		var machine: Node3D = entry["node"]
		if not machine.has_method("get_status") or not machine.has_method("get_output_items"):
			continue
		if machine.global_position.distance_to(scrappy.global_position) > REACH * 1.5:
			continue
		var status: String = str(machine.get_status())
		if status != "tray_full" and status != "bin_full":
			continue
		var key: String = str(machine.name)
		if _time < float(_reported.get(key, -INF)) + WARDEN_COOLDOWN:
			continue
		_reported[key] = _time
		return {"kind": "job_warden", "id": key, "position": _near(machine.global_position, scrappy),
			"look": machine.global_position, "seconds": 3.0, "target": null, "machine": machine}
	return {}


func _deliver_job(scrappy: Node3D) -> Dictionary:
	var cargo: ScrappyCargo = scrappy.cargo
	if cargo == null or cargo.get_stored_ids().is_empty():
		return {}
	var item: ScrapItem = scene._objects.get(cargo.get_stored_ids()[0]) as ScrapItem
	if item == null:
		return {}
	var destination: Node3D = _destination_for(item, scrappy)
	if destination == null:
		return {}
	return {"kind": "job_deliver", "id": str(destination.name), "position": _near(_in_point(destination), scrappy),
		"look": _in_point(destination), "seconds": 1.2 * speed("deliver"), "destination": destination}


func _strip_job(scrappy: Node3D) -> Dictionary:
	if scrappy.build == null or not scrappy.build.has_assist():
		return {}
	for node: Node3D in scene.placed.get_nodes_of("wreck_bay"):
		var bay: WreckBay = node as WreckBay
		if bay == null or not bay.has_wreck() or bay.get_parts_left().is_empty() or bay.get_free_mat_slots() <= 0:
			continue
		if scene._work_claims != null and scene._work_claims.holder("wreck:" + str(bay.name)) != null:
			continue
		var spot: Vector3 = bay.parts_mat.global_position + bay.global_basis.z * 0.9
		return {"kind": "job_strip", "id": str(bay.name), "position": spot, "look": bay.global_position,
			"seconds": bay.table.part_seconds * 1.5 * speed("strip"), "bay": bay}
	return {}


func _collect_job(scrappy: Node3D) -> Dictionary:
	if _cargo_room(scrappy) <= 0:
		return {}
	var best: ScrapItem
	var best_distance: float = REACH
	for target: Interactable in scene._objects.values():
		var item: ScrapItem = target as ScrapItem
		if not _collectable(item):
			continue
		var distance: float = item.global_position.distance_to(scrappy.global_position)
		if distance < best_distance:
			best = item
			best_distance = distance
	if best == null:
		return {}
	return {"kind": "job_collect", "id": best.object_id, "position": best.global_position, "look": best.global_position,
		"seconds": 0.8 * speed("collect"), "item": best}


func _help_job(scrappy: Node3D) -> Dictionary:
	for member: YardWorker in scene.get_staff():
		if not member.is_hired() or member.get_status() != YardWorker.STATUS_WORKING:
			continue
		if member.global_position.distance_to(scrappy.global_position) > REACH:
			continue
		return {"kind": "job_help", "id": str(member.profile.id), "position": member.global_position,
			"look": member.global_position, "seconds": 8.0, "target": member}
	return {}


## Small loose pieces he may pick up (same protection rules as the magnet arm).
func _collectable(item: ScrapItem) -> bool:
	if item == null or not is_instance_valid(item) or item.get_state() != ScrapItem.State.IN_WORLD:
		return false
	if item.definition == null or item.definition.carry_size > 1 or item is SalvageableScrap:
		return false
	if item.definition.category in ["collectible", "sealed", "document"]:
		return false
	var owner_node: Node = item.get_parent()
	if owner_node != null and (owner_node.has_method("holds_output") or owner_node.has_method("offers_pickup")):
		return false
	if scene.deliveries != null and item.global_position.distance_to(scene.deliveries.global_position) < 2.5:
		return false
	return scene._work_claims == null or scene._work_claims.holder("item:" + item.object_id) == null


## Where a piece from his cargo goes: a machine that takes it now, else a bale
## pallet (bales), the collection skip, a storage with room.
func _destination_for(item: ScrapItem, scrappy: Node3D) -> Node3D:
	var best: Node3D
	var best_distance: float = INF
	for entry: Dictionary in scene.placed.get_entries():
		var node: Node3D = entry["node"]
		var ok: bool = false
		if node is CollectionBin:
			ok = (node as CollectionBin).accepts(item) and (node as CollectionBin).get_free_space() > 0
		elif node.has_method("can_accept") and node.has_method("accept_item"):
			ok = bool(node.can_accept(item.get_item_id()))
			if ok and node is SortingMachine and item.object_id.begins_with(SortingMachine.OBJECT_PREFIX):
				ok = false
		else:
			for storage: Node in node.find_children("*", "PlacedStorage", true, false):
				if storage is ScrappyCargo:
					continue
				ok = ok or (storage as PlacedStorage).get_free_space() > 0
		if not ok:
			continue
		var distance: float = node.global_position.distance_to(scrappy.global_position)
		# Machines first: processing pays more than storing.
		if node.has_method("accept_item") and not node is BalePallet:
			distance -= 100.0
		if distance < best_distance:
			best = node
			best_distance = distance
	return best


func _in_point(node: Node3D) -> Vector3:
	if node.has_method("get_port_position"):
		return node.get_port_position("in")
	return node.global_position


func _near(at: Vector3, scrappy: Node3D) -> Vector3:
	var away: Vector3 = scrappy.global_position - at
	away.y = 0.0
	return at + (away.normalized() if away.length() > 0.1 else Vector3.BACK) * 1.2


# --- Doing -------------------------------------------------------------------------

## The job is done: its effect. Returns a short result for the scene
## ({"kind", "count"}); counts experience.
func finish(scrappy: Node3D, job: Dictionary) -> Dictionary:
	var kind: String = str(job.get("kind", "")).trim_prefix("job_")
	var count: int = 0
	match kind:
		"warden":
			var machine: Node3D = job.get("machine")
			if machine != null and is_instance_valid(machine) and _cargo_room(scrappy) > 0:
				var outputs: Array = machine.get_output_items()
				count = scrappy.cargo.store_items(outputs.slice(0, _cargo_room(scrappy))).size()
		"deliver":
			count = _deliver(scrappy, job.get("destination"))
		"strip":
			var bay: WreckBay = job.get("bay")
			if bay != null and is_instance_valid(bay) and bay.take_part() != null:
				count = 1
		"collect":
			var item: ScrapItem = job.get("item")
			if _collectable(item) and _cargo_room(scrappy) > 0:
				count = scrappy.cargo.store_items([item]).size()
		"help":
			count = 1
	if count > 0 or kind == "warden":
		experience[kind] = int(experience.get(kind, 0)) + 1
		# Every fourth job earns him a bottle cap (his own money, Etappe 2).
		_paid += 1
		if _paid % 4 == 0 and scrappy.get("life") != null:
			scrappy.life.add_caps(1)
	return {"kind": kind, "count": count}


func _deliver(scrappy: Node3D, destination: Node3D) -> int:
	if destination == null or not is_instance_valid(destination):
		return 0
	var cargo: ScrappyCargo = scrappy.cargo
	var moved: int = 0
	for object_id: String in cargo.get_stored_ids().duplicate():
		var item: ScrapItem = scene._objects.get(object_id) as ScrapItem
		if item == null:
			continue
		var taken: Array[ScrapItem] = cargo.take_items(func(item_id: String) -> bool: return item_id == item.get_item_id(), 1)
		if taken.is_empty():
			continue
		var piece: ScrapItem = taken[0]
		var accepted: bool = false
		if destination is CollectionBin:
			accepted = (destination as CollectionBin).deposit([piece]) > 0
		elif destination.has_method("accept_item"):
			accepted = bool(destination.accept_item(piece))
		else:
			for storage: Node in destination.find_children("*", "PlacedStorage", true, false):
				if not accepted and not storage is ScrappyCargo:
					accepted = not (storage as PlacedStorage).store_items([piece]).is_empty()
		if accepted:
			moved += 1
		else:
			cargo.store_items([piece])
			break
	return moved


## Is he holding parts for this worker right now? (work time factor)
static func helps(scrappy: Node3D, member: Node3D) -> bool:
	if scrappy == null or not scrappy.has_method("get_activity"):
		return false
	var activity: Dictionary = scrappy.get_activity()
	return str(activity.get("kind", "")) == "job_help" and activity.get("target") == member \
		and scrappy.global_position.distance_to(member.global_position) < 2.5


func get_save_state() -> Dictionary:
	return {"experience": experience.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	experience = {}
	var saved: Variant = state.get("experience", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for kind: Variant in saved:
			if JOB_KINDS.has(str(kind)):
				experience[str(kind)] = maxi(int(saved[kind]), 0)
