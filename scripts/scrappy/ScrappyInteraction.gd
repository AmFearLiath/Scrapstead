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


func get_action_key() -> String:
	if _has_topic():
		return "ui.action.scrappy_listen"
	# Talking cycles his mode: follow -> work -> free time (docs/scrappy-work.md).
	match str(_scrappy.get("mode")) if _scrappy != null else "":
		"follow":
			return "ui.action.scrappy_to_work"
		"work":
			return "ui.action.scrappy_free_time"
	return "ui.action.scrappy_follow"


func get_prompt_detail(_context: InteractionContext) -> String:
	if _has_topic():
		return tr("scrappy.contact_detail")
	return tr("scrappy.mode_detail").format({"mode": tr("scrappy.mode." + str(_scrappy.get("mode")))})


## R at Scrappy: what he remembers (docs/scrappy-memory.md).
func get_inspection(_context: InteractionContext) -> Dictionary:
	var body: String = tr(description_key)
	var jobs: ScrappyJobs = _scrappy.get("jobs") as ScrappyJobs if _scrappy != null else null
	if jobs != null and not jobs.experience.is_empty():
		var titles: PackedStringArray = []
		for kind: String in ScrappyJobs.JOB_KINDS:
			if int(jobs.experience.get(kind, 0)) > 0:
				titles.append(jobs.get_title(kind))
		body += "

" + tr("scrappy.titles").format({"titles": ", ".join(titles)})
	var memory: ScrappyMemory = _scrappy.get("memory") as ScrappyMemory if _scrappy != null else null
	if memory != null:
		var journal: Array = memory.get_journal()
		if not journal.is_empty():
			body += "\n\n" + tr("scrappy.journal.title")
			for line: Dictionary in journal:
				body += "\n• " + tr(str(line["key"])).format(line["args"])
	return {"title": tr(name_key), "body": body}


func interact(_context: InteractionContext) -> Dictionary:
	if _has_topic():
		_director.listen()
		interaction_state_changed.emit(self)
		return make_result(true)
	_scrappy.cycle_mode()
	follow_toggled.emit(_scrappy.is_following())
	interaction_state_changed.emit(self)
	return make_result(true)


func get_selection_priority() -> int:
	return -1
