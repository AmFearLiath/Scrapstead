extends TestSuite
## Life and light around the yard (docs/graphics.md): YardAmbience with the
## gate lamps, the fire barrel and the fireflies, the visible light cones of
## spot lights, and the graphics quality levels that thin out the new effects.

const YARD: String = "res://scenes/world/OldYardTest.tscn"
const FLOODLIGHT: String = "res://scenes/placeables/decor_floodlight.tscn"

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
	scene.clock.speed = 0.0
	return scene


## Sets the clock and lets lighting and ambience follow at once.
func _at(scene: Node, hour: float, ambience: YardAmbience) -> void:
	scene.clock.set_time(hour)
	scene.day_lighting.apply()
	ambience._process(0.1)


func test_yard_ambience_follows_the_day() -> void:
	var scene: Node = await _new_game()
	var ambience := scene.get_node_or_null("YardAmbience") as YardAmbience
	check(ambience != null, "the yard has its ambience")
	if ambience == null:
		return
	check(ambience.day_lighting == scene.day_lighting, "the ambience follows the yard's day")
	check(scene.day_lighting.is_in_group(DayLighting.GROUP), "beams find the day lighting in its group")
	for index: int in [1, 2]:
		var light := ambience.get_node_or_null("GateLamp%d/Light" % index) as SpotLight3D
		check(light != null, "gate lamp %d has a light" % index)
		if light != null:
			check(light.find_children("*", "LightBeam", false, false).size() == 1, "gate lamp %d shows its cone" % index)
	var fire: OmniLight3D = ambience.get_fire_light()
	check(fire != null and fire.has_meta("own_energy"), "the fire flickers on its own, DayLighting leaves it alone")
	check(ambience.get_firefly_swarms().size() >= 3, "fireflies over meadows and water")

	_at(scene, 13.0, ambience)
	check(not ambience.is_fire_burning(), "no fire at noon")
	check(not fire.visible, "no fire light at noon")
	for swarm: GPUParticles3D in ambience.get_firefly_swarms():
		check(not swarm.emitting, "no fireflies at noon")

	_at(scene, 23.0, ambience)
	check(ambience.is_fire_burning(), "the fire burns at night")
	check(fire.visible and fire.light_energy > 1.5, "the fire lights the gate at night")
	for swarm: GPUParticles3D in ambience.get_firefly_swarms():
		check(swarm.emitting, "fireflies at night")


func test_light_beams_only_at_night() -> void:
	var scene: Node = await _new_game()
	var ambience := scene.get_node("YardAmbience") as YardAmbience
	var light := ambience.get_node("GateLamp1/Light") as SpotLight3D
	var beam := light.find_children("*", "LightBeam", false, false)[0] as LightBeam
	check(beam.mesh is CylinderMesh, "the cone is built along the light")
	check_near((beam.mesh as CylinderMesh).height, 5.5, 0.01, "as long as asked")
	_at(scene, 13.0, ambience)
	beam._process(0.1)
	check(not beam.visible, "no cone by day")
	_at(scene, 23.0, ambience)
	beam._process(0.1)
	check(beam.visible, "the cone shows at night")
	check(float(beam.get_instance_shader_parameter("intensity")) > 0.9, "in full at night")
	# A placed floodlight brings its own cone.
	var floodlight: Node3D = (load(FLOODLIGHT) as PackedScene).instantiate()
	scene.add_child(floodlight)
	check(floodlight.find_children("Beam", "LightBeam", true, false).size() == 1, "placed floodlights show a cone")
	floodlight.queue_free()


func test_quality_levels_thin_out_the_effects() -> void:
	var scene: Node = await _new_game()
	check_near(GraphicsQuality.plant_density("high"), 1.0, 0.001, "all plants on high")
	check(GraphicsQuality.plant_density("low") < GraphicsQuality.plant_density("medium"), "fewer plants on low")
	check_near(GraphicsQuality.plant_density("nonsense"), 1.0, 0.001, "unknown levels look like high")
	var landscape := tree.get_first_node_in_group(Landscape.GROUP) as Landscape
	check(landscape != null, "the valley is in the yard")
	var atmosphere: Array[Node] = scene.find_children(GraphicsQuality.ATMOSPHERE_NODE, "GeometryInstance3D", true, false)
	check(atmosphere.size() == 1, "one atmosphere pass")
	var ground := load(GraphicsQuality.GROUND_MATERIALS[0]) as ShaderMaterial

	GraphicsQuality.apply(scene, "low")
	check(not (atmosphere[0] as GeometryInstance3D).visible, "no cloud shadows or mist on low")
	check(not bool(ground.get_shader_parameter("pebbles_enabled")), "no pebbles on low")
	if landscape != null:
		check_near(landscape.density, GraphicsQuality.plant_density("low"), 0.001, "half the plants on low")

	GraphicsQuality.apply(scene, "high")
	check((atmosphere[0] as GeometryInstance3D).visible, "cloud shadows and mist back on high")
	check(bool(ground.get_shader_parameter("pebbles_enabled")), "pebbles back on high")
	if landscape != null:
		check_near(landscape.density, 1.0, 0.001, "all plants back on high")
	# Leave the shared resources as the player's setting wants them.
	GraphicsQuality.apply(scene, _session.get_setting(_session.SETTING_GRAPHICS_QUALITY))
