class_name StoryDirector
extends Node
## Scene-local story coordinator for P2 (docs/p2-arrival-and-scrappy.md).
##
## Derives the suggestion notes from story flags, decides when Scrappy says
## something (rules in ScrappyLines: chance, cooldown, once, global quiet gap)
## and plays the wake-up sequence. Owns no gameplay rules: it only reacts to
## events the scene reports and never changes inventory, wallet or objects.

## He has (true) or no longer has (false) something to tell (docs/scrappy-memory.md).
signal contact_changed(waiting: bool)
## A line started (localization key). Diagnostics and tests.
signal line_spoken(line_key: String)
## An entry of Walt's list was just completed (not emitted when loading).
signal task_completed(entry: Dictionary, all_done: bool)

const FLAG_LETTER_READ := "letter_read"
const FLAG_FIRST_PICKUP := "first_pickup"
const FLAG_FIRST_SALE := "first_sale"
const FLAG_FIRST_PURCHASE := "first_purchase"
const FLAG_FOUND_HEAD := "found_head"
const FLAG_FOUND_CORE := "found_core"
const FLAG_RESTORED := "scrappy_restored"
const FLAG_FIRST_HIRE := "first_hire"
const FLAG_FIRST_LINK := "first_link"
const FLAG_FIRST_BALE := "first_bale"
const ENTRANCE_WARE := "yard_entrance"
const MAGNET_WARE := "machine_magnet_collector"
const MAX_NOTES := 2
const MAX_QUEUE := 4

@export var lines: ScrappyLines
## Walt's list: the short main task sequence (P4).
@export var task_list: TaskList
## Random seed; fixed so tests and recordings behave reproducibly.
@export var seed_value: int = 7

var _story: StoryState
var _scrappy: Node3D
var _animator: Node
var _bubble: Control
var _notes: Control
var _sound_fx: Node
var _upgrades: UpgradeProgress
var _player: Node3D
var _deliveries: ScrapDeliveries
var _worker: YardWorker
var _magnet: MagnetCollector
var _placed: PlacedObjects
var _rng := RandomNumberGenerator.new()
var _time: float = 0.0
var _quiet_until: float = 0.0
var _cooldown_until: Dictionary = {}
var _last_variant: Dictionary = {}
## Line keys, or {"key", "args"} for lines with numbers in them.
var _queue: Array = []
var _speaking: bool = false
var _idle_timer: float = 0.0
var _memory_check: float = 0.0
var _last_line: String = ""
var _note_refresh_timer: float = 0.0
## Task IDs known to be done; null until the first check (no announcements then).
var _done_tasks: Variant = null
## Callable(name: String) -> Vector3 or null: where a Walt memory place is now
## (fixtures can be moved in build mode).
var anchor_provider: Callable
## Extra localized note lines (Scrappy's wishes, docs/scrappy-work.md): () -> PackedStringArray.
var extra_notes_provider: Callable


func setup(story: StoryState, scrappy: Node3D, bubble: Control, notes: Control, sound_fx: Node,
		upgrades: UpgradeProgress, player: Node3D) -> void:
	_rng.seed = seed_value
	_story = story
	_scrappy = scrappy
	_animator = scrappy.get_node_or_null("Animator") if scrappy != null else null
	_bubble = bubble
	_notes = notes
	_sound_fx = sound_fx
	_upgrades = upgrades
	_player = player
	if _bubble != null:
		_bubble.finished.connect(_on_line_finished)
	_story.changed.connect(refresh_notes)
	if _upgrades != null:
		_upgrades.upgrade_purchased.connect(func(_definition: UpgradeDefinition) -> void: refresh_notes())
	refresh_notes()


## Optional: the drop-off spot, so the notes can point at waiting deliveries.
func bind_deliveries(deliveries: ScrapDeliveries) -> void:
	_deliveries = deliveries
	refresh_notes()


## Optional: the yard helper, so the notes can point at him (P3a).
func bind_worker(worker: YardWorker) -> void:
	_worker = worker
	if _worker != null:
		_worker.presence_changed.connect(func(_presence: YardWorker.Presence) -> void: refresh_notes())
		_worker.status_changed.connect(func(_status: String) -> void: refresh_notes())
	refresh_notes()


## Optional: the magnetic collector, so a full crate shows up in the notes.
func bind_magnet(magnet: MagnetCollector) -> void:
	_magnet = magnet
	if _magnet != null and not _magnet.status_changed.is_connected(_on_magnet_status):
		_magnet.status_changed.connect(_on_magnet_status)
	refresh_notes()


func _on_magnet_status(_status: String) -> void:
	refresh_notes()


## Optional: placed objects, for Walt's list ("placed:<id>" entries).
func bind_placed(placed: PlacedObjects) -> void:
	_placed = placed
	if _placed != null:
		_placed.changed.connect(refresh_notes)
		if _placed.links != null:
			_placed.links.changed.connect(refresh_notes)
			_placed.links.piece_sent.connect(func(_id: int, _item: String) -> void: refresh_notes())
			_placed.links.link_blocked.connect(func(_id: int, _blocked: bool) -> void: refresh_notes())
	refresh_notes()


func _magnet_full() -> bool:
	return _magnet != null and is_instance_valid(_magnet) and _magnet.get_status() == MagnetCollector.STATUS_BIN_FULL


## Most recently started line key (tests, diagnostics).
func get_last_line() -> String:
	return _last_line


func is_speaking() -> bool:
	return _speaking


# --- Notes --------------------------------------------------------------------

## Current suggestion keys (at most two): story first, then the business.
func compute_note_keys() -> PackedStringArray:
	var keys: PackedStringArray = []
	if _story == null:
		return keys
	var restored: bool = _story.has_flag(FLAG_RESTORED)
	if not restored:
		var head: bool = _story.has_key_item(StoryState.KEY_SCRAPPY_HEAD)
		var core: bool = _story.has_key_item(StoryState.KEY_SCRAPPY_CORE)
		if head and core:
			keys.append("note.repair_scrappy")
		elif head:
			keys.append("note.need_core")
		elif core:
			keys.append("note.core_where")
		elif _story.has_flag(FLAG_FIRST_SALE):
			keys.append("note.heap_beep")
	if not _story.has_flag(FLAG_FIRST_PICKUP):
		keys.append("note.look_around")
	elif not _story.has_flag(FLAG_FIRST_SALE):
		keys.append("note.sell")
	elif not _story.has_flag(FLAG_FIRST_PURCHASE):
		keys.append("note.catalog")
	if _magnet_full():
		keys.append("note.magnet_full")
	if restored and _upgrades != null and not _upgrades.is_owned(ENTRANCE_WARE):
		keys.append("note.entrance")
	var staff_on_it: bool = _worker != null and _worker.is_hired() and not _worker.is_paused()
	if _worker != null and _worker.get_presence() == YardWorker.Presence.AVAILABLE \
			and not _story.has_flag(FLAG_FIRST_HIRE):
		keys.append("note.staff_available")
	if _worker != null and not _worker.get_missing_tool().is_empty():
		keys.append("note.staff_needs_" + _worker.get_missing_tool())
	if _deliveries != null and _deliveries.get_waiting_count() > 0 and not staff_on_it:
		keys.append("note.delivery_waiting")
	var machine_note: String = _compute_machine_note()
	if not machine_note.is_empty():
		keys.append(machine_note)
	while keys.size() > MAX_NOTES:
		keys.remove_at(keys.size() - 1)
	return keys


## Returns at most one machine/conveyor hint for the pinned note (F8).
func _compute_machine_note() -> String:
	if _placed == null:
		return ""
	# 1. Conveyor belt blocked (output item waiting, target cannot accept).
	if _placed.links != null:
		for link: Dictionary in _placed.links.get_links():
			if link.get("blocked", false):
				continue
			var source: Object = PlacedObjects.hook(_placed.get_node_for(str(link["from"])), "get_output_items")
			var target: Object = PlacedObjects.hook(_placed.get_node_for(str(link["to"])), "can_accept")
			if source == null or target == null:
				continue
			var items: Array[ScrapItem] = MachineLinks.link_items(source, str(link.get("channel", "")))
			if items.is_empty():
				continue
			var any_acceptable: bool = false
			for item: ScrapItem in items:
				if target.can_accept(item.get_item_id()):
					any_acceptable = true
					break
			if not any_acceptable:
				return "note.chain.belt_blocked"
	# 2. Output tray / bin / pallet full.
	for press_node: Node3D in _placed.get_nodes_of("scrap_press") + _placed.get_nodes_of("wood_bundler"):
		var press: ScrapPress = press_node as ScrapPress
		if press != null and press.profile != null and press.get_output_items().size() >= press.profile.tray_capacity:
			return "note.chain.tray_full"
	for pallet_node: Node3D in _placed.get_nodes_of("bale_pallet"):
		var pallet: BalePallet = pallet_node as BalePallet
		if pallet != null and pallet.get_output_items().size() >= pallet.capacity:
			return "note.chain.tray_full"
	for sorter_node: Node3D in _placed.get_nodes_of("sorter"):
		var sorter: SortingMachine = sorter_node as SortingMachine
		if sorter != null and sorter.get_status() == SortingMachine.STATUS_BIN_FULL:
			return "note.chain.tray_full"
	# 3. Sorting machine placed without any conveyor link.
	for sorter_node: Node3D in _placed.get_nodes_of("sorter"):
		if _placed.links == null or not _has_outgoing_link(sorter_node.name):
			return "note.chain.sorter_unlinked"
	# 4. Scrap press placed without any conveyor link (neither input nor output).
	for press_node: Node3D in _placed.get_nodes_of("scrap_press"):
		if _placed.links == null or _node_unlinked(press_node.name):
			return "note.chain.press_unlinked"
	return ""


func _has_outgoing_link(uid: String) -> bool:
	for link: Dictionary in _placed.links.get_links():
		if str(link.get("from", "")) == uid:
			return true
	return false


func _node_unlinked(uid: String) -> bool:
	for link: Dictionary in _placed.links.get_links():
		if str(link.get("from", "")) == uid or str(link.get("to", "")) == uid:
			return false
	return true


## Walt's active list with completion: [{"entry": Dictionary, "done": bool}].
func get_task_states() -> Array:
	var list: TaskList = _active_task_list()
	if list == null:
		return []
	return _states_for(list)


func _active_task_list() -> TaskList:
	var list: TaskList = task_list
	while list != null and list.next_list != null:
		var states: Array = _states_for(list)
		var all_done: bool = not states.is_empty()
		for state: Dictionary in states:
			if not state["done"]:
				all_done = false
				break
		if not all_done:
			break
		list = list.next_list
	return list


func _states_for(list: TaskList) -> Array:
	var states: Array = []
	for entry: Dictionary in list.entries:
		states.append({"entry": entry, "done": TaskList.is_done(entry, _story, _upgrades, _placed)})
	return states


## Announces entries that became done since the last check.
func _check_tasks() -> void:
	if task_list == null or _story == null:
		return
	var done: Dictionary = {}
	var list: TaskList = task_list
	while list != null:
		var states: Array = _states_for(list)
		var list_done_count: int = 0
		for state: Dictionary in states:
			if state["done"]:
				done[state["entry"]["id"]] = true
				list_done_count += 1
		if _done_tasks != null:
			var list_all_done: bool = list_done_count == list.entries.size()
			for state: Dictionary in states:
				var id: String = state["entry"]["id"]
				if state["done"] and not (_done_tasks as Dictionary).has(id):
					task_completed.emit(state["entry"], list_all_done)
		list = list.next_list
	_done_tasks = done


func refresh_notes() -> void:
	_check_tasks()
	if _notes == null:
		return
	var texts: PackedStringArray = []
	if _story.has_flag(FLAG_LETTER_READ):
		for key: String in compute_note_keys():
			texts.append(tr(key))
	if extra_notes_provider.is_valid() and _story.has_flag(FLAG_RESTORED):
		texts.append_array(extra_notes_provider.call())
	_notes.set_notes(texts)
	var names: PackedStringArray = []
	for item_id: String in _story.get_key_items():
		names.append(tr("key_item.%s.name" % item_id))
	_notes.set_key_items(names)


# --- Events from the scene ----------------------------------------------------

func on_letter_closed() -> void:
	_story.set_flag(FLAG_LETTER_READ)
	refresh_notes()


func on_item_picked_up(definition: ItemDefinition) -> void:
	_story.set_flag(FLAG_FIRST_PICKUP)
	if definition != null and definition.sell_value >= 12:
		say_event("pickup_valuable")
	else:
		say_event("pickup")


func on_basket_full() -> void:
	remember("basket_full")
	say_event("basket_full")


func on_sale(total: int) -> void:
	if _story.set_flag(FLAG_FIRST_SALE):
		remember("first_sale", "long")
	remember("sale")
	say_event("sale_big" if total >= 40 else "sale")


func on_purchase(definition: UpgradeDefinition) -> void:
	var first: bool = _story.set_flag(FLAG_FIRST_PURCHASE)
	if definition.id == ENTRANCE_WARE:
		say_event("entrance", true)
	elif definition.id == MAGNET_WARE:
		return
	else:
		say_event("purchase", true)
		if first and _upgrades != null and not _upgrades.is_owned(ENTRANCE_WARE):
			say_event("suggest_entrance", true)


## Neighbors dropped off scrap at the gate.
func on_delivery() -> void:
	if not say_event("delivery_first", true):
		say_event("delivery")
	refresh_notes()


## The player hired the yard helper.
func on_staff_hired() -> void:
	_story.set_flag(FLAG_FIRST_HIRE)
	say_event("staff_hired", true)
	refresh_notes()


## Something was built; Scrappy has opinions about some of it.
func on_placed(placeable_id: String) -> void:
	say_event("built_" + placeable_id, true)


## A conveyor connects two machines for the first time (docs/machine-links.md).
func on_linked() -> void:
	if _story.set_flag(FLAG_FIRST_LINK):
		remember("first_link", "long")
	say_event("first_link", true)
	refresh_notes()


## A press finished its first bale (docs/processing-chain.md).
func on_bale_pressed() -> void:
	if _story.set_flag(FLAG_FIRST_BALE):
		remember("first_bale", "long")
	remember("bale")
	say_event("first_bale", true)
	refresh_notes()


## The first machine was delivered and set up.
func on_machine_installed() -> void:
	say_event("machine_installed", true)


func on_staff_dismissed() -> void:
	say_event("staff_dismissed", true)


func on_refused() -> void:
	remember("refused")
	say_event("refuse")


func on_searched() -> void:
	say_event("search")


func on_dismantled() -> void:
	say_event("dismantle")


func on_follow_toggled(following: bool) -> void:
	say_event("follow" if following else "wait", true)


func on_explored(_target: Node3D) -> void:
	say_event("explore")


## The three wake-up lines in order (after the repair).
func play_wake_sequence() -> void:
	remember("woke", "core")
	_queue.clear()
	say_event("wake", true)


# --- Speaking -----------------------------------------------------------------

## Something worth remembering happened (docs/scrappy-memory.md).
func remember(memory_id: String, layer: String = "short") -> int:
	var memory: ScrappyMemory = _memory()
	return memory.remember(memory_id, layer) if memory != null else 0


func _memory() -> ScrappyMemory:
	return _scrappy.get("memory") as ScrappyMemory if _scrappy != null else null


func _life() -> ScrappyLife:
	return _scrappy.get("life") as ScrappyLife if _scrappy != null else null


# --- Contact with a reason (scrappy-companion.md 13) ---------------------------

## Seconds between two tries to start a conversation, per initiative level.
const CONTACT_SECONDS: Array[float] = [INF, 300.0, 150.0, 80.0]
## A topic waits this long for the player before it counts as ignored.
const CONTACT_WAIT := 45.0
## He only starts talking when the player is this close and standing still.
const CONTACT_DISTANCE := 5.0

var _pending: Dictionary = {}
var _pending_since: float = 0.0
var _last_contact: float = 0.0
var _contact_check: float = 0.0
var _contact_marker: Label3D


## What he wants to talk about right now ({} = nothing).
func get_pending_topic() -> Dictionary:
	return _pending


## The player listens: he tells his topic.
func listen() -> bool:
	if _pending.is_empty():
		return false
	var topic: Dictionary = _pending
	_clear_pending()
	var memory: ScrappyMemory = _memory()
	if memory == null:
		return false
	memory.mark_told(topic)
	for line: Dictionary in memory.topic_lines(topic):
		if _queue.size() < MAX_QUEUE:
			_queue.append(line)
	if not _speaking:
		_speak_next()
	return true


## Every couple of seconds: does he have something to tell, and is now a
## good moment? Busy or far away: he waits. Ignored: no penalty.
func _update_contact(delta: float) -> void:
	_contact_check -= delta
	if _contact_check > 0.0:
		return
	_contact_check = 2.0
	var memory: ScrappyMemory = _memory()
	var life: ScrappyLife = _life()
	if memory == null:
		return
	if not _pending.is_empty():
		if _time - _pending_since > CONTACT_WAIT:
			memory.mark_ignored(_pending)
			_clear_pending()
		return
	var initiative: int = life.initiative if life != null else ScrappyLife.INITIATIVE_NORMAL
	var interval: float = CONTACT_SECONDS[clampi(initiative, 0, CONTACT_SECONDS.size() - 1)] * memory.reserve
	if _speaking or _time - _last_contact < interval:
		return
	var to_player: Vector3 = _player.global_position - _scrappy.global_position
	to_player.y = 0.0
	var still: bool = _player is CharacterBody3D and Vector2((_player as CharacterBody3D).velocity.x,
		(_player as CharacterBody3D).velocity.z).length() < 0.1
	if to_player.length() > CONTACT_DISTANCE or not still:
		return
	var topic: Dictionary = memory.next_topic()
	if topic.is_empty():
		return
	start_contact(topic)


## Shows that he has something to say (an exclamation mark, a chirp).
func start_contact(topic: Dictionary) -> void:
	_pending = topic
	_pending_since = _time
	_last_contact = _time
	if _contact_marker == null and _scrappy != null:
		_contact_marker = Label3D.new()
		_contact_marker.name = "ContactMarker"
		_contact_marker.text = "!"
		_contact_marker.font_size = 110
		_contact_marker.outline_size = 22
		_contact_marker.modulate = Color(1.0, 0.82, 0.3)
		_contact_marker.outline_modulate = Color(0.25, 0.15, 0.08)
		_contact_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_contact_marker.no_depth_test = true
		_contact_marker.pixel_size = 0.006
		_scrappy.add_child(_contact_marker)
	if _contact_marker != null:
		var anchor: Node3D = _scrappy.get_node_or_null("SpeechAnchor") as Node3D
		_contact_marker.position = (anchor.position if anchor != null else Vector3(0, 1.0, 0)) + Vector3(0, 0.15, 0)
		_contact_marker.visible = true
	if _sound_fx != null:
		_sound_fx.play("scrappy_chirp", -4.0, 0.2)
	if _animator != null:
		_animator.hop()
	contact_changed.emit(true)


func _clear_pending() -> void:
	_pending = {}
	if _contact_marker != null:
		_contact_marker.visible = false
	contact_changed.emit(false)


## Says one particular line (e.g. when he finds a part), queued like the others.
func say_line(key: String) -> void:
	if _scrappy == null or not _scrappy.is_active() or key.is_empty():
		return
	if _queue.size() < MAX_QUEUE:
		_queue.append(key)
	if not _speaking:
		_speak_next()


## Tries to comment on an event. Returns whether a line was started or queued.
func say_event(event: String, force_queue: bool = false) -> bool:
	if lines == null or _scrappy == null or not _scrappy.is_active():
		return false
	var rule: Dictionary = lines.get_rule(event)
	if rule.is_empty():
		return false
	var priority: bool = force_queue or bool(rule.get("priority", false))
	if _time < float(_cooldown_until.get(event, -1.0)):
		return false
	if not priority:
		if _speaking or _time < _quiet_until:
			return false
		if _rng.randf() > float(rule.get("chance", 1.0)):
			return false
	var keys: PackedStringArray = _pick_keys(event, rule)
	if keys.is_empty():
		return false
	_cooldown_until[event] = _time + float(rule.get("cooldown", 0.0))
	for key: String in keys:
		if _queue.size() < MAX_QUEUE:
			_queue.append(key)
	if not _speaking:
		_speak_next()
	return true


func _pick_keys(event: String, rule: Dictionary) -> PackedStringArray:
	var count: int = int(rule.get("count", 0))
	var once: bool = bool(rule.get("once", false))
	var result: PackedStringArray = []
	if bool(rule.get("sequence", false)):
		for index: int in range(1, count + 1):
			var key: String = "scrappy.%s.%d" % [event, index]
			if not once or not _story.was_spoken(key):
				result.append(key)
		return result
	var options: Array[int] = []
	for index: int in range(1, count + 1):
		if once and _story.was_spoken("scrappy.%s.%d" % [event, index]):
			continue
		if count > 1 and index == int(_last_variant.get(event, 0)):
			continue
		options.append(index)
	if options.is_empty():
		return result
	var chosen: int = options[_rng.randi_range(0, options.size() - 1)]
	_last_variant[event] = chosen
	result.append("scrappy.%s.%d" % [event, chosen])
	return result


func _speak_next() -> void:
	if _queue.is_empty():
		_speaking = false
		return
	var next: Variant = _queue.pop_front()
	var key: String = str(next["key"]) if next is Dictionary else str(next)
	var args: Dictionary = next.get("args", {}) if next is Dictionary else {}
	_speaking = true
	_last_line = key
	_story.mark_spoken(key)
	if _animator != null:
		_animator.set_talking(true)
	if _sound_fx != null:
		_sound_fx.play("scrappy_chirp", -6.0, 0.12)
	if _bubble != null:
		_bubble.setup(get_viewport().get_camera_3d(), _scrappy.get_node_or_null("SpeechAnchor"))
		_bubble.say(tr(key).format(args))
	else:
		get_tree().create_timer(2.0).timeout.connect(_on_line_finished)
	line_spoken.emit(key)


func _on_line_finished() -> void:
	if _animator != null:
		_animator.set_talking(false)
	_quiet_until = _time + (lines.global_gap_seconds if lines != null else 8.0)
	if _queue.is_empty():
		_speaking = false
	else:
		get_tree().create_timer(0.35).timeout.connect(_speak_next)


# --- Idle lines and memories --------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_note_refresh_timer -= delta
	if _note_refresh_timer <= 0.0:
		_note_refresh_timer = 1.0
		refresh_notes()
	if lines == null or _scrappy == null or not _scrappy.is_active() or _player == null:
		return
	_update_contact(delta)
	# Initiative also sets how often he talks by himself (off: never).
	var life: ScrappyLife = _life()
	var initiative: int = life.initiative if life != null else ScrappyLife.INITIATIVE_NORMAL
	_idle_timer += delta
	if initiative > ScrappyLife.INITIATIVE_OFF \
			and _idle_timer >= lines.idle_interval_seconds * (2.0 if initiative == ScrappyLife.INITIATIVE_LOW else 1.0):
		_idle_timer = 0.0
		say_event("idle")
	_memory_check -= delta
	if _memory_check <= 0.0:
		_memory_check = 0.5
		_check_memories()


func _check_memories() -> void:
	if _speaking:
		return
	for memory: Dictionary in lines.memories:
		var key: String = memory.get("line", "")
		if key.is_empty() or _story.was_spoken(key):
			continue
		var at: Vector3 = memory.get("position", Vector3.ZERO)
		if memory.has("anchor") and anchor_provider.is_valid():
			var anchored: Variant = anchor_provider.call(str(memory["anchor"]))
			if anchored is Vector3:
				at = anchored
		var radius: float = float(memory.get("radius", 2.0))
		var flat := Vector3(_scrappy.global_position.x, 0.0, _scrappy.global_position.z)
		var player_flat := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		if flat.distance_to(at) <= radius and player_flat.distance_to(at) <= radius + 2.0:
			remember("walt_" + key.trim_prefix("scrappy.memory."), "core")
			_queue.append(key)
			_speak_next()
			return
