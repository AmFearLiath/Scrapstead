class_name ScrappyInteraction
extends Interactable
## Talking to Scrappy (P2): toggles between "come along" and "wait here".
## Only offered when the player actually faces him, so he does not steal the
## prompt while trailing behind.

signal follow_toggled(following: bool)

var _scrappy: Node3D
var _player: Node3D
## Who tells his topics (StoryDirector, docs/scrappy-memory.md); optional.
var _director: Node
## Object ID -> ScrapItem of the scene (gifts, docs/scrappy-work.md); set by the scene.
var objects: Dictionary = {}
## item id -> bool: whether a collectible may be offered as a present (rare finds
## the cabinet still misses are kept, docs/curiosities.md); set by the scene.
var gift_filter: Callable
var _context: InteractionContext


func bind(scrappy: Node3D, player: Node3D, director: Node = null) -> void:
	_scrappy = scrappy
	_player = player
	_director = director


func _has_topic() -> bool:
	return _director != null and _director.has_method("get_pending_topic") \
		and not (_director.get_pending_topic() as Dictionary).is_empty()


func is_interaction_available() -> bool:
	if _scrappy == null or not _scrappy.is_active() or _player == null:
		return false
	var to_scrappy: Vector3 = _scrappy.global_position - _player.global_position
	to_scrappy.y = 0.0
	return to_scrappy.length() > 0.01 and _player.get_facing_direction().dot(to_scrappy.normalized()) > 0.5


## A find in the basket he would love as a present (collectibles).
func _gift(context: InteractionContext) -> ScrapItem:
	if context == null or context.inventory == null:
		return null
	for entry: Dictionary in context.inventory.get_entries():
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item != null and item.definition != null and item.definition.category == "collectible" 				and (not gift_filter.is_valid() or bool(gift_filter.call(item.get_item_id()))):
			return item
	return null


func get_action_key() -> String:
	if _has_topic():
		return "ui.action.scrappy_listen"
	if _gift(_context) != null:
		return "ui.action.scrappy_gift"
	# Talking cycles his mode: follow -> work -> free time (docs/scrappy-work.md).
	match str(_scrappy.get("mode")) if _scrappy != null else "":
		"follow":
			return "ui.action.scrappy_to_work"
		"work":
			return "ui.action.scrappy_free_time"
	return "ui.action.scrappy_follow"


func get_prompt_detail(context: InteractionContext) -> String:
	_context = context
	if _has_topic():
		return tr("scrappy.contact_detail")
	var gift: ScrapItem = _gift(context)
	if gift != null:
		return tr("scrappy.gift_detail").format({"item": gift.get_display_name()})
	return tr("scrappy.mode_detail").format({"mode": tr("scrappy.mode." + str(_scrappy.get("mode")))})


## R at Scrappy: what he remembers (docs/scrappy-memory.md).
func get_inspection(_context: InteractionContext) -> Dictionary:
	var body: String = tr(description_key)
	var life: ScrappyLife = _scrappy.get("life") as ScrappyLife if _scrappy != null else null
	if life != null:
		if life.next_corner_cost() > 0:
			body += "\n\n" + tr("scrappy.corner_status").format({"built": life.corner_stage, "caps": life.caps,
				"next": tr("scrappy.corner." + ScrappyLife.CORNER_KEYS[life.corner_stage]), "cost": life.next_corner_cost()})
		else:
			body += "\n\n" + tr("scrappy.corner_done").format({"caps": life.caps})
	var days: ScrappyDays = _scrappy.get("days") as ScrappyDays if _scrappy != null else null
	if days != null:
		if days.get_project_id().is_empty():
			body += "\n" + tr("scrappy.projects_done")
		else:
			body += "\n" + tr("scrappy.project_status").format({"project": tr("scrappy.project." + days.get_project_id()),
				"phase": days.phase, "phases": days.get_phase_count()})
	var jobs: ScrappyJobs = _scrappy.get("jobs") as ScrappyJobs if _scrappy != null else null
	if jobs != null and not jobs.experience.is_empty():
		var titles: PackedStringArray = []
		for kind: String in ScrappyJobs.JOB_KINDS:
			if int(jobs.experience.get(kind, 0)) > 0:
				titles.append(jobs.get_title(kind))
		body += "\n\n" + tr("scrappy.titles").format({"titles": ", ".join(titles)})
	var memory: ScrappyMemory = _scrappy.get("memory") as ScrappyMemory if _scrappy != null else null
	if memory != null:
		var journal: Array = memory.get_journal()
		if not journal.is_empty():
			body += "\n\n" + tr("scrappy.journal.title")
			for line: Dictionary in journal:
				body += "\n• " + tr(str(line["key"])).format(line["args"])
	return {"title": tr(name_key), "body": body}


func interact(context: InteractionContext) -> Dictionary:
	_context = context
	if _scrappy.get("days") != null:
		_scrappy.days.notice()
	if _has_topic():
		_director.listen()
		interaction_state_changed.emit(self)
		return make_result(true)
	var gift: ScrapItem = _gift(context)
	if gift != null and _scrappy.get("life") != null:
		context.inventory.remove(gift.object_id)
		var item_id: String = gift.get_item_id()
		gift.set_state(ScrapItem.State.SOLD)
		_scrappy.life.add_gift(item_id)
		_scrappy.life.add_caps(2)
		interaction_state_changed.emit(self)
		return make_result(true, "scrappy.gift_thanks", {"item": tr("item.%s.name" % item_id)})
	_scrappy.cycle_mode()
	follow_toggled.emit(_scrappy.is_following())
	interaction_state_changed.emit(self)
	return make_result(true)


func get_selection_priority() -> int:
	return -1
