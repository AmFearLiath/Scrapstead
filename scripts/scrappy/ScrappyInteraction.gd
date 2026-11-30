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
	return "ui.action.scrappy_wait" if _scrappy != null and _scrappy.is_following() else "ui.action.scrappy_follow"


func get_prompt_detail(_context: InteractionContext) -> String:
	if _has_topic():
		return tr("scrappy.contact_detail")
	return tr("scrappy.prompt_detail")


## R at Scrappy: what he remembers (docs/scrappy-memory.md).
func get_inspection(_context: InteractionContext) -> Dictionary:
	var body: String = tr(description_key)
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
	var following: bool = _scrappy.toggle_follow()
	follow_toggled.emit(following)
	interaction_state_changed.emit(self)
	return make_result(true)


func get_selection_priority() -> int:
	return -1
