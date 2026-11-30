extends TestSuite
## Scrappy's memory (docs/scrappy-memory.md, scrappy-companion.md 8, 12, 13):
## layers that fade or stay, topics that ripen, contact with a reason that can
## be ignored without penalty, Walt memories at movable places, the journal
## and the save game.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _game_with_scrappy() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	return scene


func test_topics_and_texts() -> void:
	var topics: ScrappyTopics = load("res://data/scrappy/scrappy_topics.tres")
	check(topics.validate().is_empty(), "topics valid: %s" % ", ".join(topics.validate()))
	var keys: PackedStringArray = ["ui.action.scrappy_listen", "scrappy.contact_detail", "scrappy.journal.title",
		"scrappy.memory.nail_heap", "scrappy.memory.counter", "scrappy.journal.woke"]
	for topic: Dictionary in topics.topics:
		for index: int in int(topic["lines"]):
			keys.append("scrappy.topic.%s.%d" % [topic["id"], index + 1])
		var memory_id: String = str(topic.get("memory", ""))
		if not memory_id.is_empty() and memory_id != "bale" and memory_id != "refused":
			keys.append("scrappy.journal." + memory_id)
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_layers_fade_and_stay() -> void:
	var memory := ScrappyMemory.new()
	memory.topics = load("res://data/scrappy/scrappy_topics.tres")
	memory.remember("sale")
	check_eq(memory.get_layer("sale"), "short", "an everyday thing")
	memory.remember("woke", "core")
	memory.remember("cap", "personal")
	memory.tick(ScrappyMemory.SHORT_SECONDS + 10.0)
	memory.remember("first_bale", "long")
	check(not memory.knows("sale"), "a single sale is forgotten after a while")
	check(memory.knows("woke") and memory.knows("cap") and memory.knows("first_bale"), "the rest stays")
	for index: int in ScrappyMemory.HABIT_COUNT:
		memory.remember("basket_full")
	check_eq(memory.get_layer("basket_full"), "long", "it keeps happening: a habit")
	memory.tick(ScrappyMemory.SHORT_SECONDS * 3.0)
	memory.remember("sale")
	check_eq(memory.get_count("basket_full"), ScrappyMemory.HABIT_COUNT, "habits are not forgotten")
	for index: int in ScrappyMemory.SHORT_MAX + 5:
		memory.remember("thing_%d" % index)
	var short: int = 0
	for memory_id: String in memory.entries:
		if memory.get_layer(memory_id) == "short":
			short += 1
	check(short <= ScrappyMemory.SHORT_MAX, "short-term memory has a limit")
	check(memory.knows("woke"), "Walt-related memories are protected")
	memory.free()


func test_topics_ripen_and_gags_count() -> void:
	var memory := ScrappyMemory.new()
	memory.topics = load("res://data/scrappy/scrappy_topics.tres")
	memory.remember("first_sale", "long")
	check(memory.next_topic().is_empty(), "too fresh to talk about")
	memory.tick(1000.0)
	check_eq(str(memory.next_topic().get("id")), "recall_first_sale", "now he remembers it")
	memory.mark_told(memory.next_topic())
	check(memory.next_topic().is_empty(), "told once")
	for index: int in 7:
		memory.remember("basket_full")
	var gag: Dictionary = memory.next_topic()
	check_eq(str(gag.get("id")), "gag_basket_full", "a running gag")
	var lines: Array = memory.topic_lines(gag)
	check_eq(int(lines[0]["args"]["count"]), 7, "with the real count")
	check(tr(str(lines[0]["key"])).format(lines[0]["args"]).contains("7"), "in the line")
	memory.mark_ignored(gag)
	check(memory.reserve > 1.0, "ignored: he gets more reserved")
	check(memory.next_topic().is_empty(), "and waits before trying again")
	memory.free()


func test_contact_listen_and_ignore() -> void:
	var scene: Node = await _game_with_scrappy()
	var director: StoryDirector = scene.story_director
	var scrappy: Node = scene.scrappy
	var memory: ScrappyMemory = scrappy.memory
	memory.remember("first_sale", "long")
	memory.tick(1000.0)
	scrappy.global_position = scene.player.global_position + Vector3(1.5, 0, 0)
	director._time += 1000.0
	director._speaking = false
	director._queue.clear()
	director._contact_check = 0.0
	director._update_contact(0.1)
	check_eq(str(director.get_pending_topic().get("id")), "recall_first_sale", "he wants to tell something")
	check(scrappy.get_node("ContactMarker").visible, "an exclamation mark above him")
	var talk: ScrappyInteraction = scrappy.get_node("Talk") as ScrappyInteraction
	check_eq(talk.get_action_key(), "ui.action.scrappy_listen", "E means listen")
	var spoken: Array = []
	director.line_spoken.connect(func(key: String) -> void: spoken.append(key))
	talk.interact(scene._context)
	check(spoken.has("scrappy.topic.recall_first_sale.1"), "he tells it")
	check(director.get_pending_topic().is_empty(), "done")
	check(not scrappy.get_node("ContactMarker").visible, "marker gone")
	check(talk.get_action_key() != "ui.action.scrappy_listen", "E is follow/wait again")
	# Ignored: the topic waits, no penalty, he becomes a bit more reserved.
	memory.remember("hired_juri", "long")
	memory.tick(1300.0)
	director.start_contact(memory.next_topic())
	var before: float = memory.reserve
	director._time += StoryDirector.CONTACT_WAIT + 1.0
	director._contact_check = 0.0
	director._update_contact(0.1)
	check(director.get_pending_topic().is_empty(), "the moment passed")
	check(memory.reserve > before, "next time he waits longer")
	# Initiative off: he does not start conversations.
	scrappy.life.set_initiative(ScrappyLife.INITIATIVE_OFF)
	memory.reserve = 1.0
	director._time += 10000.0
	director._contact_check = 0.0
	director._update_contact(0.1)
	check(director.get_pending_topic().is_empty(), "off means off")


func test_walt_memory_at_a_moved_place_journal_and_save() -> void:
	var scene: Node = await _game_with_scrappy()
	var director: StoryDirector = scene.story_director
	var scrappy: Node = scene.scrappy
	var heap: Vector3 = scene._walt_place("nail_heap")
	scrappy.global_position = heap + Vector3(1.0, 0, 0)
	scene.player.global_position = heap + Vector3(2.0, 0.1, 0)
	director._speaking = false
	director._check_memories()
	check(scrappy.memory.knows("walt_nail_heap"), "the nail heap reminds him of Walt")
	check_eq(scrappy.memory.get_layer("walt_nail_heap"), "core", "protected")
	scrappy.memory.remember("first_bale", "long")
	for index: int in 3:
		scrappy.memory.remember("cap", "personal")
	var inspection: Dictionary = (scrappy.get_node("Talk") as ScrappyInteraction).get_inspection(scene._context)
	check(str(inspection["body"]).contains(tr("scrappy.journal.walt_nail_heap")), "the journal names Walt's heap")
	check(str(inspection["body"]).contains("3"), "and counts his caps")
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: ScrappyMemory = scene.scrappy.memory
	check(restored.knows("walt_nail_heap") and restored.knows("first_bale"), "memories kept")
	check_eq(restored.get_count("cap"), 3, "counts kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
