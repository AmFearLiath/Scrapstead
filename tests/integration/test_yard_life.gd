extends TestSuite
## Life on the yard (docs/yard-life.md): Rusty the cat, sparrows, coins for a
## sale, lanterns, the music of the day and idle gestures.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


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
	scene.clock.speed = 0.0
	return scene


func test_cat_birds_and_coins() -> void:
	var scene: Node = await _new_game()
	var cat: YardCat = scene.cat
	check(cat != null, "the cat exists")
	check(not cat.visible, "not on the first day")
	scene.clock.set_time(6.0, YardCat.FIRST_DAY)
	scene._start_day_events()
	check(cat.visible, "Rusty turns up on day %d" % YardCat.FIRST_DAY)
	check(cat.spots.size() >= 4, "he has favourite spots")
	var result: Dictionary = cat.interact(null)
	check(result["success"], "can be petted")
	check_eq(cat.state, YardCat.State.PETTED, "and enjoys it")
	check(not cat.is_interaction_available(), "then has enough for a moment")
	check_eq(int(scene.get_stats().get("cat_pets", 0)), 1, "counted for the statistics")
	var start: Vector3 = cat.global_position
	cat._timer = 0.0
	cat.state = YardCat.State.SIT
	for _step: int in 20:
		cat._next()
		if cat.state == YardCat.State.WALK:
			break
	for _frame: int in 30:
		cat._process(0.1)
	check(cat.global_position.distance_to(start) > 0.1 or cat.state != YardCat.State.WALK, "he wanders around")
	# Sparrows.
	var birds: YardBirds = scene.birds
	check(birds.perches.size() >= 4, "perches for the sparrows: %d" % birds.perches.size())
	check(birds.call_flock() >= YardBirds.FLOCK_MIN, "a flock comes in")
	scene.clock.set_time(23.0, 3)
	scene._update_life(1.0, true)
	check(not birds.allowed, "no sparrows at night")
	# Coins fly into the credits display on a sale.
	scene.clock.set_time(12.0, 3)
	var before: int = scene.get_coin_bursts()
	scene.get_wallet().credit(60, scene.get_wallet().next_transaction_id("test"), "ui.ledger.sale")
	check(scene.get_coin_bursts() > before, "coins fly on a sale")
	# Lanterns light up in the evening.
	check(scene.get_lanterns().size() >= 3, "lanterns along the paths")
	scene.clock.set_time(21.5, 3)
	scene._update_life(1.0, true)
	check(scene.get_window_glow() > 1.0, "windows glow at night: %s" % scene.get_window_glow())
	scene.clock.set_time(12.0, 3)
	scene._update_life(1.0, true)
	check(scene.get_window_glow() < 0.5, "not by day")
	cat.global_position = Vector3(3.0, 0.0, 2.0)
	scene.save_game()
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.cat.pets, 1, "the petting is remembered")
	check(scene.cat.visible, "and Rusty is still there")


func test_music_follows_the_day_and_gestures() -> void:
	var scene: Node = await _new_game()
	var expected: Dictionary = {7.0: "morning_coffee", 12.0: "old_yard_shuffle", 20.0: "evening_lanterns"}
	for hour: float in expected:
		scene.clock.set_time(hour, 2)
		check_eq(scene.get_music_mood(), expected[hour], "music at %d o'clock" % hour)
	scene.clock.set_time(12.0, 10)
	scene.weather.force("rain", 10)
	scene.clock.set_time(scene.weather.start / 60.0 + 0.2, 10)
	check_eq(scene.get_music_mood(), "rain_on_tin", "music in the rain")
	for mood: String in ["morning_coffee", "evening_lanterns", "rain_on_tin", "yard_party"]:
		check(ResourceLoader.exists("res://assets/audio/music/%s.wav" % mood), "music exists: " + mood)
	var music: Node = scene.get_node("Music")
	music.play_mood(load("res://assets/audio/music/morning_coffee.wav"), 0.01)
	check(str(music.get_current_path()).ends_with("morning_coffee.wav"), "the music player switches")
	# Idle gestures: the arms really move.
	var animator: PlayerAnimator = scene.player.get_node("PlayerAnimator") as PlayerAnimator
	check(animator != null, "the player has an animator")
	var arm: Node3D = scene.player.get_node("VisualRoot/PlaceholderModel/Torso/ArmL")
	var rest: float = arm.rotation.x
	animator.start_gesture("stretch")
	for _frame: int in 20:
		animator._process(0.05)
	check(absf(arm.rotation.x - rest) > 0.8, "stretching lifts the arms: %.2f -> %.2f" % [rest, arm.rotation.x])
	for _frame: int in 80:
		animator._process(0.05)
	check(absf(arm.rotation.x - rest) < 0.2, "and they come down again")


## A machine that only says how it is (MachineFx reads get_status and ports).
class FakeMachine extends Node3D:
	var status: String = "working"

	func get_status() -> String:
		return status

	func get_port_position(_kind: String) -> Vector3:
		return global_position + Vector3(0.0, 1.0, 0.0)


func test_working_machines_show_it() -> void:
	var scene: Node = await _new_game()
	var machine_fx: MachineFx = scene.machine_fx
	check(machine_fx != null, "the scene has machine effects")
	var fakes: Array[FakeMachine] = []
	for kind: String in MachineFx.EVERY:
		var fake := FakeMachine.new()
		scene.add_child(fake)
		fake.global_position = Vector3(20.0, 0.0, -20.0)
		machine_fx.track(fake, kind)
		fakes.append(fake)
	var before: int = machine_fx.get_bursts()
	for _step: int in 8:
		machine_fx._process(0.5)
	check(machine_fx.get_bursts() >= before + MachineFx.EVERY.size(), "every working machine shows it: %d" \
		% (machine_fx.get_bursts() - before))
	for fake: FakeMachine in fakes:
		fake.status = "off"
	var quiet: int = machine_fx.get_bursts()
	for _step: int in 8:
		machine_fx._process(0.5)
	check_eq(machine_fx.get_bursts(), quiet, "switched off machines stay quiet")
	for fake: FakeMachine in fakes:
		fake.queue_free()
	await wait_process_frames(2)
	machine_fx._process(0.1)
	var tracked: int = machine_fx.get_tracked()
	# A placed shredder is found on its own (open ground east of the main path).
	unlock_business_level(scene, 4)
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("shredder")
	scene.get_wallet().credit(definition.price + 500, "test", "test")
	var uid: String = ""
	for dx: int in range(-6, 8):
		for dz: int in range(-6, 8):
			var cell := Vector2i(76, -40) + Vector2i(dx, dz)
			if uid.is_empty() and placed.check_placement(definition, cell, 0)["ok"]:
				uid = str(placed.place("shredder", cell, 0).get("uid", ""))
	check(not uid.is_empty(), "a shredder could be placed")
	machine_fx._process(1.1)
	check_eq(machine_fx.get_tracked(), tracked + 1, "the placed shredder is followed")
	check_eq(MachineFx.kind_of(placed.get_node_for(uid)), "shredder", "as a shredder")
