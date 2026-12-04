extends TestSuite
## Walt's legacy (docs/walts-legacy.md): the ruin of the Everything-O-Matic
## 3000 is discovered, repaired in five stages with Walt's papers and Scrappy,
## and becomes a placed machine with quirks; everything is saved.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "legacy-test-%d" % _credits, "test")


func _piece(scene: Node, item_id: String) -> ScrapItem:
	return scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0]


func _carry(scene: Node, item_id: String) -> ScrapItem:
	var item: ScrapItem = _piece(scene, item_id)
	scene._context.inventory.add(item.object_id, item_id)
	item.set_state(ScrapItem.State.CARRIED)
	return item


## Delivers what the current stage still misses straight into the legacy.
func _deliver_all(legacy: WaltLegacy) -> void:
	var missing: Dictionary = legacy.missing_items()
	for item_id: String in missing:
		for index: int in int(missing[item_id]):
			legacy.deliver(item_id)


func _discover(scene: Node) -> WaltMachineSite:
	var site: WaltMachineSite = scene.walt_site
	scene.player.global_position = site.global_position + Vector3(0, 0, 4.5)
	scene._update_walt_legacy(0.1)
	return site


func test_data_and_texts() -> void:
	var scene: Node = await _new_game()
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	var papers: ItemDefinition = catalog.get_definition("walt_papers")
	check(papers != null and papers.model != null, "Walt's papers are an item with a model")
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("everything_o_matic")
	check(definition != null, "the machine is a placeable")
	check_eq(definition.price, 0, "it cannot be bought")
	for key: String in ["legacy.site.name", "legacy.doc.last.body", "scrappy.legacy_end.3", "ui.hud.walts_folder",
			"machine.everything_o_matic.name", "item.category.document", "scrappy.quirk_amazing.1"]:
		check(tr(key) != key, "translated: " + key)
	for doc: String in WaltLegacy.DOCS:
		check(tr("legacy.doc.%s.title" % doc) != "legacy.doc.%s.title" % doc, "title of " + doc)
		check(tr("legacy.doc.%s.body" % doc) != "legacy.doc.%s.body" % doc, "text of " + doc)
	for stage: Dictionary in WaltLegacy.STAGES:
		check(tr("legacy.stage." + str(stage["id"])) != "legacy.stage." + str(stage["id"]), "stage name")
		for item_id: String in stage["items"]:
			check(catalog.get_definition(item_id) != null, "stage item exists: " + item_id)
	var lines: Resource = load("res://data/story/scrappy_lines.tres")
	for event: String in ["machine_seen", "doc_report", "stage_sensors", "quirk_returned", "papers_remembered"]:
		check(not lines.get_rule(event).is_empty(), "line rule: " + event)


func test_discover_pull_the_tarp_and_file_papers() -> void:
	var scene: Node = await _new_game()
	var site: WaltMachineSite = scene.walt_site
	var legacy: WaltLegacy = scene._legacy
	check(site != null and site.visible, "the ruin stands in the yard")
	check(not site.is_interaction_available(), "nothing to do before it is discovered")
	check(not legacy.wants_paper(), "no papers lie around yet")
	_discover(scene)
	check(legacy.discovered, "discovered when the player comes close")
	check(site.is_interaction_available(), "now it can be worked on")
	check_eq(site.get_action_key(), "ui.action.legacy_tarp", "first the tarpaulin")
	check_near(site.get_hold_duration(), WaltMachineSite.TARP_SECONDS, 0.01, "held, not tapped")
	check(not site.model.find_child("Braces", true, false).visible, "no braces on the ruin")
	var result: Dictionary = site.interact(scene._context)
	check(result["success"], "tarpaulin pulled")
	check_eq(legacy.stage, 1, "on to the frame")
	check_eq(Array(legacy.docs), ["warning"], "the warning sign is the first paper")
	check(not site.model.find_child("Tarp", true, false).visible, "the tarpaulin is gone")
	check(scene.letter_panel.visible, "the folder opens on the new paper")
	check_eq(scene.letter_panel.get_page_count(), 1, "one page")
	scene.letter_panel.close()
	check(legacy.wants_paper(), "now the next paper can turn up")
	check_eq(legacy.next_paper(), "log", "the test log is next")
	check(legacy.paper_from("dig", 0.99), "digging always finds it")
	check(not legacy.paper_from("wreck", 0.5), "wrecks only sometimes")
	var item: ScrapItem = scene._spawn_walt_papers(site.global_position + Vector3(2, 0.1, 4))
	check(item != null, "a paper turns up")
	check(scene._spawn_walt_papers(site.global_position + Vector3(3, 0.1, 4)) == null, "never two at once")
	scene._context.inventory.add(item.object_id, "walt_papers")
	item.set_state(ScrapItem.State.CARRIED)
	await wait_process_frames(1)
	check_eq(Array(legacy.docs), ["warning", "log"], "picked up = filed and read")
	check(scene._context.inventory.get_entries().is_empty(), "not in the basket")
	check_eq(scene.letter_panel.get_page(), 1, "the folder shows the new page")
	scene.letter_panel.turn(-1)
	check_eq(scene.letter_panel.get_page(), 0, "and leafs back")
	scene.letter_panel.close()


func test_scrappy_remembers_when_nothing_turns_up() -> void:
	var scene: Node = await _new_game()
	var legacy: WaltLegacy = scene._legacy
	_discover(scene)
	scene.walt_site.interact(scene._context)
	scene.letter_panel.close()
	check(scene._walt_papers_lying() == null, "nothing lying around")
	scene._update_walt_legacy(WaltLegacy.PAPER_FALLBACK + 1.0)
	var item: ScrapItem = scene._walt_papers_lying()
	check(item != null, "after a while a paper lies where Walt put things")
	scene._update_walt_legacy(WaltLegacy.PAPER_FALLBACK + 1.0)
	check(scene._walt_papers_lying() == item, "and no second one")
	check_eq(legacy.docs.size(), 1, "not read until picked up")


func test_stages_need_items_papers_scrappy_and_credits() -> void:
	var scene: Node = await _new_game()
	var site: WaltMachineSite = _discover(scene)
	var legacy: WaltLegacy = scene._legacy
	site.interact(scene._context)
	scene.letter_panel.close()
	check_eq(legacy.get_stage_id(), "frame", "frame stage")
	check_eq(legacy.blocker(99999, true), "items", "pieces missing")
	check(not site.check_requirements(scene._context)["ok"], "nothing fitting in the basket")
	check(not legacy.get_note_line(0, false).is_empty(), "the note says what is missing")
	_carry(scene, "mat_shredded_steel")
	_carry(scene, "mat_shredded_steel")
	_carry(scene, "scrap_rusted_bolt")
	check_eq(site.get_action_key(), "ui.action.legacy_build_in", "build in")
	var result: Dictionary = site.interact(scene._context)
	check(result["success"], "pieces built in")
	check_eq(int(legacy.delivered.get("mat_shredded_steel", 0)), 2, "two pieces of shredder scrap in")
	check_eq(scene._context.inventory.get_entries().size(), 1, "the bolt stays in the basket")
	_deliver_all(legacy)
	check_eq(legacy.blocker(99999, true), "docs", "the frame needs a second paper")
	legacy.add_doc()
	scene.letter_panel.close()
	check_eq(legacy.blocker(99999, true), "", "frame: two papers known - ready")
	var balance: int = scene.get_wallet().get_balance()
	if balance >= 250:
		scene.get_wallet().debit(balance, scene.get_wallet().next_transaction_id("t"), "test")
	check_eq(legacy.blocker(scene.get_wallet().get_balance(), true), "credits", "costs credits")
	check(not site.interact(scene._context)["success"], "no repair without money")
	_credit(scene, 250)
	check_eq(site.get_action_key(), "ui.action.legacy_repair", "repair")
	check(site.interact(scene._context)["success"], "frame repaired")
	check_eq(scene.get_wallet().get_balance(), 0, "paid 250")
	check(site.model.find_child("Braces", true, false).visible, "the braces show")
	check(not site.model.find_child("Bent", true, false).visible, "the bent parts are gone")
	_deliver_all(legacy)
	check_eq(legacy.blocker(99999, true), "docs", "the drive needs a third paper")
	legacy.add_doc()
	scene.letter_panel.close()
	check_eq(legacy.blocker(99999, true), "", "then it is ready")
	legacy.finish_stage()
	_deliver_all(legacy)
	legacy.add_doc()
	scene.letter_panel.close()
	check_eq(legacy.get_stage_id(), "sensors", "sensors")
	scene.scrappy.global_position = site.global_position + Vector3(0, 0, 30)
	check(not site.scrappy_near(), "Scrappy is elsewhere")
	check_eq(legacy.blocker(99999, site.scrappy_near()), "scrappy", "only Scrappy knows which parts")
	scene.scrappy.activate(site.global_position + Vector3(0, 0, 3))
	check(site.scrappy_near(), "Scrappy is there")
	check_eq(legacy.blocker(99999, site.scrappy_near()), "", "with him it works")


func test_completion_places_the_machine_with_quirks() -> void:
	var scene: Node = await _new_game()
	var site: WaltMachineSite = _discover(scene)
	var legacy: WaltLegacy = scene._legacy
	var placed: PlacedObjects = scene.get_placed()
	site.interact(scene._context)
	while not legacy.is_running():
		_deliver_all(legacy)
		while legacy.docs.size() < legacy.docs_needed():
			legacy.add_doc()
		legacy.finish_stage()
	await wait_physics_frames(3)
	scene.letter_panel.close()
	check(scene._story.has_flag(WaltLegacy.FLAG_RUNNING), "the machine runs")
	check_eq(Array(legacy.docs), Array(WaltLegacy.DOCS), "all papers, the last page too")
	check(not site.visible, "the ruin is gone")
	var machines: Array[Node3D] = placed.get_nodes_of("everything_o_matic")
	check_eq(machines.size(), 1, "the real machine stands in the yard")
	if machines.is_empty():
		return
	check(machines[0].global_position.distance_to(site.global_position) < 4.0,
		"where the ruin was: %s / %s" % [machines[0].global_position, site.global_position])
	var machine: EverythingOMatic = machines[0] as EverythingOMatic
	check(machine != null, "it is an Everything-O-Matic")
	if machine == null:
		return
	var kinds: Array[String] = []
	machine.quirk.connect(func(kind: String) -> void: kinds.append(kind))
	machine.accept_item(_piece(scene, "scrap_wood_offcut"))
	machine.shred_once()
	check(kinds.has("dust"), "wood becomes dust")
	check_eq(machine.get_tray_count(), 0, "nothing comes out of wood")
	machine.seed_quirks(1)
	var made_total: int = 0
	for index: int in 40:
		machine.accept_item(_piece(scene, "scrap_rusted_bolt"))
		made_total += machine.shred_once().size()
		for item: ScrapItem in machine.get_output_items():
			item.set_state(ScrapItem.State.SOLD)
		if kinds.has("returned") and kinds.has("amazing"):
			break
	check(made_total > 0, "it works")
	check(kinds.has("returned") or kinds.has("amazing"), "Walt's quirks happen: %s" % ", ".join(kinds))


func test_saved_and_restored() -> void:
	var scene: Node = await _new_game()
	var site: WaltMachineSite = _discover(scene)
	var legacy: WaltLegacy = scene._legacy
	site.interact(scene._context)
	scene.letter_panel.close()
	legacy.deliver("bale_steel")
	legacy.add_doc()
	scene.letter_panel.close()
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	legacy = scene._legacy
	check(legacy.discovered, "still discovered")
	check_eq(legacy.stage, 1, "still at the frame")
	check_eq(int(legacy.delivered.get("bale_steel", 0)), 1, "the bale is still built in")
	check_eq(Array(legacy.docs), ["warning", "log"], "papers kept")
	check(not scene.walt_site.model.find_child("Tarp", true, false).visible, "the tarpaulin stays off")
	await wait_process_frames(1)
	check(scene.economy_hud._folder_button.visible, "the folder button shows")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))


func test_running_machine_survives_a_restart() -> void:
	var scene: Node = await _new_game()
	var site: WaltMachineSite = _discover(scene)
	var legacy: WaltLegacy = scene._legacy
	site.interact(scene._context)
	while not legacy.is_running():
		_deliver_all(legacy)
		while legacy.docs.size() < legacy.docs_needed():
			legacy.add_doc()
		legacy.finish_stage()
	await wait_physics_frames(3)
	scene.letter_panel.close()
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene._legacy.is_running(), "still running")
	check(not scene.walt_site.visible, "no ruin comes back")
	check_eq(scene.get_placed().get_nodes_of("everything_o_matic").size(), 1, "exactly one machine")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
